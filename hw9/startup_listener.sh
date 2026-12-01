#!/bin/bash
# VM startup script for hw9-listener (runs as root at every boot).
# Installs Python, clones the repo, and runs forbidden_listener.py as the systemd service
# hw9-listener, so its standard output goes to the journal:  journalctl -u hw9-listener
set -euo pipefail
md() { curl -sf -H "Metadata-Flavor: Google" \
       "http://metadata.google.internal/computeMetadata/v1/instance/attributes/$1"; }
REPO=$(md repo); BUCKET=$(md bucket); SUB=$(md subscription)
PROJECT=$(curl -sf -H "Metadata-Flavor: Google" \
  http://metadata.google.internal/computeMetadata/v1/project/project-id)

apt-get update -y && apt-get install -y python3-venv git
id hw9 >/dev/null 2>&1 || useradd --system --home-dir /opt/hw9 --shell /usr/sbin/nologin hw9
mkdir -p /opt/hw9
rm -rf /opt/hw9/repo && git clone --depth 1 "$REPO" /opt/hw9/repo
[ -x /opt/hw9/venv/bin/python ] || python3 -m venv /opt/hw9/venv
/opt/hw9/venv/bin/pip install -q -r /opt/hw9/repo/hw9/listener_requirements.txt

cat > /etc/systemd/system/hw9-listener.service <<UNIT
[Unit]
Description=HW9 forbidden-country listener
After=network-online.target
Wants=network-online.target

[Service]
User=hw9
ExecStart=/opt/hw9/venv/bin/python -u /opt/hw9/repo/hw9/forbidden_listener.py --project $PROJECT --subscription $SUB --bucket $BUCKET
Restart=always

[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable hw9-listener
systemctl restart hw9-listener
