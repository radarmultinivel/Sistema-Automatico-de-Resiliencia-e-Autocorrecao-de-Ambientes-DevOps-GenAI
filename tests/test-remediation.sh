#!/usr/bin/env bash
# Desenvolvido por L. A. Leandro - Sao Jose dos Campos - SP
# Data: 27/05/2026
#
# test-remediation.sh — Testes unitarios dos scripts de remediacao
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PASS=0
FAIL=0

pass() { PASS=$((PASS + 1)); echo "  ✓ $*"; }
fail() { FAIL=$((FAIL + 1)); echo "  ✗ $*"; }

echo "=== Testes Unitários: Scripts de Remediacao ==="
echo ""

# --- fetch-logs.sh ---
echo "--- fetch-logs.sh ---"

# V001: Sem argumentos
bash "$SCRIPT_DIR/scripts/fetch-logs.sh" 2>/dev/null && fail "V001" || pass "V001"

# V002: Argumento válido
bash "$SCRIPT_DIR/scripts/fetch-logs.sh" "auth-api" 5 > /dev/null 2>&1 && pass "V002" || fail "V002"

# V003: Linhas personalizadas
OUTPUT=$(bash "$SCRIPT_DIR/scripts/fetch-logs.sh" "payment" 3 2>/dev/null)
LINES=$(echo "$OUTPUT" | wc -l)
[ "$LINES" -le 3 ] && pass "V003" || fail "V003 (esperado <=3, got $LINES)"

# V004: Path traversal
bash "$SCRIPT_DIR/scripts/fetch-logs.sh" "../../etc/hosts" 2>/dev/null && fail "V004" || pass "V004"

# V005: Linha inválida
bash "$SCRIPT_DIR/scripts/fetch-logs.sh" "auth-api" "abc" 2>/dev/null && fail "V005" || pass "V005"

echo ""

# --- remediate-restart-pod.sh ---
echo "--- remediate-restart-pod.sh ---"

# V006: Sem argumentos
bash "$SCRIPT_DIR/scripts/remediate-restart-pod.sh" 2>/dev/null && fail "V006" || pass "V006"

# V007: Dry-run
OUTPUT=$(bash "$SCRIPT_DIR/scripts/remediate-restart-pod.sh" "auth-api" --dry-run 2>/dev/null)
echo "$OUTPUT" | grep -q "dry_run" && pass "V007" || fail "V007"

# V008: Path traversal
bash "$SCRIPT_DIR/scripts/remediate-restart-pod.sh" "../malicious" 2>/dev/null && fail "V008" || pass "V008"

echo ""

# --- remediate-clear-cache.sh ---
echo "--- remediate-clear-cache.sh ---"

# V009: Dry-run
OUTPUT=$(bash "$SCRIPT_DIR/scripts/remediate-clear-cache.sh" --dry-run 2>/dev/null)
echo "$OUTPUT" | grep -q "dry_run" && pass "V009" || fail "V009"

# V010: Execução normal (simulada)
OUTPUT=$(bash "$SCRIPT_DIR/scripts/remediate-clear-cache.sh" 2>/dev/null)
echo "$OUTPUT" | grep -q "remediated" && pass "V010" || fail "V010"

echo ""

# --- remediate-restart-service.sh ---
echo "--- remediate-restart-service.sh ---"

# V011: Sem argumentos
bash "$SCRIPT_DIR/scripts/remediate-restart-service.sh" 2>/dev/null && fail "V011" || pass "V011"

# V012: Dry-run
OUTPUT=$(bash "$SCRIPT_DIR/scripts/remediate-restart-service.sh" "payment-worker" --dry-run 2>/dev/null)
echo "$OUTPUT" | grep -q "dry_run" && pass "V012" || fail "V012"

# V013: Path traversal
bash "$SCRIPT_DIR/scripts/remediate-restart-service.sh" "../../evil" 2>/dev/null && fail "V013" || pass "V013"

echo ""

# --- Resumo ---
echo "Resultados: $PASS pass, $FAIL fail"
[ "$FAIL" -eq 0 ] || exit 1
