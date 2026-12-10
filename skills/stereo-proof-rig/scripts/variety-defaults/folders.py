"""folders.py OUT MODE: the pictures Variety's rotation takes from the four places Debian and KDE put wallpapers, on a
1920x1080 screen. MODE published: Util.is_image on every file (published Variety); fork: VarietyWindow's
is_wallpaper_picture and one_size_per_picture (+stereo3d3); stereo or image: is_wallpaper_picture and the rule by
wallpaper type, one_picture_per_package, for a desktop on Stereo Image or on any other type (+stereo3d4). Writes taken.txt and left.txt (left = pictures the folders hold but the
rotation does not take)."""
import os, sys, types
import gi
gi.require_version("Gdk", "3.0")
from gi.repository import Gdk
from variety.Util import Util
OUT, MODE = sys.argv[1], sys.argv[2]
ROOTS = ["/usr/share/wallpapers", "/usr/share/backgrounds", "/usr/share/desktop-base", "/usr/share/images/desktop-base"]
every = sorted(set(Util.list_files(folders=ROOTS, filter_func=Util.is_image, max_files=100000, randomize=False)))
if MODE == "published":
    taken = every
else:
    from variety.VarietyWindow import VarietyWindow
    class Screen:
        def get_width(self): return 1920
        def get_height(self): return 1080
    Gdk.Screen.get_default = staticmethod(lambda: Screen())
    me = types.SimpleNamespace(folders=ROOTS)
    picked = [p for p in Util.list_files(folders=ROOTS, filter_func=lambda p: VarietyWindow.is_wallpaper_picture(me, p), max_files=100000, randomize=False)]
    if MODE == "fork":
        taken = sorted(set(VarietyWindow.one_size_per_picture(me, picked)))
    else:
        taken = sorted(set(VarietyWindow.one_picture_per_package(picked, MODE == "stereo", (1920, 1080))))
left = sorted(set(every) - set(taken))
open(os.path.join(OUT, "taken.txt"), "w").write("\n".join(taken) + "\n")
open(os.path.join(OUT, "left.txt"), "w").write("\n".join(left) + "\n")
print(MODE, "listed", len(every), "taken", len(taken), "left", len(left))
