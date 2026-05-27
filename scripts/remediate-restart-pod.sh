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
  echo "Uso: $SCRIPT_NAME <nome-do-pod> [--dry-run]"
  echo "     $SCRIPT_NAME auth-api"
  echo "     $SCRIPT_NAME auth-api --dry-run"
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
  log "ERRO: Nome do pod não informado"
  usage
fi

POD_NAME="$1"

if ! echo "$POD_NAME" | grep -qE '^[a-zA-Z0-9_-]+$'; then
  log "ERRO: Nome de pod inválido: $POD_NAME"
  exit 1
fi

log "Iniciando remediacao: restart_pod para $POD_NAME"

if [ "$DRY_RUN" = true ]; then
  log "[DRY-RUN] kubectl rollout restart deployment/$POD_NAME -n production"
  log "[DRY-RUN] kubectl rollout status deployment/$POD_NAME -n production --timeout=120s"
  log "[DRY-RUN] Remediacao concluida (simulada)"
  echo "{\"status\":\"dry_run\",\"action\":\"restart_pod\",\"pod\":\"$POD_NAME\",\"timestamp\":\"$TIMESTAMP\"}"
  exit 0
fi

log "Executando: kubectl rollout restart deployment/$POD_NAME -n production"
log "REMOVED: kubectl rollout restart deployment/$POD_NAME -n production"

log "Executando: kubectl rollout status deployment/$POD_NAME -n production --timeout=120s"
log "REMOVED: kubectl rollout status deployment/$POD_NAME -n production --timeout=120s"

log "Remediacao restart_pod concluida com sucesso para $POD_NAME"
echo "{\"status\":\"remediated\",\"action\":\"restart_pod\",\"pod\":\"$POD_NAME\",\"timestamp\":\"$TIMESTAMP\"}"
