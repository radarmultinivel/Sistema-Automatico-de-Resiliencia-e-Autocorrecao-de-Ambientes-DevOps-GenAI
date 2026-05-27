#!/usr/bin/env bash
# Desenvolvido por L. A. Leandro - Sao Jose dos Campos - SP
# Data: 27/05/2026
#
# test-workflow.sh — Teste de integracao da pipeline de auto-cura
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
LOG_DIR="$SCRIPT_DIR/logs"
TIMESTAMP="$(date '+%Y-%m-%d %H:%M:%S')"
PASS=0
FAIL=0
TOTAL=0

mkdir -p "$LOG_DIR"

log() {
  echo "[$TIMESTAMP] $*"
}

pass() {
  PASS=$((PASS + 1))
  TOTAL=$((TOTAL + 1))
  echo "  ✓ PASS: $*"
}

fail() {
  FAIL=$((FAIL + 1))
  TOTAL=$((TOTAL + 1))
  echo "  ✗ FAIL: $*"
}

summary() {
  echo ""
  echo "=== Resumo dos Testes ==="
  echo "Total: $TOTAL | Pass: $PASS | Fail: $FAIL"
  if [ "$FAIL" -gt 0 ]; then
    echo "Status: FALHA"
    return 1
  fi
  echo "Status: SUCESSO"
}

cleanup() {
  rm -f /tmp/test-*.log /tmp/test-*.json /tmp/simulate-alert-response.json
}
trap cleanup EXIT

# ============================================================
echo "============================================"
echo " Teste da Pipeline de Auto-Cura (DevOps GenAI)"
echo "============================================"
echo ""

# ============================================================
# TESTE 1: fetch-logs.sh — validação de argumentos
# ============================================================
echo "[Teste 1] fetch-logs.sh — sem argumentos deve falhar"
if bash "$SCRIPT_DIR/scripts/fetch-logs.sh" 2>/dev/null; then
  fail "Deveria falhar sem argumentos"
else
  pass "Sem argumentos retorna erro"
fi

echo "[Teste 2] fetch-logs.sh — nome de serviço inválido"
if bash "$SCRIPT_DIR/scripts/fetch-logs.sh" "../../etc/passwd" 2>/dev/null; then
  fail "Deveria rejeitar path traversal"
else
  pass "Rejeita path traversal"
fi

echo "[Teste 3] fetch-logs.sh — número de linhas inválido"
if bash "$SCRIPT_DIR/scripts/fetch-logs.sh" "auth-api" "abc" 2>/dev/null; then
  fail "Deveria rejeitar linhas não numéricas"
else
  pass "Rejeita linhas não numéricas"
fi

echo "[Teste 4] fetch-logs.sh — execução normal"
OUTPUT=$(bash "$SCRIPT_DIR/scripts/fetch-logs.sh" "auth-api" 5 2>/dev/null)
if echo "$OUTPUT" | grep -q "ERROR"; then
  pass "Coletou logs com sucesso (5 linhas)"
else
  fail "Não retornou logs"
fi

# ============================================================
# TESTE 2: remediate-restart-pod.sh — dry-run
# ============================================================
echo "[Teste 5] remediate-restart-pod.sh — sem argumentos deve falhar"
if bash "$SCRIPT_DIR/scripts/remediate-restart-pod.sh" 2>/dev/null; then
  fail "Deveria falhar sem argumentos"
else
  pass "Sem argumentos retorna erro"
fi

echo "[Teste 6] remediate-restart-pod.sh — dry-run"
OUTPUT=$(bash "$SCRIPT_DIR/scripts/remediate-restart-pod.sh" "auth-api" --dry-run 2>/dev/null)
if echo "$OUTPUT" | grep -q "dry_run"; then
  pass "Dry-run executado com sucesso"
else
  fail "Dry-run não retornou status esperado"
fi

echo "[Teste 7] remediate-restart-pod.sh — path traversal"
if bash "$SCRIPT_DIR/scripts/remediate-restart-pod.sh" "../../evil" 2>/dev/null; then
  fail "Deveria rejeitar path traversal"
else
  pass "Rejeita path traversal"
fi

# ============================================================
# TESTE 3: remediate-clear-cache.sh — dry-run
# ============================================================
echo "[Teste 8] remediate-clear-cache.sh — dry-run"
OUTPUT=$(bash "$SCRIPT_DIR/scripts/remediate-clear-cache.sh" --dry-run 2>/dev/null)
if echo "$OUTPUT" | grep -q "dry_run"; then
  pass "Dry-run clear_cache com sucesso"
else
  fail "Dry-run não retornou status esperado"
fi

# ============================================================
# TESTE 4: remediate-restart-service.sh — dry-run
# ============================================================
echo "[Teste 9] remediate-restart-service.sh — sem argumentos deve falhar"
if bash "$SCRIPT_DIR/scripts/remediate-restart-service.sh" 2>/dev/null; then
  fail "Deveria falhar sem argumentos"
else
  pass "Sem argumentos retorna erro"
fi

echo "[Teste 10] remediate-restart-service.sh — dry-run"
OUTPUT=$(bash "$SCRIPT_DIR/scripts/remediate-restart-service.sh" "payment-worker" --dry-run 2>/dev/null)
if echo "$OUTPUT" | grep -q "dry_run"; then
  pass "Dry-run restart_service com sucesso"
else
  fail "Dry-run não retornou status esperado"
fi

# ============================================================
# TESTE 5: simulate-alert.sh
# ============================================================
echo "[Teste 11] simulate-alert.sh — dry-run"
OUTPUT=$(bash "$SCRIPT_DIR/scripts/simulate-alert.sh --dry-run 2>/dev/null)
if echo "$OUTPUT" | grep -q "DRY-RUN"; then
  pass "Simulação dry-run com sucesso"
else
  fail "Simulação dry-run não retornou esperado"
fi

# ============================================================
# TESTE 6: Logs
# ============================================================
echo "[Teste 12] Logs — verificar se diretório de logs existe"
if [ -d "$LOG_DIR" ]; then
  pass "Diretório de logs existe"
else
  fail "Diretório de logs não encontrado"
fi

echo "[Teste 13] Logs — verificar escrita de log"
bash "$SCRIPT_DIR/scripts/remediate-restart-pod.sh" "test-service" --dry-run 2>/dev/null || true
if [ -f "$LOG_DIR/execution.log" ]; then
  pass "Arquivo de logs foi criado"
else
  fail "Arquivo de logs não foi criado"
fi

# ============================================================
# TESTE 7: Workflow JSON
# ============================================================
echo "[Teste 14] Workflow JSON — arquivo existe"
if [ -f "$SCRIPT_DIR/workflows/auto-healing-workflow.json" ]; then
  pass "Workflow JSON existe"
else
  fail "Workflow JSON não encontrado"
fi

echo "[Teste 15] Workflow JSON — JSON válido"
if python -m json.tool "$SCRIPT_DIR/workflows/auto-healing-workflow.json" > /dev/null 2>&1; then
  pass "Workflow JSON é válido"
else
  fail "Workflow JSON inválido"
fi

echo "[Teste 16] Workflow JSON — contém webhook"
if grep -q "Webhook Receptor" "$SCRIPT_DIR/workflows/auto-healing-workflow.json"; then
  pass "Workflow contém nó Webhook"
else
  fail "Workflow sem nó Webhook"
fi

echo "[Teste 17] Workflow JSON — contém nó de IA"
if grep -q "Diagnóstico IA" "$SCRIPT_DIR/workflows/auto-healing-workflow.json"; then
  pass "Workflow contém nó de Diagnóstico IA"
else
  fail "Workflow sem nó de IA"
fi

echo "[Teste 18] Workflow JSON — contém nós de remediacao"
if grep -q "Restart Pod" "$SCRIPT_DIR/workflows/auto-healing-workflow.json"; then
  pass "Workflow contém nó de restart pod"
else
  fail "Workflow sem nó de restart pod"
fi

# ============================================================
# TESTE 8: README e docs
# ============================================================
echo "[Teste 19] README.md existe"
if [ -f "$SCRIPT_DIR/README.md" ]; then
  pass "README.md existe"
else
  fail "README.md não encontrado"
fi

echo "[Teste 20] Architecture.md existe"
if [ -f "$SCRIPT_DIR/docs/architecture.md" ]; then
  pass "architecture.md existe"
else
  fail "architecture.md nao encontrado"
fi

# ============================================================
echo ""
summary
