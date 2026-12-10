"""meta.py OUT: Variety's Util.write_metadata and Util.set_rating on a JPEG and a PNG made here, inside the rig image;
OUT/result.json says per format what write_metadata returned, whether a .metadata.json sidecar appeared and what
exiftool reads in the file (the GExiv2 0.16 row of rows 677)."""
import json, os, subprocess, sys, logging
logging.basicConfig(level=logging.ERROR, format="%(levelname)s %(message)s")
from variety.Util import Util
out = sys.argv[1]
res = {}
for ext in ("jpg", "png"):
    f = os.path.join(out, "sample." + ext)
    subprocess.run(["magick", "-size", "64x32", "xc:#336699", f], check=True)
    ok = Util.write_metadata(f, {"sourceName": "rig", "author": "Rig Author", "headline": "h"})
    side = os.path.exists(f + ".metadata.json")
    inside = subprocess.run(["exiftool", "-s", "-XMP-variety:all", "-XMP-dc:Creator", f], capture_output=True, text=True).stdout.strip()
    back = Util.read_metadata(f)
    res[ext] = {"returned": ok, "sidecar_json": side, "in_file": inside, "read_back": back}
print(json.dumps(res, indent=1, sort_keys=True))
