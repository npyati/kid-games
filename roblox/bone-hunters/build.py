"""Builds BoneHunters.rbxlx (a Roblox place file) from the scripts in src/.

    python build.py

Folder layout -> Roblox:
    src/<Service>/Name.lua          ModuleScript
    src/<Service>/Name.server.lua   Script
    src/<Service>/Name.client.lua   LocalScript
    src/StarterPlayer/StarterPlayerScripts/...  (nested service folders)

The island itself is built by the scripts when the game starts, so the
place file only holds scripts.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "src")
OUT = os.path.join(HERE, "BoneHunters.rbxlx")

# folder name -> Roblox class for folders that are special containers
CONTAINERS = {
    "ReplicatedStorage": "ReplicatedStorage",
    "ServerScriptService": "ServerScriptService",
    "StarterPlayer": "StarterPlayer",
    "StarterPlayerScripts": "StarterPlayerScripts",
    "StarterCharacterScripts": "StarterCharacterScripts",
    "ServerStorage": "ServerStorage",
}

ref_counter = [0]


def ref():
    ref_counter[0] += 1
    return "RBX%08X" % ref_counter[0]


def esc(text):
    return text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def script_item(path, indent):
    name = os.path.basename(path)
    if name.endswith(".server.lua"):
        cls, nm = "Script", name[: -len(".server.lua")]
    elif name.endswith(".client.lua"):
        cls, nm = "LocalScript", name[: -len(".client.lua")]
    else:
        cls, nm = "ModuleScript", name[: -len(".lua")]
    with open(path, "r", encoding="utf-8") as f:
        source = f.read()
    if "]]>" in source:
        sys.exit("Source contains ']]>' which can't go in CDATA: " + path)
    pad = "\t" * indent
    return (
        f'{pad}<Item class="{cls}" referent="{ref()}">\n'
        f"{pad}\t<Properties>\n"
        f'{pad}\t\t<string name="Name">{esc(nm)}</string>\n'
        f'{pad}\t\t<ProtectedString name="Source"><![CDATA[{source}]]></ProtectedString>\n'
        f"{pad}\t</Properties>\n"
        f"{pad}</Item>\n"
    )


def folder_item(path, indent):
    name = os.path.basename(path)
    cls = CONTAINERS.get(name, "Folder")
    pad = "\t" * indent
    out = (
        f'{pad}<Item class="{cls}" referent="{ref()}">\n'
        f"{pad}\t<Properties>\n"
        f'{pad}\t\t<string name="Name">{esc(name)}</string>\n'
        f"{pad}\t</Properties>\n"
    )
    for child in sorted(os.listdir(path)):
        full = os.path.join(path, child)
        if os.path.isdir(full):
            out += folder_item(full, indent + 1)
        elif child.endswith(".lua"):
            out += script_item(full, indent + 1)
    out += f"{pad}</Item>\n"
    return out


def main():
    # Lighting with the best lighting mode ("Future": real shadows from
    # torches and lamps). Scripts can't change this, so it's set in the file.
    body = (
        f'\t<Item class="Lighting" referent="{ref()}">\n'
        "\t\t<Properties>\n"
        '\t\t\t<string name="Name">Lighting</string>\n'
        '\t\t\t<token name="Technology">4</token>\n'
        "\t\t</Properties>\n"
        "\t</Item>\n"
    )
    for service in sorted(os.listdir(SRC)):
        full = os.path.join(SRC, service)
        if os.path.isdir(full):
            body += folder_item(full, 1)
    xml = (
        '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" '
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" '
        'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">\n'
        "\t<External>null</External>\n\t<External>nil</External>\n" + body + "</roblox>\n"
    )
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write(xml)
    print("Wrote", OUT, "(%d KB)" % (len(xml) // 1024))


if __name__ == "__main__":
    main()
