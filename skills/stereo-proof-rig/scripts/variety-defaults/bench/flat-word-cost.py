#!/usr/bin/python3
"""flat-word-cost.py PICTURE COUNT: the cost of Variety's once-only word for earlier downloads (Stereo.write_flat_words)
on COUNT downloads, each a copy of PICTURE: as Variety 0.9.2-1+stereo3d2 left them (the record in a sidecar), and with
the record in the file's own metadata (XMP); then a second run with every word in place. Prints seconds per case."""
import json
import os
import shutil
import sys
import tempfile
import time

from variety.Stereo import write_flat_words
from variety.Util import Util

MARKER = ".variety_download_folder"


def folder(picture, count, record_in):
    top = tempfile.mkdtemp(dir=os.environ.get("BENCH_DIR"))
    open(os.path.join(top, MARKER), "w").write("x")
    os.mkdir(os.path.join(top, "Bing"))
    for i in range(count):
        path = os.path.join(top, "Bing", "Picture_%04d.jpg" % i)
        shutil.copyfile(picture, path)
        record = {"sourceType": "bing", "sourceName": "Bing", "sourceURL": "https://www.bing.com/%d" % i, "imageURL": "u"}
        if record_in == "sidecar":
            with open(path + ".metadata.json", "w") as f:
                json.dump(record, f)
        else:
            Util.write_metadata(path, record)
    return top


picture, count = sys.argv[1], int(sys.argv[2])
for record_in in ("sidecar", "xmp"):
    top = folder(picture, count, record_in)
    t = time.monotonic()
    looked, written = write_flat_words(top, MARKER)
    first = time.monotonic() - t
    t = time.monotonic()
    again = write_flat_words(top, MARKER)
    second = time.monotonic() - t
    print("%s: %d pictures read, %d words written in %.2f s; second run %s in %.2f s" % (record_in, looked, written, first, again, second))
    shutil.rmtree(top)
