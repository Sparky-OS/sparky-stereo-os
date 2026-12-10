#!/usr/bin/env python3
"""pns-order.py PAIRS OUT: Variety's own per-eye path (VarietyWindow.build_imagemagick_filter_cmd's stereo branch, with the
neutral filter "-modulate 100" at 1920x1080) run on each pair of make-pairs.py, without a session: the layout Variety
reads, the ImageMagick command it builds, and where each eye's bar is in the picture it would hand the desktop."""
import os, shlex, shutil, subprocess, sys
from variety.Stereo import finish_stereo_command, get_stereo_layout, needs_per_eye_processing, stereo_cmd_string
pairs, out = sys.argv[1], sys.argv[2]
w, h = 1920, 1080
magick = shutil.which("magick") or "convert"
for name in ("pair.jps", "pair.pns"):
    src = os.path.join(pairs, name); dst = os.path.join(out, name + ".filtered.jpg")
    layout = get_stereo_layout(src)
    per_eye = ["-scale", "%dx%d^" % (w, h), "-modulate", "100", "-gravity", "center", "-extent", "%dx%d" % (w, h)]
    args = [magick, src, *shlex.split(stereo_cmd_string(layout, per_eye, src)), dst]
    subprocess.run(args, check=True)
    finish_stereo_command(args, src, dst)
    eyes = subprocess.run([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), "stereo-eyes.py"), dst, str(w)], capture_output=True, text=True).stdout.strip()
    print("%s: layout %s, per eye %s; %s" % (name, layout, needs_per_eye_processing(layout), eyes))
