#!/usr/bin/env bash
# Post-edit hook: prompt Claude to recompile after C# file edits
# Reads tool use result from stdin (JSON), checks if edited file is .cs
# Pure bash — no jq dependency

set -euo pipefail

input=$(cat)

# Extract file_path from tool_input JSON using grep/sed (no jq)
# Handles both "file_path" and "filePath" keys
file_path=""
if echo "$input" | grep -q '"file_path"'; then
  file_path=$(echo "$input" | grep -o '"file_path"\s*:\s*"[^"]*"' | head -1 | sed 's/.*"\([^"]*\)"$/\1/')
elif echo "$input" | grep -q '"filePath"'; then
  file_path=$(echo "$input" | grep -o '"filePath"\s*:\s*"[^"]*"' | head -1 | sed 's/.*"\([^"]*\)"$/\1/')
fi

# Only trigger for .cs files
if [[ "$file_path" != *.cs ]]; then
  exit 0
fi

# Extract just the filename for the message
filename=$(basename "$file_path")

cat <<EOF
{"systemMessage": "C# file '${filename}' was modified. Consider running recompile_scripts via mcp-unity to check for compilation errors."}
EOF
