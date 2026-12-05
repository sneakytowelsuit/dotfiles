# Writes declared Steam launch options into localconfig.vdf.
# Usage: steam-apply-launch-options-py OPTIONS_JSON PGREP
# OPTIONS_JSON: {"perGame": {"<appid>": "<options>", ...}, "default": "<options>"}
# See gaming.nix for what it does and why.
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

import vdf

options = json.loads(Path(sys.argv[1]).read_text())
desired = options["perGame"]
default = options["default"]
pgrep = sys.argv[2]

home = Path.home()
steam = home / ".local/share/Steam"
state_dir = Path(os.environ.get("XDG_STATE_HOME", home / ".local/state")) / "dotfiles"
state_file = state_dir / "steam-launch-options.json"
state = json.loads(state_file.read_text()) if state_file.exists() else {}
if isinstance(state, list):  # the first version stored only the per-game app IDs
    state = {"perGame": state}
previous = state.get("perGame", [])
previous_default = state.get("default", "")
removed = [app for app in previous if app not in desired]

if not desired and not removed and not default and not previous_default:
    sys.exit(0)

configs = sorted(steam.glob("userdata/*/config/localconfig.vdf"))
if not configs:
    print("steam launch options: no Steam login yet; log in to Steam once, quit it, then run steam-apply-launch-options")
    sys.exit(0)

if subprocess.run([pgrep, "-x", "steam"], capture_output=True).returncode == 0:
    print("steam launch options: Steam is running and would overwrite them; quit Steam, then run steam-apply-launch-options")
    sys.exit(0)


def installed_games():
    """App IDs installed in any Steam library, from libraryfolders.vdf."""
    path = steam / "steamapps/libraryfolders.vdf"
    if not path.exists():
        return []
    with path.open(encoding="utf-8") as f:
        folders = vdf.load(f).get("libraryfolders", {})
    return [app for folder in folders.values() if isinstance(folder, dict) for app in folder.get("apps", {})]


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


games = installed_games()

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

    # The default goes to every installed game without its own entry above,
    # unless you set something else for it in Steam: it only fills in empty
    # options, or replaces the default from the last run.
    defaulted = 0
    for app in games:
        if app in desired:
            continue
        current = child(apps, app).get("LaunchOptions", "")
        if current in ("", previous_default) and current != default:
            set_value(child(apps, app), "LaunchOptions", default)
            defaulted += 1

    shutil.copy2(path, path.with_name(path.name + ".dotfiles-backup"))
    tmp = path.with_name(path.name + ".tmp")
    with tmp.open("w", encoding="utf-8") as f:
        vdf.dump(data, f, pretty=True)
    tmp.replace(path)
    print(f"steam launch options: set {len(desired)}, cleared {len(removed)}, default applied to {defaulted} in {path}")

state_dir.mkdir(parents=True, exist_ok=True)
state_file.write_text(json.dumps({"perGame": sorted(desired), "default": default}))
