#!/usr/bin/env python3
"""Bundle the Rojo project into one Luau file that runs against tools/mock/prelude.luau.

Usage: python3 tools/bundle.py tools/server_test.luau > /tmp/bundle.luau
Mirrors Rojo's rules: init.server.luau -> Script, init.client.luau -> LocalScript,
init.luau -> ModuleScript, other folders -> Folder, X.luau -> ModuleScript X.
"""
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAPPING = [
    ("src/shared", "ReplicatedStorage/Shared"),
    ("src/server", "ServerScriptService/Server"),
    ("src/client", "StarterPlayer/StarterPlayerScripts/Client"),
]


def wrap(vpath, cls, path):
    with open(path, encoding="utf-8") as f:
        src = f.read()
    # strip a leading --!strict / --!nocheck line: the mock is untyped
    lines = [l for l in src.split("\n") if not l.startswith("--!")]
    body = "\n".join(lines)
    return f'MOCK.node("{vpath}", "{cls}", function(script, require)\n{body}\nend)\n'


def walk(fs_dir, vpath, out):
    names = sorted(os.listdir(fs_dir))
    if "init.server.luau" in names:
        out.append(wrap(vpath, "Script", os.path.join(fs_dir, "init.server.luau")))
    elif "init.client.luau" in names:
        out.append(wrap(vpath, "LocalScript", os.path.join(fs_dir, "init.client.luau")))
    elif "init.luau" in names:
        out.append(wrap(vpath, "ModuleScript", os.path.join(fs_dir, "init.luau")))
    else:
        out.append(f'MOCK.node("{vpath}", "Folder", nil)\n')
    for name in names:
        full = os.path.join(fs_dir, name)
        if os.path.isdir(full):
            walk(full, f"{vpath}/{name}", out)
        elif name.startswith("init."):
            continue
        elif name.endswith(".server.luau"):
            out.append(wrap(f"{vpath}/{name[:-12]}", "Script", full))
        elif name.endswith(".client.luau"):
            out.append(wrap(f"{vpath}/{name[:-12]}", "LocalScript", full))
        elif name.endswith(".luau"):
            out.append(wrap(f"{vpath}/{name[:-5]}", "ModuleScript", full))


def main():
    test = sys.argv[1]
    parts = []
    with open(os.path.join(ROOT, "tools/mock/prelude.luau"), encoding="utf-8") as f:
        parts.append(f.read())
    parts.append("local typeof = typeof_\nlocal warn = warn_\nlocal wait = wait_\n")
    for fs, v in MAPPING:
        walk(os.path.join(ROOT, fs), v, parts)
    with open(test, encoding="utf-8") as f:
        parts.append(f.read())
    sys.stdout.write("\n".join(parts))


if __name__ == "__main__":
    main()
