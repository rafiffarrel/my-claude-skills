# my-claude-skills

My Claude Code setup in one place: 5 tools, pinned to versions that were read through before adding them.

## Install on any laptop

Mac / Linux:

```bash
git clone https://github.com/rafiffarrel/my-claude-skills && cd my-claude-skills && ./install.sh
```

Company laptop: add `--work` so Last 30 Days can never read browser cookies.

```bash
./install.sh --work
```

Windows (PowerShell):

```powershell
git clone https://github.com/rafiffarrel/my-claude-skills; cd my-claude-skills; powershell -ExecutionPolicy Bypass -File .\install.ps1 -Work
```

Then restart Claude Code.

### What the script does
1. Copies everything in `skills/` into `~/.claude/skills/`. If you already had a skill with the same name, it moves it to `~/.claude/skills/.backup-<date>/` first.
2. Adds Playwright MCP, pinned to `0.0.87` and running with `--isolated` (no saved browser logins).
3. Adds these to the `env` block of `~/.claude/settings.json`, after backing the file up:
   - `IMPECCABLE_NO_TELEMETRY=1` and `HYPERFRAMES_NO_TELEMETRY=1` (usage stats off)
   - with `--work`: also `FROM_BROWSER=off`, `BROWSER_CONSENT=false` and `REDDIT_BROWSER_CONSENT=false`

To update later: `git pull` and run the script again.

## The tools

| Tool | Skills in this repo | Source (reviewed commit) | Needs |
|---|---|---|---|
| Impeccable: design coach | `impeccable` | [pbakaus/impeccable](https://github.com/pbakaus/impeccable) `41a6f56` | nothing (it downloads its engine from GitHub on first run, checksum-verified) |
| Claudex Loop, now "Council": cross-model plan/review/build | `council`, `claudex-loop`, `claudex-route`, `codex-build`, `codex-review`, `jury` | [chaseai-yt/claudex-loop](https://github.com/chaseai-yt/claudex-loop) `cd1e259` | Codex CLI, or Gemini via Antigravity |
| Playwright MCP: browser control | (MCP server, added by the script) | [microsoft/playwright-mcp](https://github.com/microsoft/playwright-mcp) `0.0.87` | Node.js |
| HyperFrames: HTML to video | `hyperframes`, `hyperframes-cli`, `hyperframes-registry`, `media-use`, `figma`, `slideshow`, `style-sampling`, `reverse-any-video`, `remotion-to-hyperframes`, `agent-wrapped` | [heygen-com/hyperframes](https://github.com/heygen-com/hyperframes) `3b13ee8` | Node.js 22+, FFmpeg |
| Last 30 Days: recent-discussion research | `last30days` | [mvanhorn/last30days-skill](https://github.com/mvanhorn/last30days-skill) `930df75` | Python 3; API keys optional |

## Review notes (Dec 2026)

- **Impeccable**: fine for work. Uploads only if you sign in to an Impeccable account *and* switch an upload on. It asks for design ideas from impeccable.style. Hooks get added only if you run `/impeccable hooks on`.
- **Claudex Loop / Council**: careful at work. It **sends your code and plans to OpenAI (Codex) or Google (Gemini)**. The guest model runs read-only or locked to its own folder.
- **Playwright MCP**: fine for work. Official Microsoft package. Lets Claude browse and fill in forms.
- **HyperFrames**: fine with stats off. The skill's launcher pulls the newest `hyperframes` CLI from npm (version 0.10.33 or later), which wasn't part of this review. Avatar and voice features need a HeyGen account.
- **Last 30 Days**: careful at work. Setup asks to read your browser's x.com and reddit.com login cookies (it asks first, and `--work` blocks it). It installs helper CLIs like yt-dlp and can add a brief-capture hook to your Claude settings.

## Updating a tool

The copies here are frozen on purpose. To move a tool to a newer version, pull its new version, review what changed, replace its folder(s) in `skills/`, and update the commit in the table above.

Licenses for the copied tools are in `licenses/` (Apache-2.0 and MIT).
