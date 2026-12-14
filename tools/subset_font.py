"""Run with fontTools and the upstream NotoSansCJKjp-Regular.otf (see CREDITS.md)."""
import hashlib
from pathlib import Path
import sys
from fontTools import subset
from fontTools.ttLib import TTFont

base = Path(__file__).resolve().parents[1]
src = Path(sys.argv[1])
font = TTFont(src)
print("Source SHA256", hashlib.sha256(src.read_bytes()).hexdigest())
print(font["name"].getDebugName(0))
text = (base / "i18n/game.csv").read_text(encoding="utf-8")
text += (base / "src/languages.gd").read_text(encoding="utf-8")
text += "↑↓←→‹›↗×°…·"
required = {ord(c) for c in text + text.upper() if c.isprintable()}
missing = required.difference(font.getBestCmap())
print("Unsupported in source", "".join(map(chr, sorted(missing))))
options = subset.Options()
options.name_IDs = ["*"]
options.layout_features = ["locl", "kern"]
cut = subset.Subsetter(options=options)
cut.populate(unicodes=required)
cut.subset(font)
family = "Uninsurable UI"
names = font["name"]
for entry in list(names.names):
    value = {1: family, 3: family + " Regular", 4: family + " Regular",
             6: "UninsurableUI-Regular", 16: family}.get(entry.nameID)
    if value:
        names.setName(value, entry.nameID, entry.platformID, entry.platEncID, entry.langID)
cff = font["CFF "].cff
cff.fontNames[0] = "UninsurableUI-Regular"
cff.topDictIndex[0].FamilyName = family
cff.topDictIndex[0].FullName = family + " Regular"
font.save(base / "i18n/UninsurableUI.otf")
print("Codepoints", len(font.getBestCmap()))
