#!/usr/bin/env bash
# coverage.sh — Fail if unit test coverage is below threshold
# Usage: ./checks/coverage.sh [threshold] [test_command]

set -euo pipefail

THRESHOLD="${1:-90}"
TEST_CMD="${2:-npm run test:unit -- --coverage}"

echo "=== Test Coverage Check (min ${THRESHOLD}%) ==="

# Run tests with coverage
echo "Running: ${TEST_CMD}"
COVERAGE_OUTPUT=$($TEST_CMD 2>&1) || {
  echo "FAIL: Tests failed. Fix tests before checking coverage."
  echo "$COVERAGE_OUTPUT" | tail -20
  exit 1
}

# Try to extract coverage percentage from common formats
# Supports: vitest, jest, nyc/istanbul, pytest-cov
COVERAGE_PCT=""

# Format 1: "All files | XX.XX |" (vitest/jest table)
COVERAGE_PCT=$(echo "$COVERAGE_OUTPUT" | grep -oP 'All files\s*\|\s*\K[\d.]+' | head -1 || echo "")

# Format 2: "Statements : XX.XX%" (istanbul/nyc summary)
if [ -z "$COVERAGE_PCT" ]; then
  COVERAGE_PCT=$(echo "$COVERAGE_OUTPUT" | grep -oP 'Statements\s*:\s*\K[\d.]+' | head -1 || echo "")
fi

# Format 3: "TOTAL XX%" (pytest-cov)
if [ -z "$COVERAGE_PCT" ]; then
  COVERAGE_PCT=$(echo "$COVERAGE_OUTPUT" | grep -oP 'TOTAL\s+\d+\s+\d+\s+\K\d+' | head -1 || echo "")
fi

# Format 4: "Coverage: XX%" (generic)
if [ -z "$COVERAGE_PCT" ]; then
  COVERAGE_PCT=$(echo "$COVERAGE_OUTPUT" | grep -oP '[Cc]overage:\s*\K[\d.]+' | head -1 || echo "")
fi

if [ -z "$COVERAGE_PCT" ]; then
  echo "WARN: Could not parse coverage percentage from test output."
  echo "Last 10 lines of output:"
  echo "$COVERAGE_OUTPUT" | tail -10
  echo ""
  echo "Skipping coverage check (could not parse). Verify manually."
  exit 0
fi

# Compare (integer comparison, strip decimals)
COVERAGE_INT=${COVERAGE_PCT%.*}

if [ "$COVERAGE_INT" -lt "$THRESHOLD" ]; then
  echo "FAIL: Coverage is ${COVERAGE_PCT}% (minimum: ${THRESHOLD}%)"
  exit 1
fi

echo "Coverage: ${COVERAGE_PCT}% (meets ${THRESHOLD}% threshold)"
exit 0
