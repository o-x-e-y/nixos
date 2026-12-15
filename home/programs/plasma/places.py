import json
import sys
import time
from pathlib import Path

from lxml import etree

path = Path(sys.argv[1])
places = json.loads(sys.argv[2])

# Dolphin writes its default places on first start; adding ours to a file
# that doesn't exist yet would stop it from doing that.
if not path.exists():
    sys.exit(0)

tree = etree.parse(str(path))
root = tree.getroot()
icon_tag = "{http://www.freedesktop.org/standards/desktop-bookmarks}icon"
changed = False

for i, place in enumerate(places):
    href = "file://" + place["path"]
    if root.find(f"bookmark[@href='{href}']") is not None:
        continue

    bookmark = etree.Element("bookmark", href=href)
    etree.SubElement(bookmark, "title").text = place["title"]
    info = etree.SubElement(bookmark, "info")
    freedesktop = etree.SubElement(info, "metadata", owner="http://freedesktop.org")
    etree.SubElement(freedesktop, icon_tag, name=place["icon"])
    kde = etree.SubElement(info, "metadata", owner="http://www.kde.org")
    etree.SubElement(kde, "ID").text = f"{int(time.time())}/{i}"

    network = root.find("bookmark[@href='remote:/']")
    if network is not None:
        network.addprevious(bookmark)
    else:
        root.append(bookmark)
    changed = True

if changed:
    etree.indent(root, space=" ")
    tree.write(str(path), xml_declaration=True, encoding="UTF-8")
