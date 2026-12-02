#!/usr/bin/env bash
# Installation sur un serveur Linux (Ubuntu/Debian) : bash deploy/install_vps.sh
# Le bot tourne ensuite en service systemd : redemarre tout seul en cas de crash ou de reboot.
set -euo pipefail
APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"
sudo apt-get update -y && sudo apt-get install -y python3 python3-venv
python3 -m venv "$APP_DIR/.venv"
"$APP_DIR/.venv/bin/pip" install -r "$APP_DIR/requirements.txt"
if [ ! -f "$APP_DIR/.env" ]; then
  read -rp "URL du webhook Discord : " HOOK
  sed "s#^DISCORD_WEBHOOK_URL=.*#DISCORD_WEBHOOK_URL=$HOOK#" "$APP_DIR/.env.example" > "$APP_DIR/.env"
fi
sudo tee /etc/systemd/system/crous-bot.service >/dev/null <<UNIT
[Unit]
Description=CROUS Bot (logements -> Discord)
After=network-online.target
Wants=network-online.target

[Service]
User=$USER
WorkingDirectory=$APP_DIR
EnvironmentFile=$APP_DIR/.env
Environment=DATA_DIR=$APP_DIR/data PYTHONUNBUFFERED=1
ExecStart=$APP_DIR/.venv/bin/python $APP_DIR/crous_bot.py
Restart=always
RestartSec=15

[Install]
WantedBy=multi-user.target
UNIT
sudo systemctl daemon-reload
sudo systemctl enable --now crous-bot
set -a; . "$APP_DIR/.env"; set +a
"$APP_DIR/.venv/bin/python" "$APP_DIR/crous_bot.py" --test || true
echo "OK ! Logs en direct : journalctl -u crous-bot -f"
