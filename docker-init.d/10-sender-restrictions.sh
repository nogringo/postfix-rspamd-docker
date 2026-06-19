#!/bin/sh
# boky/postfix defaults smtpd_sender_restrictions to "permit_mynetworks, reject".
# Because we lock mynetworks down to localhost (to avoid the Docker-NAT open-relay
# pitfall), authenticated clients coming from outside would hit that bare reject
# at MAIL FROM time ("Sender address rejected: Access denied").
#
# Explicitly permit SASL-authenticated senders. Relay/recipient control still
# lives in smtpd_recipient_restrictions, so this does not open a relay.
postconf -e "smtpd_sender_restrictions = permit_mynetworks, permit_sasl_authenticated, reject"
