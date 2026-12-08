# AI Agent Safety Kit

One setup that makes AI coding agents (Claude Code, Cursor, Codex, Gemini CLI, OpenCode) safer in your project.
It does not replace any tool. It installs and configures free open-source tools that already do the job well, tested together.

## What it fixes
| Problem | Fix |
|---|---|
| Agent runs `rm -rf`, `git push --force`, `curl … \| bash` | CC Safety Net blocks them before they run |
| Agent reads `.env`, `~/.ssh`, `~/.aws` | CC Safety Net + deny rules (`.claude/settings.json`, `.cursorignore`, `.geminiignore`) |
| `.env` pushed to GitHub | `.gitignore` rules, stops tracking committed `.env` files |
| API keys committed in code | Gitleaks pre-commit check |
| Claude Code in allow-all mode | switches back to "ask first" (backup kept) |
| Too many MCP servers / plugins | the check lists them so you can review |

## Use
```bash
git clone <this repo> ~/agent-safety-kit
cd your-project
~/agent-safety-kit/check.sh      # see the red/green report, changes nothing
~/agent-safety-kit/setup.sh      # fix it; every step asks first
~/agent-safety-kit/uninstall.sh  # undo
```
Needs: Node.js 22+ (for CC Safety Net), git, python3. Optional: Gitleaks (`brew install gitleaks`).

Read the scripts before you run them. That is the point of this kit: never run code you have not looked at.

## Honest limits
- These are guard rails, not a sandbox. A determined attacker or a very creative agent can still find ways around rules. For stronger isolation use Anthropic's sandbox-runtime (`srt`) or a container.
- Keys that were ever committed stay in git history. Change (rotate) them.
- Deny rules that live in your project can be edited by an agent. Review changes to `.claude/`, ignore files and hooks in every diff.

## Credits (all free, open source)
- [CC Safety Net](https://github.com/kenryu42/cc-safety-net) by kenryu42
- [Gitleaks](https://github.com/gitleaks/gitleaks)
- Alternatives worth knowing: [dcg](https://github.com/Dicklesworthstone/destructive_command_guard), [sandbox-runtime](https://github.com/anthropic-experimental/sandbox-runtime), [Cisco MCP Scanner](https://github.com/cisco-ai-defense/mcp-scanner)

Made by Overprivileged (YouTube).
