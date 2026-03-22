# Unity DOTS Toolkit for Claude Code — PowerShell Installer
# For Windows users without Git Bash
param(
    [switch]$Force
)

$ErrorActionPreference = "Stop"
$PluginName = "unity-dots-toolkit"
$ClaudeDir = Join-Path $env:USERPROFILE ".claude"
$InstallDir = Join-Path $ClaudeDir "plugins\local\$PluginName"
$ScriptDir = $PSScriptRoot

Write-Host "=== Unity DOTS Toolkit for Claude Code ===" -ForegroundColor Cyan
Write-Host ""

# Ensure ~/.claude exists
if (-not (Test-Path $ClaudeDir)) {
    Write-Host "Creating $ClaudeDir..."
    New-Item -ItemType Directory -Path $ClaudeDir -Force | Out-Null
}

# Check for existing installation
if (Test-Path $InstallDir) {
    if (-not $Force) {
        Write-Host "Existing installation found at: $InstallDir" -ForegroundColor Yellow
        $confirm = Read-Host "Overwrite? [y/N]"
        if ($confirm -ne 'y' -and $confirm -ne 'Y') {
            Write-Host "Aborted."
            exit 0
        }
    }
    Remove-Item -Recurse -Force $InstallDir
}

# Create plugin directory
New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null

# Copy plugin contents
Write-Host "Installing plugin files..."
$folders = @(".claude-plugin", "skills", "hooks", "templates")
foreach ($folder in $folders) {
    $src = Join-Path $ScriptDir $folder
    if (Test-Path $src) {
        Copy-Item -Recurse -Force $src (Join-Path $InstallDir $folder)
    }
}

Write-Host ""
Write-Host "=== Installation Complete ===" -ForegroundColor Green
Write-Host ""
Write-Host "Installed to: $InstallDir"
Write-Host ""
Write-Host "Available commands:" -ForegroundColor Cyan
Write-Host "  /burst-check [path]  - Scan for Burst-incompatible patterns"
Write-Host "  /ecs-guard [path]    - Validate ECS architectural constraints"
Write-Host ""
Write-Host "Auto-applied skills:" -ForegroundColor Cyan
Write-Host "  dots-conventions     - DOTS best practices (Claude-only)"
Write-Host ""
Write-Host "Hooks installed:" -ForegroundColor Cyan
Write-Host "  PostToolUse  - Recompile prompt after .cs edits"
Write-Host "  PreToolUse   - Burst lint on git commit"
Write-Host ""
Write-Host "Restart Claude Code to activate." -ForegroundColor Yellow
