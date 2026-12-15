#!/bin/sh
# Installs the skills in this repo into Claude Code, adds Playwright MCP,
# and turns off the tools' usage stats.
#
#   ./install.sh            personal laptop
#   ./install.sh --work     company laptop: also blocks Last 30 Days from reading browser cookies
#   ./install.sh --no-mcp   skip adding Playwright MCP
#
# Safe to run again: it replaces only the skills this repo ships.
set -eu

WORK=0
MCP=1
for arg in "$@"; do
  case "$arg" in
    --work) WORK=1 ;;
    --no-mcp) MCP=0 ;;
    -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
    *) echo "Unknown option: $arg (try --help)" >&2; exit 2 ;;
  esac
done

REPO_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
CLAUDE_DIR=${CLAUDE_CONFIG_DIR:-$HOME/.claude}
SKILLS_DIR="$CLAUDE_DIR/skills"
SETTINGS="$CLAUDE_DIR/settings.json"
PLAYWRIGHT_MCP_VERSION=0.0.87
STAMP=$(date +%Y%m%d-%H%M%S)

echo "==> Installing skills into $SKILLS_DIR"
mkdir -p "$SKILLS_DIR"
for src in "$REPO_DIR"/skills/*/; do
  name=$(basename "$src")
  dest="$SKILLS_DIR/$name"
  if [ -e "$dest" ] && [ ! -f "$dest/.from-my-claude-skills" ]; then
    # Someone else's skill with the same name: keep a backup, don't just overwrite it.
    mkdir -p "$SKILLS_DIR/.backup-$STAMP"
    mv "$dest" "$SKILLS_DIR/.backup-$STAMP/$name"
    echo "    backed up your existing '$name' to $SKILLS_DIR/.backup-$STAMP/$name"
  fi
  rm -rf "$dest"
  cp -R "$src" "$dest"
  : > "$dest/.from-my-claude-skills"
  echo "    + $name"
done
# Launchers that the skills call directly need the executable bit.
chmod +x "$SKILLS_DIR/impeccable/scripts/impeccable" 2>/dev/null || :

echo "==> Updating $SETTINGS (usage stats off$( [ $WORK = 1 ] && echo ', browser cookies off'))"
[ -f "$SETTINGS" ] && cp "$SETTINGS" "$SETTINGS.bak-$STAMP" && echo "    backup: $SETTINGS.bak-$STAMP"
merge_settings() {
  if command -v python3 >/dev/null 2>&1; then
    python3 -I - "$SETTINGS" "$WORK" <<'PY'
import json, os, sys
path, work = sys.argv[1], sys.argv[2] == "1"
data = {}
if os.path.exists(path) and os.path.getsize(path) > 0:
    with open(path) as f:
        data = json.load(f)
env = data.setdefault("env", {})
env["IMPECCABLE_NO_TELEMETRY"] = "1"
env["HYPERFRAMES_NO_TELEMETRY"] = "1"
if work:
    env["FROM_BROWSER"] = "off"
    env["BROWSER_CONSENT"] = "false"
    env["REDDIT_BROWSER_CONSENT"] = "false"
with open(path, "w") as f:
    json.dump(data, f, indent=2)
    f.write("\n")
PY
  elif command -v node >/dev/null 2>&1; then
    node - "$SETTINGS" "$WORK" <<'JS'
const fs = require("fs");
const [path, work] = process.argv.slice(2);
let data = {};
if (fs.existsSync(path) && fs.statSync(path).size > 0) data = JSON.parse(fs.readFileSync(path, "utf8"));
data.env = data.env || {};
data.env.IMPECCABLE_NO_TELEMETRY = "1";
data.env.HYPERFRAMES_NO_TELEMETRY = "1";
if (work === "1") Object.assign(data.env, { FROM_BROWSER: "off", BROWSER_CONSENT: "false", REDDIT_BROWSER_CONSENT: "false" });
fs.writeFileSync(path, JSON.stringify(data, null, 2) + "\n");
JS
  else
    echo "    !! Neither python3 nor node found; add these to the \"env\" block of $SETTINGS yourself:" >&2
    echo "       IMPECCABLE_NO_TELEMETRY=1, HYPERFRAMES_NO_TELEMETRY=1" >&2
    return 0
  fi
}
merge_settings

if [ $MCP = 1 ]; then
  echo "==> Adding Playwright MCP (version $PLAYWRIGHT_MCP_VERSION, isolated browser profile)"
  if ! command -v claude >/dev/null 2>&1; then
    echo "    !! 'claude' command not found. Run this yourself once Claude Code is installed:"
    echo "       claude mcp add playwright --scope user -- npx -y @playwright/mcp@$PLAYWRIGHT_MCP_VERSION --isolated"
  elif claude mcp get playwright >/dev/null 2>&1; then
    echo "    already set up, leaving it as is (remove it with 'claude mcp remove playwright' and rerun to replace)"
  else
    claude mcp add playwright --scope user -- npx -y "@playwright/mcp@$PLAYWRIGHT_MCP_VERSION" --isolated
  fi
fi

cat <<EOF

Done! Restart Claude Code to load everything.

Still needed by hand (only for the tools you use):
  - Claudex Loop / Council: install and sign in to the Codex CLI (or Gemini via Antigravity)
  - HyperFrames: Node.js 22+ and FFmpeg
  - Last 30 Days: Python 3; it runs its own setup the first time you use it
EOF
