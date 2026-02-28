#!/usr/bin/env bash
# task-docs.sh — Validate task markdown files before merge
# Checks: all checkboxes marked, status = DONE, timestamps filled
# Usage: ./checks/task-docs.sh [task_dir] [completed_dir]

set -euo pipefail

TASK_DIR="${1:-.claude/tasks}"
COMPLETED_DIR="${2:-.claude/tasks/completed}"

ERRORS=0

echo "=== Task Documentation Check ==="

# Try to find the task file from the current branch name
BRANCH=$(git branch --show-current 2>/dev/null || echo "")

if [ -z "$BRANCH" ]; then
  echo "SKIP: Not on a branch, cannot determine task file."
  exit 0
fi

# Extract task ID from branch (e.g., task/RMP-034-i18n -> RMP-034)
TASK_ID=$(echo "$BRANCH" | grep -oP '[A-Z]+-\d+' | head -1 || echo "")

if [ -z "$TASK_ID" ]; then
  echo "SKIP: Branch '${BRANCH}' does not contain a task ID pattern."
  exit 0
fi

echo "Branch: ${BRANCH}"
echo "Task ID: ${TASK_ID}"

# Find the task file
TASK_FILE=$(find "${TASK_DIR}" "${COMPLETED_DIR}" -name "${TASK_ID}*" -type f 2>/dev/null | head -1 || echo "")

if [ -z "$TASK_FILE" ]; then
  echo "FAIL: No task file found for ${TASK_ID} in ${TASK_DIR} or ${COMPLETED_DIR}"
  exit 1
fi

echo "Task file: ${TASK_FILE}"

# Check 1: All checkboxes must be checked
UNCHECKED=$(grep -c '\- \[ \]' "$TASK_FILE" 2>/dev/null || echo "0")
if [ "$UNCHECKED" -gt 0 ]; then
  echo "FAIL: ${UNCHECKED} unchecked checkbox(es) in ${TASK_FILE}"
  grep -n '\- \[ \]' "$TASK_FILE" 2>/dev/null || true
  ERRORS=$((ERRORS + 1))
fi

# Check 2: Status must be DONE
STATUS_LINE=$(grep -i '^\*\*Status\*\*\|^Status:' "$TASK_FILE" 2>/dev/null | head -1 || echo "")
if [ -n "$STATUS_LINE" ]; then
  if ! echo "$STATUS_LINE" | grep -qi 'DONE\|COMPLETED\|FINISHED'; then
    echo "FAIL: Task status is not DONE: ${STATUS_LINE}"
    ERRORS=$((ERRORS + 1))
  fi
fi

# Check 3: Timestamps must not be empty/placeholder
for FIELD in "Started" "Finished"; do
  TS_LINE=$(grep -i "^${FIELD}\|^\*\*${FIELD}\*\*\|^- ${FIELD}" "$TASK_FILE" 2>/dev/null | head -1 || echo "")
  if [ -n "$TS_LINE" ]; then
    # Fail if the value is a dash, empty, or placeholder
    if echo "$TS_LINE" | grep -qP '(—|---|TBD|N/A|pending|\?\?)'; then
      echo "FAIL: ${FIELD} timestamp is missing or placeholder: ${TS_LINE}"
      ERRORS=$((ERRORS + 1))
    fi
  fi
done

# Check 4: Task file should be in completed directory (warning only)
if [[ "$TASK_FILE" != *"completed"* ]]; then
  echo "WARN: Task file is not in the completed/ folder yet."
fi

echo ""
if [ "$ERRORS" -gt 0 ]; then
  echo "${ERRORS} task documentation issue(s) found. Fix before merging."
  exit 1
fi

echo "Task documentation is complete."
exit 0
