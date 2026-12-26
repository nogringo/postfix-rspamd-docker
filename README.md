# postfix-rspamd-docker

> [!IMPORTANT]
> This project is no longer maintained and has no replacement. The code stays available under the MIT license.

A ready-to-run **outbound (send-only) SMTP server** with Docker Compose:
Postfix for submission, Rspamd for DKIM signing and rate limiting, Redis as the
Rspamd backend. Authenticate over SASL, sign with DKIM, deliver directly.

Designed to send mail on behalf of one or more domains from your own server
(VPS, homelab...) for app transactional mail, notifications, etc.

## Features

- Submission on port 587 with **SASL authentication** (no open relay).
- **DKIM signing** of outbound mail, multi-domain via a key path template.
- **Rate limiting** per authenticated user / sender domain / From address.
- **STARTTLS** with your own certificate (or a self-signed one for testing).

## Quick start

```bash
git clone https://github.com/nogringo/postfix-rspamd-docker.git && cd postfix-rspamd-docker
cp .env.example .env
# edit .env: set MAIL_HOSTNAME, MAIL_DOMAINS and SMTP_USERS
docker compose up -d
docker compose logs -f
```

## Configuration (`.env`)

| Variable | Description |
|----------|-------------|
| `MAIL_HOSTNAME` | HELO/EHLO hostname. Must match the reverse DNS (PTR) of your IP. |
| `MAIL_DOMAINS` | Space-separated domains allowed to send. |
| `SMTP_USERS` | SASL accounts: `user@domain:password`, comma separated. |
| `SUBMISSION_PORT` | Host port to publish (default `587`). |
| `CERTS_DIR` | Host dir mounted read-only at `/certs`. |
| `TLS_CERT_FILE` / `TLS_KEY_FILE` | Cert/key paths inside the container. Empty = self-signed. |

## DKIM keys (one per domain)

```bash
docker compose up -d rspamd
docker compose exec rspamd mkdir -p /var/lib/rspamd/dkim
for d in $MAIL_DOMAINS; do
  docker compose exec rspamd \
    rspamadm dkim_keygen -s mail -b 2048 -d "$d" \
    -k "/var/lib/rspamd/dkim/$d.mail.key"
done
```

Each command prints the **TXT** record to publish. The selector is `mail`
(change it in `config/rspamd/local.d/dkim_signing.conf`).

## DNS to publish (per domain)

| Type | Name | Value |
|------|------|-------|
| TXT (DKIM) | `mail._domainkey.<domain>` | output of `dkim_keygen` |
| TXT (SPF)  | `<domain>` | `v=spf1 ip4:<YOUR_IP> [ip6:<YOUR_IPv6>] -all` |
| TXT (DMARC)| `_dmarc.<domain>` | `v=DMARC1; p=none; rua=mailto:postmaster@<domain>` |
| PTR (reverse) | your server IP | `<MAIL_HOSTNAME>` (set at your host/ISP) |

A correct **PTR** (matching `MAIL_HOSTNAME`) is essential - Gmail/Outlook reject
or penalize senders without it, especially over IPv6.

## TLS

By default (empty `TLS_CERT_FILE`/`TLS_KEY_FILE`) the image generates a
self-signed certificate - fine for testing, but clients must skip verification.

For production, use a real certificate. Options:

- **Bring your own:** put `fullchain.pem` + `privkey.pem` in `./certs`, then set
  `TLS_CERT_FILE=/certs/fullchain.pem` and `TLS_KEY_FILE=/certs/privkey.pem`.
- **certbot / Let's Encrypt:** issue a cert for `MAIL_HOSTNAME`, point `CERTS_DIR`
  at `/etc/letsencrypt/live/<host>` (or copy the files into `./certs`).
- **Caddy:** if Caddy already manages TLS on the host, point `CERTS_DIR` at its
  cert storage and use the ACME paths (see `.env.example`). Postfix re-reads the
  cert on each new connection, so renewals are picked up automatically.

Clients should connect to `MAIL_HOSTNAME` (not the raw IP) so cert verification
passes.

## Rate limiting

`config/rspamd/local.d/ratelimit.conf` defines per-user, per-domain and
per-From limits (all evaluated together; the most restrictive wins). Tune the
`burst`/`rate` values to your traffic. Validate the domain selector once running:

```bash
docker compose exec rspamd rspamadm selectors --selector 'from:domain' --email 'test@example.com'
```

## Rspamd web UI

http://127.0.0.1:11334 (bound to localhost only). Change the default password in
`config/rspamd/local.d/worker-controller.inc`:

```bash
docker compose exec rspamd rspamadm pw
```

## Testing

```bash
swaks --to you@proton.me --from noreply@<your-domain> \
      --server <MAIL_HOSTNAME>:587 --tls \
      --auth-user noreply@<your-domain> --auth-password 'the-password'
```
