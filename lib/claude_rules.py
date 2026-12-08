import json, os, sys
proj = sys.argv[1]; d = os.path.join(proj, ".claude"); os.makedirs(d, exist_ok=True)
p = os.path.join(d, "settings.json")
cfg = {}
if os.path.exists(p):
    try: cfg = json.load(open(p))
    except Exception: print("settings.json is not valid JSON, not touching it"); sys.exit(1)
deny = cfg.setdefault("permissions", {}).setdefault("deny", [])
for r in ["Read(./.env)", "Read(./.env.*)", "Read(./**/*.pem)", "Read(./**/*.key)", "Read(./secrets/**)", "Read(~/.ssh/**)", "Read(~/.aws/**)"]:
    if r not in deny: deny.append(r)
json.dump(cfg, open(p, "w"), indent=2)
