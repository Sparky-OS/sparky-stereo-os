#!/usr/bin/env python3
"""flat-save.py PICTURE OUT: PICTURE saved by Stereo Variety's Bing source through its own code (DefaultDownloader.
save_locally: the picture as served and the metadata Variety writes), as a stand-in for a picture of an online flat
source: the rig has no network, so Util.request answers the picture's URL with PICTURE's bytes. Prints the saved path,
the stereo word in Variety's metadata (or its sidecar) and the layout Variety's get_stereo_layout reads."""
import os, sys
from variety.Util import Util
try:
    from variety.Stereo import get_stereo_layout, sidecar_stereo_word
except ImportError:  # the published Variety (0.9.2-1+stereo3d2) has neither
    get_stereo_layout = sidecar_stereo_word = lambda path: None
from variety.plugins.builtin.downloaders.BingDownloader import BingDownloader

picture, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
data = open(picture, "rb").read()


class Response:
    def iter_content(self, n):
        for i in range(0, len(data), n):
            yield data[i : i + n]


Util.request = staticmethod(lambda url, **kw: Response())
source = BingDownloader()
source.target_folder = out
url = "https://www.bing.com/th?id=OHR.RigFlatUltrawide_3440x1440.jpg"
path = source.save_locally("https://www.bing.com/", url, local_filename="RigFlatUltrawide_3440x1440.jpg", force_download=True)
meta = Util.read_metadata(path) or {}
print("%s\tmetadata=%s\tsidecar=%s\tread=%s" % (path, meta.get("stereo"), sidecar_stereo_word(path), get_stereo_layout(path)))
