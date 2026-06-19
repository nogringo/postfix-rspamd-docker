# Milter worker: this is what talks to Postfix (smtpd_milters).
bind_socket = "*:11332";
milter = yes;
timeout = 120s;
upstream "local" {
  default = yes;
  self_scan = yes;   # self-scan mode: no separate normal worker needed
}
