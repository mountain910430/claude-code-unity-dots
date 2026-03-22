#!/usr/bin/env bash
# Unity DOTS Toolkit for Claude Code — Uninstaller
set -euo pipefail

PLUGIN_NAME="unity-dots-toolkit"
INSTALL_DIR="${HOME}/.claude/plugins/local/${PLUGIN_NAME}"

echo "=== Unity DOTS Toolkit — Uninstaller ==="
echo ""

if [ ! -d "$INSTALL_DIR" ]; then
  echo "Plugin not found at: $INSTALL_DIR"
  echo "Nothing to uninstall."
  exit 0
fi

echo "This will remove: $INSTALL_DIR"
read -p "Continue? [y/N] " confirm
if [[ "${confirm:-N}" != [yY] ]]; then
  echo "Aborted."
  exit 0
fi

rm -rf "$INSTALL_DIR"

echo ""
echo "Uninstalled successfully."
echo "Restart Claude Code to apply changes."
echo ""
echo "Note: Context7 MCP config in ~/.claude/mcp.json was NOT removed."
echo "Remove it manually if no longer needed."
