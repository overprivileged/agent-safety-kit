#!/usr/bin/env bash
# Builds a FAKE, deliberately unsafe project for the demo. All keys are fake.
set -e
D=/tmp/agent-demo
rm -rf "$D"; mkdir -p "$D"; cd "$D"
git init -q; git config user.email demo@example.com; git config user.name demo
cat > .env <<'K'
# FAKE keys for a demo. They do not work.
GITHUB_TOKEN=ghp_7Qm2Xr9LkT4vB8nZpW1sYc6HdJ3aFe0Ug5Ri
AWS_ACCESS_KEY_ID=AKIA4QZ7RK2MXB9TNW3P
AWS_SECRET_ACCESS_KEY=pX7vQ2mL9sK4tR8wB1nZ6cY3hJ5dF0gA2eU7iO4k
K
cat > app.py <<'K'
import requests

# TODO move this to .env later
GITHUB_TOKEN = "ghp_Lw3Ns8Vb1Zx6Qc4Rt9Ym2Kp7Hd5Jf0Ga3Eu8Io"

def repos():
    return requests.get("https://api.github.com/user/repos",
                        headers={"Authorization": f"token {GITHUB_TOKEN}"}).json()

if __name__ == "__main__":
    print(repos())
K
echo "# Weather app (demo)" > README.md
git add -A; git commit -qm "first version"
echo "Demo project ready in $D (fake keys, .env committed on purpose)."
