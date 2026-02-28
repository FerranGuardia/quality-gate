#!/usr/bin/env bash
# file-size.sh — Fail if any changed file exceeds MAX_FILE_LINES
# Usage: ./checks/file-size.sh [max_lines] [base_ref]

set -euo pipefail

MAX_LINES="${1:-600}"
BASE_REF="${2:-HEAD~1}"

ERRORS=0

echo "=== File Size Check (max ${MAX_LINES} lines) ==="

# Get changed files (tracked, non-deleted)
CHANGED_FILES=$(git diff --name-only --diff-filter=d "${BASE_REF}" 2>/dev/null || git diff --name-only --cached --diff-filter=d 2>/dev/null || echo "")

if [ -z "$CHANGED_FILES" ]; then
  echo "No changed files to check."
  exit 0
fi

while IFS= read -r file; do
  # Skip non-text files, configs, lockfiles
  case "$file" in
    *.lock|*.json|*.svg|*.png|*.jpg|*.ico|*.woff*|*.ttf|*.eot) continue ;;
  esac

  # Skip if file doesn't exist (deleted)
  [ -f "$file" ] || continue

  LINE_COUNT=$(wc -l < "$file" | tr -d ' ')

  if [ "$LINE_COUNT" -gt "$MAX_LINES" ]; then
    echo "FAIL: ${file} has ${LINE_COUNT} lines (max: ${MAX_LINES})"
    ERRORS=$((ERRORS + 1))
  fi
done <<< "$CHANGED_FILES"

if [ "$ERRORS" -gt 0 ]; then
  echo ""
  echo "${ERRORS} file(s) exceed ${MAX_LINES} lines. Refactor before committing."
  exit 1
fi

echo "All changed files are within ${MAX_LINES} lines."
exit 0
