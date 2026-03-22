#!/usr/bin/env bash
# Unity DOTS Toolkit for Claude Code — Installer
# Works on macOS, Linux, Windows Git Bash
set -euo pipefail

PLUGIN_NAME="unity-dots-toolkit"
CLAUDE_DIR="${HOME}/.claude"
INSTALL_DIR="${CLAUDE_DIR}/plugins/local/${PLUGIN_NAME}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== Unity DOTS Toolkit for Claude Code ==="
echo ""

# Ensure ~/.claude exists
if [ ! -d "$CLAUDE_DIR" ]; then
  echo "Creating ${CLAUDE_DIR}..."
  mkdir -p "$CLAUDE_DIR"
fi

# Check for existing installation
if [ -d "$INSTALL_DIR" ]; then
  echo "Existing installation found at: $INSTALL_DIR"
  read -p "Overwrite? [y/N] " confirm
  if [[ "${confirm:-N}" != [yY] ]]; then
    echo "Aborted."
    exit 0
  fi
  rm -rf "$INSTALL_DIR"
fi

# Create plugin directory
mkdir -p "$INSTALL_DIR"

# Copy plugin contents
echo "Installing plugin files..."
cp -r "$SCRIPT_DIR/.claude-plugin" "$INSTALL_DIR/"
cp -r "$SCRIPT_DIR/skills" "$INSTALL_DIR/"
cp -r "$SCRIPT_DIR/hooks" "$INSTALL_DIR/"
cp -r "$SCRIPT_DIR/templates" "$INSTALL_DIR/" 2>/dev/null || true

# Make hook scripts executable
if [ -d "$INSTALL_DIR/hooks/scripts" ]; then
  chmod +x "$INSTALL_DIR/hooks/scripts/"*.sh 2>/dev/null || true
fi

# --- Context7 MCP (optional) ---
MCP_FILE="${CLAUDE_DIR}/mcp.json"
if [ -f "$MCP_FILE" ]; then
  if grep -q '"context7"' "$MCP_FILE" 2>/dev/null; then
    echo "Context7 MCP already configured — skipping."
  else
    echo ""
    read -p "Add Context7 MCP server for Unity DOTS docs? [y/N] " add_ctx7
    if [[ "${add_ctx7:-N}" == [yY] ]]; then
      echo "NOTE: Context7 requires npx (Node.js). Add manually if npx is not available."
      echo "  To add manually, merge the following into ${MCP_FILE}:"
      echo '  "context7": { "command": "npx", "args": ["-y", "@upstash/context7-mcp@latest"] }'
    fi
  fi
else
  echo ""
  echo "No mcp.json found. To add Context7 for Unity DOTS docs, create ${MCP_FILE} with:"
  echo '{'
  echo '  "mcpServers": {'
  echo '    "context7": { "command": "npx", "args": ["-y", "@upstash/context7-mcp@latest"] }'
  echo '  }'
  echo '}'
fi

echo ""
echo "=== Installation Complete ==="
echo ""
echo "Installed to: $INSTALL_DIR"
echo ""
echo "Available commands:"
echo "  /burst-check [path]  — Scan for Burst-incompatible patterns"
echo "  /ecs-guard [path]    — Validate ECS architectural constraints"
echo ""
echo "Auto-applied skills:"
echo "  dots-conventions     — DOTS best practices (Claude-only)"
echo ""
echo "Hooks installed:"
echo "  PostToolUse  — Recompile prompt after .cs edits"
echo "  PreToolUse   — Burst lint on git commit"
echo ""
echo "Template available:"
echo "  templates/CLAUDE-DOTS-ADDENDUM.md — Append to your project's CLAUDE.md"
echo ""
echo "Restart Claude Code to activate."
