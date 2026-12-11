"""Row 687 milestone 2: what the Display Settings page showed in each language (its own reports), against the strings
the recipe's catalogue patch gives each language (and the source strings for en)."""
import json, re, sys, pathlib
row = pathlib.Path(sys.argv[1])
po_patch = pathlib.Path(sys.argv[2]).read_text()
LABEL = "Color intensity:"
TIP = "How intense the colors of everything on this screen are: at 100% they are shown as they are, at 0% in gray, and above 100% they are more vivid. Lightness and hue stay the same. Graphics drivers call this digital vibrance."
STRETCH = "Stretch sRGB colors:"
STRETCH_TIP = "Stretches the colors of sRGB content towards the colors this screen can show: at 0% they are shown accurately, at 100% they use every color the screen has. Other content is not changed."
def expected(lang):
    if lang == "en":
        return {LABEL: LABEL, TIP: TIP, STRETCH: STRETCH, STRETCH_TIP: STRETCH_TIP}
    part = po_patch.split(f"a/po/{lang}/kcm_kscreen.po", 1)[1].split("diff -ruN")[0]
    out = {}
    for mid, mstr in re.findall(r'^\+msgid "(.*)"\n\+msgstr "(.*)"$', part, re.M):
        out[mid.replace('\\"', '"')] = mstr.replace('\\"', '"')
    return out
for rep in sorted(row.glob("report-*.json")):
    lang = rep.stem[len("report-"):]
    if lang.startswith("set"):
        continue
    items = json.load(open(rep))["items"]
    exp = expected(lang)
    label = next((i for i in items if i.get("text") == exp.get(LABEL)), None)
    if not label:
        print(f"{lang}: no '{exp.get(LABEL)}' on the page")
        continue
    y = label["rect"][1] + label["rect"][3] / 2
    row_items = [i for i in items if abs(i["rect"][1] + i["rect"][3] / 2 - y) < 30 and i["rect"][0] > label["rect"][0]]
    spin = next(i for i in row_items if "Spin" in i["cls"])
    slider = next(i for i in row_items if "Slider" in i["cls"])
    tip = next(i for i in row_items if "toolTip" in i)
    tip_ok = tip["toolTip"] == exp.get(TIP)
    shown = [i.get("text") for i in items if i.get("text") == "%s" % (spin.get("value") and "")]
    line = (f"{lang}: '{label['text']}' (catalogue's word), slider {slider['from']:.0f} to {slider['to']:.0f} step {slider['stepSize']:.0f} "
            f"at {slider['value']:.0f}, spin box {spin['from']:.0f} to {spin['to']:.0f} step {spin['stepSize']:.0f} at {spin['value']:.0f}; "
            f"tooltip {'is the catalogue' + chr(39) + 's' if tip_ok else 'DIFFERS from the catalogue'}: {tip['toolTip']}")
    stretch = next((i for i in items if i.get("text") == exp.get(STRETCH)), None)
    if stretch:
        sy = stretch["rect"][1] + stretch["rect"][3] / 2
        stip = next((i for i in items if "toolTip" in i and abs(i["rect"][1] + i["rect"][3] / 2 - sy) < 30), None)
        line += f"; '{stretch['text']}' shown, its tooltip {'is the catalogue' + chr(39) + 's' if stip and stip['toolTip'] == exp.get(STRETCH_TIP) else 'DIFFERS'}"
    print(line)
