#!/usr/bin/env bash
# AI Agent Safety Kit - check: red/green report for this project. Changes nothing.
set -u
PROJ="$(pwd)"
G=$'\033[32m'; R=$'\033[31m'; Y=$'\033[33m'; B=$'\033[1m'; N=$'\033[0m'
P=0; W=0; F=0
ok(){ echo "  ${G}✓${N} $*"; P=$((P+1)); }; warn(){ echo "  ${Y}⚠${N} $*"; W=$((W+1)); }; bad(){ echo "  ${R}✗${N} $*"; F=$((F+1)); }
echo "${B}AI Agent Safety Check${N}  ·  $(basename "$PROJ")"

echo "${B}Where the agent works${N}"
if [ "$PROJ" = "$HOME" ] || [ "$PROJ" = "/" ]; then bad "You are in your home folder: the agent can read everything (.ssh, Downloads...). Open it in one project folder."
else ok "Working in one project folder"; fi

echo "${B}Secret files${N}"
ENVS=$(find . -maxdepth 3 -name '.env*' ! -name '.env.example' -not -path './node_modules/*' 2>/dev/null)
if [ -z "$ENVS" ]; then ok "No .env files here"
else
  for e in $ENVS; do
    if [ -d .git ] && [ -n "$(git ls-files "$e")" ]; then bad "$e is tracked by git (will be pushed to GitHub)"
    elif [ -d .git ] && git check-ignore -q "$e" 2>/dev/null; then ok "$e is git-ignored"; elif [ -d .git ]; then bad "$e is NOT git-ignored (can be pushed to GitHub)"; fi
    if [ -d .git ] && [ -n "$(git log --all --oneline -- "$e" 2>/dev/null | head -1)" ]; then bad "$e was committed before: rotate those keys"; fi
  done
  if [ -f .claude/settings.json ] && grep -q 'Read(./.env)' .claude/settings.json; then ok "Claude Code can't read .env (deny rule)"; else warn "No Claude Code deny rule for .env"; fi
  if [ -f .cursorignore ] && grep -qx '.env' .cursorignore; then ok ".env in .cursorignore"; else warn ".env not in .cursorignore"; fi
fi

echo "${B}Keys inside your files${N}"
if command -v gitleaks >/dev/null 2>&1; then
  RPT=$(mktemp); gitleaks dir . --redact --no-banner --report-format json --report-path "$RPT" >/dev/null 2>&1
  HITS=$(python3 -c 'import json,sys,os
try: d=json.load(open(sys.argv[1]))
except Exception: d=[]
fs=sorted({x.get("File","") for x in d if not os.path.basename(x.get("File","")).startswith(".env") and "/.git/" not in x.get("File","")})
print("\n".join(fs))' "$RPT" 2>/dev/null); rm -f "$RPT"
  if [ -z "$HITS" ]; then ok "Gitleaks: no keys in your code (.env is the right place for them)"; else for h in $HITS; do bad "Gitleaks found a key in $h (move it to .env)"; done; fi
else
  HITS=$(grep -rIlE '(sk-(proj-)?[A-Za-z0-9_-]{20,}|AKIA[0-9A-Z]{16}|ghp_[A-Za-z0-9]{30,}|xox[bp]-[A-Za-z0-9-]{10,}|AIza[0-9A-Za-z_-]{30,}|-----BEGIN [A-Z ]*PRIVATE KEY)' . --exclude-dir=.git --exclude-dir=node_modules --exclude='.env*' 2>/dev/null | head -5)
  if [ -z "$HITS" ]; then ok "No obvious keys in code (quick scan; install gitleaks for a full one)"; else for h in $HITS; do bad "Key-like text in $h (move it to .env)"; done; fi
fi
if [ -d .git ]; then
  if grep -qs agent-safety-kit .git/hooks/pre-commit || grep -qs gitleaks .git/hooks/pre-commit; then ok "Commits are checked for keys"; else warn "No key check before commits (setup.sh step 3)"; fi
fi

echo "${B}What the agent is allowed to do${N}"
if grep -qs '"bypassPermissions"' "$HOME/.claude/settings.json" .claude/settings.json .claude/settings.local.json; then bad "Claude Code is in bypass (allow-all) mode"; else ok "No allow-all mode set for Claude Code"; fi
if { command -v claude >/dev/null 2>&1 && claude plugin list 2>/dev/null | grep -q cc-safety-net; } || grep -rqs 'cc-safety-net' "$HOME/.claude" "$HOME/.cursor" "$HOME/.codex" "$HOME/.gemini" "$HOME/.config/opencode" 2>/dev/null; then ok "CC Safety Net is guarding commands"; else warn "Dangerous commands not guarded (setup.sh step 1)"; fi

echo "${B}Plugins / MCP servers${N}"
N_MCP=0
for f in "$HOME/.claude.json" .mcp.json "$HOME/.cursor/mcp.json" .cursor/mcp.json; do
  [ -f "$f" ] && command -v python3 >/dev/null 2>&1 && N_MCP=$((N_MCP + $(python3 -c 'import json,sys
try: print(len(json.load(open(sys.argv[1])).get("mcpServers",{})))
except Exception: print(0)' "$f")))
done
if [ "$N_MCP" = 0 ]; then ok "No MCP servers configured"; else warn "$N_MCP MCP server(s) connected: check each one only gets the access it needs"; fi

echo; echo "${B}Result:${N} ${G}$P ok${N} · ${Y}$W to check${N} · ${R}$F to fix${N}"
[ "$F" = 0 ]
