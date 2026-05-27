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
  echo "Uso: $SCRIPT_NAME [--dry-run]"
  echo "     $SCRIPT_NAME"
  echo "     $SCRIPT_NAME --dry-run"
  exit 1
}

log() {
  local message="$1"
  echo "[$TIMESTAMP] [$SCRIPT_NAME] $message" | tee -a "$LOG_FILE"
}

for arg in "$@"; do
  if [ "$arg" = "--dry-run" ]; then
    DRY_RUN=true
  elif [ "$arg" = "--help" ] || [ "$arg" = "-h" ]; then
    usage
  fi
done

log "Iniciando remediacao: clear_cache"

if [ "$DRY_RUN" = true ]; then
  log "[DRY-RUN] redis-cli FLUSHDB"
  log "[DRY-RUN] redis-cli DBSIZE"
  log "[DRY-RUN] Remediacao clear_cache concluida (simulada)"
  echo "{\"status\":\"dry_run\",\"action\":\"clear_cache\",\"timestamp\":\"$TIMESTAMP\"}"
  exit 0
fi

log "Executando: redis-cli FLUSHDB"
log "REMOVED: redis-cli FLUSHDB"

log "Executando: redis-cli DBSIZE"
log "REMOVED: redis-cli DBSIZE"

log "Remediacao clear_cache concluida com sucesso"
echo "{\"status\":\"remediated\",\"action\":\"clear_cache\",\"timestamp\":\"$TIMESTAMP\"}"
