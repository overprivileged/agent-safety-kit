#!/usr/bin/env bash
# AI Agent Safety Kit - one setup for safer AI coding agents.
# Wraps free open-source tools (credited in README). Run inside your project folder.
# Every step asks first. Undo with ./uninstall.sh
set -u
CCSN_VERSION="${CCSN_VERSION:-2.9.2}"   # version checked by us on 8 Dec 2026
KIT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJ="$(pwd)"
G=$'\033[32m'; R=$'\033[31m'; Y=$'\033[33m'; B=$'\033[1m'; N=$'\033[0m'
YES="${KIT_YES:-0}"
ask(){ [ "$YES" = 1 ] && return 0; printf "%s [Y/n] " "$1"; read -r a; [ -z "$a" ] || [ "$a" = y ] || [ "$a" = Y ]; }
ok(){ echo "${G}✓${N} $*"; }; warn(){ echo "${Y}⚠${N} $*"; }; bad(){ echo "${R}✗${N} $*"; }
echo "${B}AI Agent Safety Kit${N}  ·  project: $(basename "$PROJ")"; echo

# 1) Which agents are installed?
AGENTS=""
command -v claude  >/dev/null 2>&1 && AGENTS="$AGENTS claude-code"
command -v codex   >/dev/null 2>&1 && AGENTS="$AGENTS codex"
command -v gemini  >/dev/null 2>&1 && AGENTS="$AGENTS gemini-cli"
command -v opencode >/dev/null 2>&1 && AGENTS="$AGENTS opencode"
{ command -v cursor >/dev/null 2>&1 || [ -d "$HOME/.cursor" ]; } && AGENTS="$AGENTS cursor"
if [ -n "$AGENTS" ]; then ok "Agents found:$AGENTS"; else warn "No agent found. Install Claude Code, Cursor, Codex... first, then run again."; fi

# 2) CC Safety Net: blocks rm -rf, force push, curl|bash, reading .env/.ssh/~/.aws
echo; echo "${B}Step 1 · Block dangerous commands and secret reads${N} (CC Safety Net)"
if ! command -v npx >/dev/null 2>&1; then bad "Node.js 22+ needed (https://nodejs.org). Skipping."
elif ask "Install CC Safety Net for:$AGENTS ?"; then
  for a in $AGENTS; do npx -y cc-safety-net@${CCSN_VERSION} install --"$a" >/dev/null 2>&1 && ok "Protected: $a" || warn "Could not install for $a (run: npx cc-safety-net install --$a)"; done
fi

# 3) Keep secrets out of the agent's view (project rules)
echo; echo "${B}Step 2 · Hide secret files from agents${N}"
if ask "Add deny rules for .env / keys in this project?"; then
  for f in .cursorignore .geminiignore; do
    touch "$PROJ/$f"; for p in ".env" ".env.*" "*.pem" "*.key" "id_rsa*" "secrets/"; do grep -qxF "$p" "$PROJ/$f" || echo "$p" >> "$PROJ/$f"; done
  done; ok ".cursorignore + .geminiignore"
  if command -v python3 >/dev/null 2>&1; then
    python3 "$KIT_DIR/lib/claude_rules.py" "$PROJ" && ok ".claude/settings.json deny rules"
  else warn "python3 not found: add deny rules by hand (see README)"; fi
  touch "$PROJ/.gitignore"; for p in ".env" ".env.*" "!.env.example" "*.pem"; do grep -qxF "$p" "$PROJ/.gitignore" || echo "$p" >> "$PROJ/.gitignore"; done; ok ".gitignore covers .env"
fi

# 4) Gitleaks: stop keys before they reach GitHub
echo; echo "${B}Step 3 · Stop keys before they are committed${N} (Gitleaks)"
if [ ! -d "$PROJ/.git" ]; then warn "Not a git repo, skipping."
elif ! command -v gitleaks >/dev/null 2>&1; then warn "Gitleaks not installed. Mac: brew install gitleaks · Linux: see github.com/gitleaks/gitleaks. Then run setup again."
elif ask "Add a pre-commit check that blocks commits with keys?"; then
  H="$PROJ/.git/hooks/pre-commit"
  if [ -f "$H" ] && ! grep -q agent-safety-kit "$H"; then warn "A pre-commit hook already exists, not touching it. Add: gitleaks git --pre-commit --staged"
  else cp "$KIT_DIR/lib/pre-commit" "$H" && chmod +x "$H" && ok "Pre-commit key check on"; fi
fi

# 5) Stop tracking .env files that were already committed
if [ -d "$PROJ/.git" ]; then
  TR=$(git -C "$PROJ" ls-files | grep -E '(^|/)\.env($|\.)' | grep -v '\.env\.example$')
  if [ -n "$TR" ]; then
    echo; echo "${B}Step 4 · .env files are tracked by git${N}"
    if ask "Stop tracking them? (the files stay on your disk)"; then
      for t in $TR; do git -C "$PROJ" rm -q --cached "$t" && ok "No longer tracked: $t"; done
      warn "They are still in old commits: change (rotate) those keys, then commit."
    fi
  fi
fi

# 6) Allow-all mode off
if grep -qs '"bypassPermissions"' "$HOME/.claude/settings.json"; then
  echo; echo "${B}Step 5 · Claude Code runs in allow-all mode${N}"
  if ask "Switch it back to 'ask before acting'? (backup saved)"; then
    cp "$HOME/.claude/settings.json" "$HOME/.claude/settings.json.kit-backup"
    python3 - "$HOME/.claude/settings.json" <<'PY' && ok "Allow-all off (backup: ~/.claude/settings.json.kit-backup)"
import json,sys; p=sys.argv[1]; c=json.load(open(p)); c.get("permissions",{}).pop("defaultMode",None); json.dump(c,open(p,"w"),indent=2)
PY
  fi
fi

# 7) Report
echo; "$KIT_DIR/check.sh"
