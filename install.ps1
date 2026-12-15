# Installs the skills in this repo into Claude Code, adds Playwright MCP,
# and turns off the tools' usage stats. Windows version of install.sh.
#
#   powershell -ExecutionPolicy Bypass -File .\install.ps1          personal laptop
#   powershell -ExecutionPolicy Bypass -File .\install.ps1 -Work    company laptop: also blocks browser cookie reading
#   powershell -ExecutionPolicy Bypass -File .\install.ps1 -NoMcp   skip adding Playwright MCP
param([switch]$Work, [switch]$NoMcp)
$ErrorActionPreference = "Stop"

$RepoDir = $PSScriptRoot
$ClaudeDir = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $HOME ".claude" }
$SkillsDir = Join-Path $ClaudeDir "skills"
$Settings = Join-Path $ClaudeDir "settings.json"
$PlaywrightMcpVersion = "0.0.87"
$Stamp = Get-Date -Format "yyyyMMdd-HHmmss"

Write-Host "==> Installing skills into $SkillsDir"
New-Item -ItemType Directory -Force -Path $SkillsDir | Out-Null
Get-ChildItem -Directory (Join-Path $RepoDir "skills") | ForEach-Object {
    $dest = Join-Path $SkillsDir $_.Name
    if ((Test-Path $dest) -and -not (Test-Path (Join-Path $dest ".from-my-claude-skills"))) {
        $backup = Join-Path $SkillsDir ".backup-$Stamp"
        New-Item -ItemType Directory -Force -Path $backup | Out-Null
        Move-Item $dest (Join-Path $backup $_.Name)
        Write-Host "    backed up your existing '$($_.Name)' to $backup"
    }
    if (Test-Path $dest) { Remove-Item -Recurse -Force $dest }
    Copy-Item -Recurse $_.FullName $dest
    New-Item -ItemType File -Path (Join-Path $dest ".from-my-claude-skills") | Out-Null
    Write-Host "    + $($_.Name)"
}

Write-Host "==> Updating $Settings"
$data = [ordered]@{}
if ((Test-Path $Settings) -and (Get-Item $Settings).Length -gt 0) {
    Copy-Item $Settings "$Settings.bak-$Stamp"
    Write-Host "    backup: $Settings.bak-$Stamp"
    $data = Get-Content $Settings -Raw | ConvertFrom-Json
}
if (-not $data.env) { $data | Add-Member -NotePropertyName env -NotePropertyValue ([pscustomobject]@{}) -Force }
$vars = @{ IMPECCABLE_NO_TELEMETRY = "1"; HYPERFRAMES_NO_TELEMETRY = "1" }
if ($Work) { $vars.FROM_BROWSER = "off"; $vars.BROWSER_CONSENT = "false"; $vars.REDDIT_BROWSER_CONSENT = "false" }
foreach ($k in $vars.Keys) { $data.env | Add-Member -NotePropertyName $k -NotePropertyValue $vars[$k] -Force }
$data | ConvertTo-Json -Depth 32 | Set-Content -Encoding UTF8 $Settings

if (-not $NoMcp) {
    Write-Host "==> Adding Playwright MCP (version $PlaywrightMcpVersion, isolated browser profile)"
    if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
        Write-Host "    !! 'claude' command not found. Run this yourself once Claude Code is installed:"
        Write-Host "       claude mcp add playwright --scope user -- npx -y @playwright/mcp@$PlaywrightMcpVersion --isolated"
    } else {
        & claude mcp get playwright *> $null
        if ($LASTEXITCODE -eq 0) {
            Write-Host "    already set up, leaving it as is"
        } else {
            & claude mcp add playwright --scope user -- npx -y "@playwright/mcp@$PlaywrightMcpVersion" --isolated
        }
    }
}

Write-Host ""
Write-Host "Done! Restart Claude Code to load everything."
Write-Host "Still needed by hand: Codex CLI (Claudex Loop), Node 22 + FFmpeg (HyperFrames), Python 3 (Last 30 Days)."
