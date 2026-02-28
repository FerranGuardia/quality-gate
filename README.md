# quality-gate

Reusable quality gate for AI-assisted development pipelines.
Runs Semgrep rules + pipeline checks as a single pass/fail gate.

## Quick Start

1. Copy this folder into your project (or add as git submodule):
   ```bash
   cp -r /path/to/quality-gate .quality-gate
   # or
   git submodule add <repo-url> .quality-gate
   ```

2. Copy and customize the config:
   ```bash
   cp .quality-gate/gate.config.example gate.config
   ```

3. Run the gate:
   ```bash
   .quality-gate/gate.sh
   ```

## What It Checks

### Semgrep Rules
| File | What it catches |
|------|----------------|
| `security.yml` | Hardcoded secrets, dangerous functions, SQL injection, unsafe HTML |
| `ai-hygiene.yml` | console.log, eslint-disable, ts-ignore, TODO/FIXME, `any` type |
| `code-quality.yml` | Empty catch blocks, magic numbers |

### Pipeline Checks
| Script | What it checks |
|--------|---------------|
| `file-size.sh` | Changed files must be under 600 lines (configurable) |
| `task-docs.sh` | Task markdown: all checkboxes checked, status DONE, timestamps filled |
| `coverage.sh` | Unit test coverage must meet threshold (default 90%) |

## Configuration

Create `gate.config` in your project root (see `gate.config.example`):

```bash
MAX_FILE_LINES=600
COVERAGE_THRESHOLD=90
TEST_COMMAND="npm run test:unit -- --coverage"
TASK_DIR=".claude/tasks"
COMPLETED_DIR=".claude/tasks/completed"
SKIP_TASK_DOCS=false
SKIP_COVERAGE=false
SKIP_FILE_SIZE=false
SKIP_SEMGREP=false
```

## AI Pipeline Integration

The gate returns exit code 0 (pass) or 1 (fail).
Your AI pipeline should:

1. Run `.quality-gate/gate.sh`
2. If exit 1: parse the output, feed errors back to the AI agent
3. AI fixes the issues
4. Retry (max 3 attempts)
5. If still failing after 3 retries: escalate to human

## Requirements

- `semgrep` (install: `pip install semgrep`)
- `bash` (git bash on Windows)
- `git` (for diff-based checks)
