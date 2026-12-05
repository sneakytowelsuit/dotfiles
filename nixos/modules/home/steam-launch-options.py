# Writes declared Steam launch options into localconfig.vdf.
# Usage: steam-apply-launch-options-py OPTIONS_JSON PGREP
# See gaming.nix for what it does and why.
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

import vdf

desired = json.loads(Path(sys.argv[1]).read_text())
pgrep = sys.argv[2]

home = Path.home()
state_dir = Path(os.environ.get("XDG_STATE_HOME", home / ".local/state")) / "dotfiles"
state_file = state_dir / "steam-launch-options.json"
previous = json.loads(state_file.read_text()) if state_file.exists() else []
removed = [app for app in previous if app not in desired]

if not desired and not removed:
    sys.exit(0)

configs = sorted((home / ".local/share/Steam").glob("userdata/*/config/localconfig.vdf"))
if not configs:
    print("steam launch options: no Steam login yet; log in to Steam once, quit it, then run steam-apply-launch-options")
    sys.exit(0)

if subprocess.run([pgrep, "-x", "steam"], capture_output=True).returncode == 0:
    print("steam launch options: Steam is running and would overwrite them; quit Steam, then run steam-apply-launch-options")
    sys.exit(0)


def child(node, key):
    """The sub-section `key` of `node`, matched case-insensitively (Steam
    writes both "apps" and "Apps"), created when missing."""
    for k in node:
        if k.lower() == key.lower():
            return node[k]
    node[key] = vdf.VDFDict()
    return node[key]


def set_value(node, key, value):
    """Set `key` once. VDFDict keeps duplicate keys (Steam's files have
    some), so assigning to an existing key would add a second copy."""
    if key in node:
        node.remove_all_for(key)
    node[key] = value


for path in configs:
    with path.open(encoding="utf-8") as f:
        data = vdf.load(f, mapper=vdf.VDFDict)

    apps = data
    for key in ("UserLocalConfigStore", "Software", "Valve", "Steam", "apps"):
        apps = child(apps, key)

    for app, opts in desired.items():
        set_value(child(apps, app), "LaunchOptions", opts)
    for app in removed:
        set_value(child(apps, app), "LaunchOptions", "")

    shutil.copy2(path, path.with_name(path.name + ".dotfiles-backup"))
    tmp = path.with_name(path.name + ".tmp")
    with tmp.open("w", encoding="utf-8") as f:
        vdf.dump(data, f, pretty=True)
    tmp.replace(path)
    print(f"steam launch options: set {len(desired)}, cleared {len(removed)} in {path}")

state_dir.mkdir(parents=True, exist_ok=True)
state_file.write_text(json.dumps(sorted(desired)))
