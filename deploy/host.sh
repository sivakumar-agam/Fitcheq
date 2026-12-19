#!/bin/bash
# Builds and serves Fitcheq on three ports so a dev tunnel can expose them.
#   5010  API            5011  Gym owner console            5012  Admin panel
# Usage: deploy/host.sh [build|start|stop|status]   Logs and codes: $LOGS
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
T=${TUNNEL_PREFIX:-https://5tldtcg4}; D=${TUNNEL_SUFFIX:-inc1.devtunnels.ms}
API="$T-5010.$D"; CONSOLE="$T-5011.$D"; ADMIN="$T-5012.$D"
LOGS=${LOGS:-$HOME/.cache/fitcheq-logs}; mkdir -p "$LOGS"
build() {
  (cd "$ROOT/backend" && pnpm build)
  (cd "$ROOT/ownerconsole" && VITE_API_URL="$API/v1" npx vite build)
  (cd "$ROOT/Adminpanel" && VITE_API_URL="$API/v1" VITE_CONSOLE_URL="$CONSOLE" npx vite build)
}
unit() { systemd-run --user --unit="$1" --collect -E PATH="$PATH" --working-directory="$2" sh -c "exec $3 > $LOGS/$1.log 2>&1" >/dev/null; }
start() {
  unit fq-api "$ROOT/backend" "env PORT=5010 OTP_DEV_ECHO=1 ADMIN_ORIGINS=$CONSOLE,$ADMIN,http://localhost:5174,http://localhost:5191,http://localhost:5192,http://localhost:5193,http://localhost:5194 node --env-file=.env dist/main"
  unit fq-console "$ROOT/ownerconsole" "npx vite preview --host 0.0.0.0 --port 5011 --strictPort"
  unit fq-admin "$ROOT/Adminpanel" "npx vite preview --host 0.0.0.0 --port 5012 --strictPort"
}
stop() { systemctl --user stop fq-api fq-console fq-admin 2>/dev/null || true; }
case "${1:-start}" in
  build) build ;; start) stop; start ;; stop) stop ;;
  status) systemctl --user is-active fq-api fq-console fq-admin ;;
esac
