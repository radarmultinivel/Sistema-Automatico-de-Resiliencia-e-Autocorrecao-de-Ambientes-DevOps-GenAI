#!/usr/bin/env bash
# Desenvolvido por L. A. Leandro - Sao Jose dos Campos - SP
# Data: 27/05/2026
set -euo pipefail

SCRIPT_NAME="$(basename "$0")"
LOG_DIR="/logs"
LOG_FILE="$LOG_DIR/execution.log"
TIMESTAMP="$(date '+%Y-%m-%d %H:%M:%S')"
DRY_RUN=false

usage() {
  echo "Uso: $SCRIPT_NAME <nome-do-servico> [--dry-run]"
  echo "     $SCRIPT_NAME payment-worker"
  echo "     $SCRIPT_NAME payment-worker --dry-run"
  exit 1
}

log() {
  local message="$1"
  echo "[$TIMESTAMP] [$SCRIPT_NAME] $message" | tee -a "$LOG_FILE"
}

ARGS=()
for arg in "$@"; do
  if [ "$arg" = "--dry-run" ]; then
    DRY_RUN=true
  else
    ARGS+=("$arg")
  fi
done

set -- "${ARGS[@]}"

if [ $# -lt 1 ]; then
  log "ERRO: Nome do serviço não informado"
  usage
fi

SERVICE_NAME="$1"

if ! echo "$SERVICE_NAME" | grep -qE '^[a-zA-Z0-9_-]+$'; then
  log "ERRO: Nome de serviço inválido: $SERVICE_NAME"
  exit 1
fi

log "Iniciando remediacao: restart_service para $SERVICE_NAME"

if [ "$DRY_RUN" = true ]; then
  log "[DRY-RUN] systemctl restart $SERVICE_NAME"
  log "[DRY-RUN] systemctl status $SERVICE_NAME --no-pager"
  log "[DRY-RUN] Remediacao restart_service concluida (simulada)"
  echo "{\"status\":\"dry_run\",\"action\":\"restart_service\",\"service\":\"$SERVICE_NAME\",\"timestamp\":\"$TIMESTAMP\"}"
  exit 0
fi

log "Executando: systemctl restart $SERVICE_NAME"
log "REMOVED: systemctl restart $SERVICE_NAME"

log "Executando: systemctl status $SERVICE_NAME --no-pager"
log "REMOVED: systemctl status $SERVICE_NAME --no-pager --lines=10"

log "Remediacao restart_service concluida com sucesso para $SERVICE_NAME"
echo "{\"status\":\"remediated\",\"action\":\"restart_service\",\"service\":\"$SERVICE_NAME\",\"timestamp\":\"$TIMESTAMP\"}"
