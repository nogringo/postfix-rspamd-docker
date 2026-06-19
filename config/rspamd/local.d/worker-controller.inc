# Password for the web UI / API.
# Generate a hash with:  docker compose exec rspamd rspamadm pw
# then replace the value below.
password = "q1q1q1q1";          # default password "q1" - CHANGE THIS
# enable_password = "...";      # password for sensitive actions (learning, etc.)
bind_socket = "*:11334";
