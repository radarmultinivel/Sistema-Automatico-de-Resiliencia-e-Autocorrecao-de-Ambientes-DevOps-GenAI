#!/usr/bin/env bash
# Desenvolvido por L. A. Leandro - Sao Jose dos Campos - SP
# Data: 27/05/2026
set -euo pipefail

SCRIPT_NAME="$(basename "$0")"
LOG_DIR="/logs"
LOG_FILE="$LOG_DIR/execution.log"
TIMESTAMP="$(date '+%Y-%m-%d %H:%M:%S')"

usage() {
  echo "Uso: $SCRIPT_NAME <nome-do-servico> [numero-de-linhas]"
  echo "     $SCRIPT_NAME auth-api 50"
  exit 1
}

log() {
  local message="$1"
  echo "[$TIMESTAMP] [$SCRIPT_NAME] $message" | tee -a "$LOG_FILE"
}

if [ $# -lt 1 ]; then
  log "ERRO: Nome do serviço não informado"
  usage
fi

SERVICE="$1"
LINES="${2:-20}"

if ! echo "$SERVICE" | grep -qE '^[a-zA-Z0-9_-]+$'; then
  log "ERRO: Nome de serviço inválido: $SERVICE"
  exit 1
fi

if ! echo "$LINES" | grep -qE '^[0-9]+$'; then
  log "ERRO: Número de linhas inválido: $LINES"
  exit 1
fi

if [ "$LINES" -lt 1 ] || [ "$LINES" -gt 1000 ]; then
  log "ERRO: Número de linhas deve estar entre 1 e 1000"
  exit 1
fi

SIMULATED_LOG="/tmp/logs/$SERVICE.log"

mkdir -p /tmp/logs

if [ ! -f "$SIMULATED_LOG" ]; then
  cat > "$SIMULATED_LOG" << EOF
[2026-05-27 17:50:00] INFO  $SERVICE - Server started on port 8080
[2026-05-27 17:51:00] DEBUG $SERVICE - Health check ping: OK
[2026-05-27 17:52:00] INFO  $SERVICE - Request GET /api/users -> 200 OK
[2026-05-27 17:53:00] WARN  $SERVICE - Connection pool at 75% capacity
[2026-05-27 17:54:00] ERROR $SERVICE - Request timeout after 30s
[2026-05-27 17:54:01] ERROR $SERVICE - Failed to connect to database
[2026-05-27 17:54:02] ERROR $SERVICE - Circuit breaker opened for db-connection
[2026-05-27 17:54:03] ERROR $SERVICE - HTTP 503 Service Unavailable
[2026-05-27 17:54:04] ERROR $SERVICE - Connection refused: database:5432
[2026-05-27 17:55:00] FATAL $SERVICE - Maximum retries exceeded, shutting down
EOF
fi

log "Coletando as últimas $LINES linhas do serviço $SERVICE"
tail -n "$LINES" "$SIMULATED_LOG"
