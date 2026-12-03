#!/usr/bin/env bash
set -e

APP_PORT="${PORT:-2785}"
export PORT="$APP_PORT"

echo "[+] Starting OpenWA WhatsApp Gateway (Baileys lightweight mode) on port ${APP_PORT}..."
cd /app/OpenWA
mkdir -p data/sessions data/media data/plugins

node dist/main.js &
OPENWA_PID=$!

echo "[*] Waiting for OpenWA server to become ready on http://127.0.0.1:${APP_PORT}/api/health..."
for i in $(seq 1 45); do
    if ! kill -0 "$OPENWA_PID" 2>/dev/null; then
        echo "[!] OpenWA process exited unexpectedly during startup!"
        exit 1
    fi
    if curl -sf "http://127.0.0.1:${APP_PORT}/api/health" > /dev/null 2>&1; then
        echo "[✓] OpenWA is UP and HEALTHY on port ${APP_PORT}!"
        break
    fi
    sleep 2
done

cd /app
echo "[+] Starting International English Client & Automation Listener..."
export OPENWA_URL="http://127.0.0.1:${APP_PORT}"
python -u whatsapp_research_engine.py &
BOT_PID=$!

# Keep running while both processes are healthy
wait -n "$OPENWA_PID" "$BOT_PID"
