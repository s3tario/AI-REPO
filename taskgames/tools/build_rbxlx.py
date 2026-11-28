#!/usr/bin/env python3
"""Build Taskgames.rbxlx (a Roblox place file you can open in Studio) from src/.

No Rojo needed: this mirrors default.project.json's layout and Rojo's naming rules
  init.server.luau -> Script, init.client.luau -> LocalScript, init.luau -> ModuleScript,
  other folders -> Folder, X.luau -> ModuleScript named X.

Usage: python3 tools/build_rbxlx.py            (writes Taskgames.rbxlx next to README.md)
"""
import itertools
import os
from xml.sax.saxutils import escape

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
_ids = itertools.count(1)


def ref():
    return f"RBX{next(_ids):08X}"


def source_item(cls, name, path, children=""):
    with open(path, encoding="utf-8") as f:
        src = f.read()
    assert "]]>" not in src, f"{path} contains ']]>' which can't go in CDATA"
    return (
        f'<Item class="{cls}" referent="{ref()}"><Properties>'
        f'<string name="Name">{escape(name)}</string>'
        f"<ProtectedString name=\"Source\"><![CDATA[{src}]]></ProtectedString>"
        f"</Properties>{children}</Item>"
    )


def folder_item(cls, name, children):
    return f'<Item class="{cls}" referent="{ref()}"><Properties><string name="Name">{escape(name)}</string></Properties>{children}</Item>'


def walk(fs_dir, name):
    names = sorted(os.listdir(fs_dir))
    kids = []
    for n in names:
        full = os.path.join(fs_dir, n)
        if os.path.isdir(full):
            kids.append(walk(full, n))
        elif n.startswith("init."):
            continue
        elif n.endswith(".server.luau"):
            kids.append(source_item("Script", n[:-12], full))
        elif n.endswith(".client.luau"):
            kids.append(source_item("LocalScript", n[:-12], full))
        elif n.endswith(".luau"):
            kids.append(source_item("ModuleScript", n[:-5], full))
    children = "".join(kids)
    for init, cls in (("init.server.luau", "Script"), ("init.client.luau", "LocalScript"), ("init.luau", "ModuleScript")):
        if init in names:
            return source_item(cls, name, os.path.join(fs_dir, init), children)
    return folder_item("Folder", name, children)


def main():
    shared = walk(os.path.join(ROOT, "src/shared"), "Shared")
    server = walk(os.path.join(ROOT, "src/server"), "Server")
    client = walk(os.path.join(ROOT, "src/client"), "Client")
    body = (
        folder_item("ReplicatedStorage", "ReplicatedStorage", shared)
        + folder_item("ServerScriptService", "ServerScriptService", server)
        + folder_item("StarterPlayer", "StarterPlayer", folder_item("StarterPlayerScripts", "StarterPlayerScripts", client))
    )
    xml = (
        '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" '
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
        'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">'
        + body
        + "</roblox>\n"
    )
    out = os.path.join(ROOT, "Taskgames.rbxlx")
    with open(out, "w", encoding="utf-8") as f:
        f.write(xml)
    print(f"Wrote {out} ({len(xml) // 1024} KB)")


if __name__ == "__main__":
    main()
