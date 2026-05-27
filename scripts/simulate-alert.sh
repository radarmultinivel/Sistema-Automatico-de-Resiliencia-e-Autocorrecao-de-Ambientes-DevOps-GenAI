#!/usr/bin/env bash
# Desenvolvido por L. A. Leandro - Sao Jose dos Campos - SP
# Data: 27/05/2026
set -euo pipefail

SCRIPT_NAME="$(basename "$0")"
WEBHOOK_URL="${WEBHOOK_URL:-http://localhost:5678/webhook/auto-heal}"
TIMESTAMP="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
DRY_RUN=false

usage() {
  echo "Uso: $SCRIPT_NAME [opcoes]"
  echo ""
  echo "Opcoes:"
  echo "  --dry-run              Simula sem enviar requisição"
  echo "  --url URL              URL do webhook (padrao: $WEBHOOK_URL)"
  echo "  --service NAME         Nome do serviço (padrao: auth-api)"
  echo "  --severity LEVEL       Severidade: critical|high|medium|low (padrao: critical)"
  echo "  --message MSG          Mensagem do alerta (padrao: 503 timeout)"
  echo "  --source SOURCE        Fonte: datadog|grafana|prometheus (padrao: datadog)"
  echo "  -h, --help             Mostra esta ajuda"
  echo ""
  echo "Exemplos:"
  echo "  $SCRIPT_NAME"
  echo "  $SCRIPT_NAME --dry-run"
  echo "  $SCRIPT_NAME --service payment-worker --severity high --message \"High latency detected\""
  exit 0
}

SERVICE="auth-api"
SEVERITY="critical"
MESSAGE="503 Service Unavailable - timeout exceeded"
SOURCE="datadog"

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run)    DRY_RUN=true; shift ;;
    --url)        WEBHOOK_URL="$2"; shift 2 ;;
    --service)    SERVICE="$2"; shift 2 ;;
    --severity)   SEVERITY="$2"; shift 2 ;;
    --message)    MESSAGE="$2"; shift 2 ;;
    --source)     SOURCE="$2"; shift 2 ;;
    -h|--help)    usage ;;
    *)            echo "Opcao desconhecida: $1"; usage ;;
  esac
done

PAYLOAD=$(cat <<EOF
{
  "service": "$SERVICE",
  "severity": "$SEVERITY",
  "message": "$MESSAGE",
  "timestamp": "$TIMESTAMP",
  "source": "$SOURCE"
}
EOF
)

echo "=== Simulador de Alerta ==="
echo "URL:       $WEBHOOK_URL"
echo "Service:   $SERVICE"
echo "Severity:  $SEVERITY"
echo "Message:   $MESSAGE"
echo "Source:    $SOURCE"
echo "Timestamp: $TIMESTAMP"
echo ""

if [ "$DRY_RUN" = true ]; then
  echo "[DRY-RUN] Payload que seria enviado:"
  echo "$PAYLOAD" | python -m json.tool 2>/dev/null || echo "$PAYLOAD"
  echo ""
  echo "[DRY-RUN] Para enviar, execute sem --dry-run"
  exit 0
fi

echo "Enviando alerta..."
HTTP_RESPONSE=$(curl -s -o /tmp/simulate-alert-response.json -w "%{http_code}" \
  -X POST "$WEBHOOK_URL" \
  -H "Content-Type: application/json" \
  -d "$PAYLOAD")

echo ""
echo "=== Resposta ==="
echo "HTTP Status: $HTTP_RESPONSE"
echo ""
if [ -f /tmp/simulate-alert-response.json ]; then
  python -m json.tool /tmp/simulate-alert-response.json 2>/dev/null || cat /tmp/simulate-alert-response.json
fi

if [ "$HTTP_RESPONSE" = "200" ]; then
  echo ""
  echo "Alerta processado com sucesso!"
  exit 0
else
  echo ""
  echo "Falha ao processar alerta (HTTP $HTTP_RESPONSE)"
  exit 1
fi
