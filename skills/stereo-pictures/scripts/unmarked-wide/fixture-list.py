#!/usr/bin/env python3
"""fixture-list.py SETS [MOUNT]: the input of stereo-layer's twopicturessample (KIND:FILE, one a line) for every file of
row 1311's sets under SETS, each with its kind (stereo-layer autotests/twopictures/README.md):

  pair             pairs/, pov/, var/ (real pairs: lane 473y's, marks stripped, two-camera renders, variations)
  pair-by-colours  lane 473y's two wood panels, whose halves have too little to compare at the sample and which the
                   colour test takes for red-cyan pictures, as before row 1314
  flat             flat/, shots/ (drawings, banners, strips, chart, timeline, panoramas, screenshots)
  known-pair       the file manager's icon grids and the wide list with a blank right half (doubts, kept pairs)
  middle           middle/, and the cost pictures of independent noise
  red-cyan         a red-cyan picture in the shape of a pair that the colour test finds
  red-cyan-missed  one it does not find (decided by its halves like any other picture)

jpg/ holds the JPEG copies, named SET--NAME-q90.jpg, each of its original's kind; cost/ the timing pictures. Red-cyan
pictures outside the band (2:1 to 3.6:1) are left out: the halves' question is asked of no other. MOUNT (default /sets) is
where SETS is seen by the generator's container."""
import os
import sys
from PIL import Image

KNOWN_PAIRS = {'shot-files-2560x1080', 'shot-files-3440x1440', 'shot-files-5120x1440', 'shot-details-5120x1440'}
BY_COLOURS = ('473y-42-wood-panel', '473y-43-wood-panel')
RED_CYAN_FOUND = {'made-colour-473y-21-bark-real-photograph-Robbie-Sproule-CC-BY-2.0-3840x1080-1920x800'}
KINDS = {'pairs': 'pair', 'pov': 'pair', 'var': 'pair', 'flat': 'flat', 'shots': 'flat', 'middle': 'middle'}


def kind_of(folder, base):
    kind = KINDS[folder]
    if folder == 'shots' and base in KNOWN_PAIRS:
        return 'known-pair'
    if kind == 'pair' and base.startswith(BY_COLOURS):
        return 'pair-by-colours'
    return kind


def main():
    sets, mount = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else '/sets')
    out = []
    for folder in ['pairs', 'pov', 'var', 'flat', 'shots', 'middle']:
        for name in sorted(os.listdir(os.path.join(sets, folder))):
            if name.endswith('.tsv') or name.startswith('.'):
                continue
            out.append(f'{kind_of(folder, os.path.splitext(name)[0])}:{mount}/{folder}/{name}')
    for name in sorted(os.listdir(os.path.join(sets, 'jpg'))):
        folder, rest = name.split('--', 1)
        out.append(f'{kind_of(folder, rest[:-len("-q90.jpg")])}:{mount}/jpg/{name}')
    for name in sorted(os.listdir(os.path.join(sets, 'cost'))):
        kind = 'flat' if 'drawing' in name else 'pair' if 'real-pair' in name else 'middle'
        out.append(f'{kind}:{mount}/cost/{name}')
    for name in sorted(os.listdir(os.path.join(sets, 'redcyan'))):
        with Image.open(os.path.join(sets, 'redcyan', name)) as im:
            w, h = im.size
        if 2 * h <= w and 5 * w <= 18 * h:
            base = os.path.splitext(name)[0]
            out.append(f'{"red-cyan" if base in RED_CYAN_FOUND else "red-cyan-missed"}:{mount}/redcyan/{name}')
    print('\n'.join(out))


if __name__ == '__main__':
    main()
