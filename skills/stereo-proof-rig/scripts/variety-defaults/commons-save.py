#!/usr/bin/env python3
"""commons-save.py PAIRS OUT: two pairs saved by Stereo Variety's Wikimedia Commons stereo source through its own code.

The Commons API's answer for each of the source's two categories is parsed by the source (_parse_category, which gives
the file its layout from the category), and each file is saved by the source (download_queue_item, that is
DefaultDownloader.save_locally: the picture as served and the metadata Variety writes, Xmp.variety.stereo among it).
The rig has no network, so Util.request answers a picture's URL with the bytes of a local JPEG pair drawn as
make-pairs.py draws its pairs (left eye red bar, right eye green bar 80 px further right): the crosseye category's file
right eye first, the parallel category's file left eye first, as each category says of its files.
Prints, per file: the saved path, the layout in Variety's metadata and the layout Variety's get_stereo_layout reads."""
import io, os, sys
from PIL import Image
from variety.Util import Util
from variety.Stereo import get_stereo_layout
from variety.plugins.builtin.downloaders.WikimediaCommonsStereoDownloader import (
    STEREO_CATEGORIES, WikimediaCommonsStereoDownloader)

pairs, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
left_first = Image.open(os.path.join(pairs, "pair.pns")).convert("RGB")  # make-pairs.py: left eye first
w, h = left_first.size
right_first = Image.new("RGB", (w, h))
right_first.paste(left_first.crop((w // 2, 0, w, h)), (0, 0))
right_first.paste(left_first.crop((0, 0, w // 2, h)), (w // 2, 0))
served = {}


class Response:
    def __init__(self, data):
        self.data = data

    def iter_content(self, n):
        for i in range(0, len(self.data), n):
            yield self.data[i : i + n]


def request(url, data=None, stream=False, method=None, timeout=30, headers=None):
    return Response(served[url])


Util.request = staticmethod(request)
source = WikimediaCommonsStereoDownloader()
source.target_folder = out
for category, layout in STEREO_CATEGORIES:
    kind = "parallel" if "parallel" in category else "crosseye"
    name = "Rig_%s_pair.jpg" % kind
    url = "https://upload.wikimedia.org/wikipedia/commons/0/00/" + name
    buf = io.BytesIO()
    (left_first if kind == "parallel" else right_first).save(buf, "JPEG", quality=95)
    served[url] = buf.getvalue()
    answer = {"query": {"pages": {"1": {"title": "File:" + name, "imageinfo": [{
        "url": url, "width": w, "height": h, "mime": "image/jpeg", "extmetadata": {
            "LicenseShortName": {"value": "CC BY-SA 4.0"}, "Artist": {"value": "<a href=\"#\">Rig</a>"}}}]}}}}
    queue = source._parse_category(answer, layout)
    if len(queue) != 1:
        print("%s: the source parsed %d items" % (category, len(queue)))
        sys.exit(1)
    path = source.download_queue_item(queue[0])
    meta = Util.read_metadata(path) or {}
    print("%s: %s metadata %s read %s" % (kind, path, meta.get("stereo"), get_stereo_layout(path)))
