#!/usr/bin/env bash
# gate.sh — Quality gate orchestrator
# Runs all checks (semgrep + pipeline scripts) and reports pass/fail.
# Exit 0 = all passed, Exit 1 = at least one failed.
#
# Usage:
#   .quality-gate/gate.sh              # from project root
#   GATE_CONFIG=gate.config ./gate.sh   # custom config path

set -uo pipefail

# --- Resolve paths ---
GATE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(pwd)"
CONFIG_FILE="${GATE_CONFIG:-${PROJECT_ROOT}/gate.config}"

# --- Defaults ---
MAX_FILE_LINES=600
COVERAGE_THRESHOLD=90
TEST_COMMAND="npm run test:unit -- --coverage"
TASK_DIR=".claude/tasks"
COMPLETED_DIR=".claude/tasks/completed"
SKIP_TASK_DOCS=false
SKIP_COVERAGE=false
SKIP_FILE_SIZE=false
SKIP_SEMGREP=false
BASE_REF="HEAD~1"
EXTRA_SEMGREP_ARGS=""

# --- Load config if present ---
if [ -f "$CONFIG_FILE" ]; then
  echo "Loading config: ${CONFIG_FILE}"
  # shellcheck source=/dev/null
  source "$CONFIG_FILE"
else
  echo "No gate.config found, using defaults."
fi

echo ""
echo "╔══════════════════════════════════════╗"
echo "║        QUALITY GATE                  ║"
echo "╚══════════════════════════════════════╝"
echo ""

TOTAL_ERRORS=0
RESULTS=()

# --- Helper ---
run_check() {
  local name="$1"
  shift
  echo "────────────────────────────────────"
  echo "▶ ${name}"
  echo "────────────────────────────────────"
  if "$@"; then
    RESULTS+=("PASS: ${name}")
    echo ""
  else
    RESULTS+=("FAIL: ${name}")
    TOTAL_ERRORS=$((TOTAL_ERRORS + 1))
    echo ""
  fi
}

# --- 1. Semgrep ---
if [ "$SKIP_SEMGREP" = "false" ]; then
  run_check "Semgrep Rules" \
    semgrep --config "${GATE_DIR}/semgrep/" \
    --error \
    --no-git-ignore \
    --metrics off \
    $EXTRA_SEMGREP_ARGS \
    "${PROJECT_ROOT}"
else
  echo "SKIP: Semgrep (disabled in config)"
  RESULTS+=("SKIP: Semgrep")
fi

# --- 2. File Size ---
if [ "$SKIP_FILE_SIZE" = "false" ]; then
  run_check "File Size (max ${MAX_FILE_LINES} lines)" \
    bash "${GATE_DIR}/checks/file-size.sh" "$MAX_FILE_LINES" "$BASE_REF"
else
  echo "SKIP: File Size (disabled in config)"
  RESULTS+=("SKIP: File Size")
fi

# --- 3. Task Docs ---
if [ "$SKIP_TASK_DOCS" = "false" ]; then
  run_check "Task Documentation" \
    bash "${GATE_DIR}/checks/task-docs.sh" "$TASK_DIR" "$COMPLETED_DIR"
else
  echo "SKIP: Task Docs (disabled in config)"
  RESULTS+=("SKIP: Task Docs")
fi

# --- 4. Coverage ---
if [ "$SKIP_COVERAGE" = "false" ]; then
  run_check "Test Coverage (min ${COVERAGE_THRESHOLD}%)" \
    bash "${GATE_DIR}/checks/coverage.sh" "$COVERAGE_THRESHOLD" "$TEST_COMMAND"
else
  echo "SKIP: Coverage (disabled in config)"
  RESULTS+=("SKIP: Coverage")
fi

# --- Summary ---
echo ""
echo "╔══════════════════════════════════════╗"
echo "║           RESULTS                    ║"
echo "╚══════════════════════════════════════╝"

for r in "${RESULTS[@]}"; do
  if [[ "$r" == FAIL* ]]; then
    echo "  ✗ ${r}"
  elif [[ "$r" == SKIP* ]]; then
    echo "  ○ ${r}"
  else
    echo "  ✓ ${r}"
  fi
done

echo ""

if [ "$TOTAL_ERRORS" -gt 0 ]; then
  echo "GATE FAILED — ${TOTAL_ERRORS} check(s) did not pass."
  echo "Fix the issues above and retry."
  exit 1
fi

echo "GATE PASSED — all checks succeeded."
exit 0
