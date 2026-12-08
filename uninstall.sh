#!/usr/bin/env bash
# Undo the AI Agent Safety Kit (keeps your .gitignore and ignore files, they are harmless)
CCSN_VERSION="${CCSN_VERSION:-2.9.2}"
for a in claude-code codex gemini-cli opencode cursor; do npx -y cc-safety-net@${CCSN_VERSION} uninstall --"$a" >/dev/null 2>&1; done
grep -qs agent-safety-kit .git/hooks/pre-commit && rm .git/hooks/pre-commit && echo "removed pre-commit key check"
echo "CC Safety Net removed. Deny rules in .claude/settings.json kept (delete them by hand if you want)."
