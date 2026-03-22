# Unity DOTS Toolkit for Claude Code

A Claude Code plugin that enhances AI-assisted Unity DOTS development with Burst compatibility checking, ECS architecture validation, and DOTS coding conventions.

## Features

### Skills (Commands)

| Command | Description |
|---------|-------------|
| `/burst-check [path]` | Scan C# files for 10 Burst-incompatible patterns (bool, string, managed collections, etc.) |
| `/ecs-guard [path]` | Validate 7 ECS architectural constraints (sync points, system order, grid wrapping, etc.) |

### Auto-Applied Skills

| Skill | Description |
|-------|-------------|
| `dots-conventions` | Background knowledge for writing correct DOTS code — applied automatically when editing systems, components, or jobs |

### Hooks

| Hook | Trigger | Action |
|------|---------|--------|
| Post-edit recompile | After editing any `.cs` file | Prompts Claude to run `recompile_scripts` via mcp-unity |
| Pre-commit Burst lint | Before `git commit` | Scans staged `.cs` files for common Burst errors |

### Templates

| File | Description |
|------|-------------|
| `templates/CLAUDE-DOTS-ADDENDUM.md` | Error patterns and anti-patterns checklist to append to your project's `CLAUDE.md` |

## Requirements

- [Claude Code](https://claude.ai/code) CLI
- Unity DOTS project (Entities 1.x+, Burst 1.8+, Collections 2.x+)
- Optional: [mcp-unity](https://github.com/nicloay/mcp-unity) MCP server for auto-recompile

## Installation

### Bash (macOS / Linux / Windows Git Bash)

```bash
git clone https://github.com/YOUR_USERNAME/claude-code-unity-dots.git
cd claude-code-unity-dots
bash install.sh
```

### PowerShell (Windows)

```powershell
git clone https://github.com/YOUR_USERNAME/claude-code-unity-dots.git
cd claude-code-unity-dots
.\install.ps1
```

### Manual

Copy this entire directory to `~/.claude/plugins/local/unity-dots-toolkit/`.

## Customization

### Editing Burst Rules

Modify `skills/burst-check/references/burst-rules.md` to:
- Add or remove rules
- Adjust severity levels
- Configure false-positive exclusions

### Configuring ECS Constraints

Edit `skills/ecs-guard/references/ecs-constraints.md` to:
- Change hot-path group names for your project
- Modify expected system execution order
- Add project-specific constraints

### Disabling the DynamicBuffer Ban

If your project uses `DynamicBuffer` legitimately, note this in your project's `CLAUDE.md`:
```
DynamicBuffer is allowed in this project. Ignore BURST-006.
```

### Suppressing False Positives

Add `// burst-check:ignore` on any line to suppress all rules for that line.

## Context7 (Optional)

For live Unity DOTS documentation lookup, add Context7 MCP to `~/.claude/mcp.json`:

```json
{
  "mcpServers": {
    "context7": {
      "command": "npx",
      "args": ["-y", "@upstash/context7-mcp@latest"]
    }
  }
}
```

Requires Node.js/npx.

## Uninstallation

```bash
bash uninstall.sh
```

Or manually delete `~/.claude/plugins/local/unity-dots-toolkit/`.

## Compatibility

- Claude Code: any version supporting plugins
- Unity: 6+ with Entities 1.x, Burst 1.8+
- Platforms: Windows, macOS, Linux

## License

MIT
