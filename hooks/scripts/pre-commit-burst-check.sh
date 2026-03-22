#!/usr/bin/env bash
# Pre-commit hook: scan staged C# files for common Burst-incompatible patterns
# Runs before Bash tool calls that contain "git commit"
# Pure bash — no jq dependency

set -euo pipefail

input=$(cat)

# Extract the bash command from tool_input
command_str=""
if echo "$input" | grep -q '"command"'; then
  command_str=$(echo "$input" | grep -o '"command"\s*:\s*"[^"]*"' | head -1 | sed 's/.*"\([^"]*\)"$/\1/')
fi

# Only trigger on git commit commands
if [[ "$command_str" != *"git commit"* ]]; then
  exit 0
fi

# Get staged .cs files (only Added, Copied, Modified)
staged=$(git diff --cached --name-only --diff-filter=ACM 2>/dev/null | grep '\.cs$' || true)

if [ -z "$staged" ]; then
  exit 0
fi

warnings=""

for f in $staged; do
  # Skip Editor scripts
  if [[ "$f" == *"/Editor/"* ]]; then
    continue
  fi

  # Skip files that aren't DOTS-related (quick check)
  if ! grep -ql 'ISystem\|IJobEntity\|IJobChunk\|IComponentData\|BurstCompile\|ICleanupComponentData' "$f" 2>/dev/null; then
    continue
  fi

  basename_f=$(basename "$f")

  # BURST-001: bool in DOTS code
  bool_lines=$(grep -n '\bbool\b' "$f" 2>/dev/null | grep -v '//' | grep -v 'MonoBehaviour' | grep -v 'burst-check:ignore' || true)
  if [ -n "$bool_lines" ]; then
    warnings="${warnings}BURST-001 [${basename_f}]: 'bool' found (use byte instead)\\n"
  fi

  # BURST-002: string in DOTS code
  string_lines=$(grep -n '\bstring\b' "$f" 2>/dev/null | grep -v '//' | grep -v 'using ' | grep -v 'summary' | grep -v 'FixedString' | grep -v 'MenuItem' | grep -v 'burst-check:ignore' || true)
  if [ -n "$string_lines" ]; then
    warnings="${warnings}BURST-002 [${basename_f}]: 'string' found (use FixedString)\\n"
  fi

  # BURST-004: Managed collections
  list_lines=$(grep -n 'List<\|Dictionary<\|HashSet<' "$f" 2>/dev/null | grep -v '//' | grep -v 'using ' | grep -v 'Native' | grep -v 'Fixed' | grep -v 'burst-check:ignore' || true)
  if [ -n "$list_lines" ]; then
    warnings="${warnings}BURST-004 [${basename_f}]: Managed collection found (use Native/Fixed variants)\\n"
  fi

  # BURST-005: virtual/abstract in structs
  virtual_lines=$(grep -n '\bvirtual\b\|\babstract\b' "$f" 2>/dev/null | grep -v '//' | grep -v 'burst-check:ignore' || true)
  if [ -n "$virtual_lines" ]; then
    warnings="${warnings}BURST-005 [${basename_f}]: virtual/abstract found in DOTS file\\n"
  fi

  # BURST-010: try/catch
  trycatch_lines=$(grep -n '\btry\b\|\bcatch\b\|\bfinally\b' "$f" 2>/dev/null | grep -v '//' | grep -v 'burst-check:ignore' || true)
  if [ -n "$trycatch_lines" ]; then
    warnings="${warnings}BURST-010 [${basename_f}]: try/catch/finally found (not Burst-compatible)\\n"
  fi
done

if [ -n "$warnings" ]; then
  # Escape for JSON
  escaped=$(printf '%s' "$warnings" | sed 's/"/\\"/g')
  printf '{"systemMessage": "Burst compatibility warnings on staged files:\\n%s\\nReview these before committing. Use burst-check:ignore comment to suppress false positives."}' "$escaped"
fi

exit 0
