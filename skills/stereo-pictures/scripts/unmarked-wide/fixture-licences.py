#!/usr/bin/python3 -I
# fixture-licences.py SAMPLES COPYRIGHT: writes the REUSE sidecar (NAME.png.license) of every sample of stereo-layer's
# autotests/twopictures/samples, from the source each sample's name gives, and prints one line per licence group with its
# count; it fails on a sample no rule knows. COPYRIGHT is the tree's debian/copyright: the edition's holder line is the first
# Copyright line of its paragraph for the samples (Files: autotests/twopictures/samples/*), and sView's that of its
# paragraph for the sView demos, so no address is written here. The holders and licences are the sources' own records: the KDE wallpapers'
# metadata.json (KPlugin Authors and License), sparkyos-artwork's and sparky-stereo-welcome's copyright files, sView's
# copyright file, ATTRIBUTIONS.md of Sparky-OS/sparky-stereo-os for Robbie Sproule's photographs, and the README of that
# repository for the edition's documents (the guide drawings): "The documents are licensed under the Creative Commons
# Attribution 4.0 International licence (CC BY 4.0): share and adapt them, giving credit to Sparky Stereo OS."
# Lane 473y's scene with photographs as plain textures (473y-34) has no recorded source for those photographs, so it is
# not a fixture; the full-size sets keep it for the probes.
import os
import sys

EDITION = None  # the samples paragraph's first Copyright line, read from COPYRIGHT
SVIEW = None  # the sView demos paragraph's first Copyright line, read from COPYRIGHT
ARTWORK = '2026 Daniel Ramos (Capitain Jack)'
BREEZE = 'the KDE Visual Design Group and the Breeze authors (Breeze theme and icons, as breeze-icons and breeze name them)'
# KDE's wallpapers in the samples: (name in the file, author, SPDX licence) from /usr/share/wallpapers/NAME/metadata.json
WALLPAPERS = [
    ('Mountain', 'Andy Betts', 'CC-BY-SA-4.0'),
    ('EveningGlow', 'Ian Hex', 'LGPL-3.0-only'),
    ('BytheWater', 'Maciej Wiklo', 'LGPL-3.0-only'),
    ('Path', 'Risto Saukonpää', 'LGPL-3.0-only'),
    ('ColdRipple', 'Risto Saukonpää', 'LGPL-3.0-only'),
    ('summer_1am', 'Risto Saukonpää', 'LGPL-3.0-only'),
    ('OneStandsOut', 'Risto Saukonpää', 'LGPL-3.0-only'),
    ('FallenLeaf', 'Martin Klapetek', 'LGPL-3.0-only'),
    ('ColorfulCups', 'Dmitri Popov', 'LGPL-3.0-only'),
]
# the flat set's pictures that the file manager's pictures view shows (shot-pictures)
FLAT_SET = [('Sparky Stereo OS (the guide drawings)', 'CC-BY-4.0'), ('Andy Betts', 'CC-BY-SA-4.0'), ('Ian Hex', 'LGPL-3.0-only'),
            ('Maciej Wiklo', 'LGPL-3.0-only'), ('Risto Saukonpää', 'LGPL-3.0-only'), ('Martin Klapetek', 'LGPL-3.0-only')]


def join(licences):
    seen = []
    for item in licences:
        if item not in seen:
            seen.append(item)
    return ' AND '.join(seen)


def licence(name):
    """(holders, SPDX expression) of one sample, by its name."""
    if '473y-34-' in name:
        raise ValueError('473y-34 has no recorded source for its photographs and is not a fixture')
    if 'Robbie-Sproule' in name:
        return ['Robbie Sproule (his photographs on Wikimedia Commons)'], 'CC-BY-2.0'
    if '473y-22-' in name or '473y-24-' in name:
        return ['Robbie Sproule (his photograph on Wikimedia Commons)', EDITION + ' (the procedural texture beside it)'], 'CC-BY-2.0 AND GPL-2.0-or-later'
    if 'guide-drawing' in name:
        return ['2026 Sparky Stereo OS'], 'CC-BY-4.0'
    if 'SparkyStereoStars' in name:
        return [ARTWORK, 'David Nash / Astronexus (HYG Database v4.1)'], 'CC-BY-SA-4.0'
    if 'SparkyStereo' in name:
        return [ARTWORK], 'GPL-2.0-or-later'
    if 'sparky-stereo-welcome-any-screen' in name:
        return ['2018-2026 Daniel Ramos (Capitain Jack)'], 'GPL-2.0-or-later'
    if 'sView-demo' in name:
        return [SVIEW], 'GPL-3.0-or-later'
    if 'shot-desktop-' in name or 'shot-twodesk-' in name:
        return [EDITION + ' (the screenshot)', BREEZE, 'Krystian Zajdel (the Plasma wallpaper Waterfall)'], 'GPL-2.0-or-later AND LGPL-3.0-or-later AND CC-BY-SA-4.0'
    if 'shot-pictures-' in name:
        return [EDITION + ' (the screenshot)', BREEZE] + [name for name, _ in FLAT_SET], join(
            ['GPL-2.0-or-later', 'LGPL-3.0-or-later'] + [spdx for _, spdx in FLAT_SET])
    if 'shot-' in name:
        return [EDITION + ' (the screenshot)', BREEZE, "the applications' authors (their icons, under their programs' licences)"], 'GPL-2.0-or-later AND LGPL-3.0-or-later'
    found = [(author, spdx) for wallpaper, author, spdx in WALLPAPERS if '-' + wallpaper + '-by-' in name]
    if found:
        holders = []
        for author, _ in found:
            if author not in holders:
                holders.append(author)
        return holders, join([spdx for _, spdx in found])
    return [EDITION], 'GPL-2.0-or-later'


def holder_line(copyright_text, files):
    """The first Copyright line of the paragraph whose Files field is exactly FILES."""
    for paragraph in copyright_text.split('\n\n'):
        fields = dict(line.split(': ', 1) for line in paragraph.splitlines() if ': ' in line and not line.startswith(' '))
        if fields.get('Files', '').strip() == files:
            return fields['Copyright'].strip()
    raise ValueError('no paragraph for ' + files)


def main():
    global EDITION, SVIEW
    samples = sys.argv[1]
    text = open(sys.argv[2], encoding='utf-8').read()
    EDITION = holder_line(text, 'autotests/twopictures/samples/*')
    SVIEW = holder_line(text, 'autotests/twopictures/samples/*sView-demo*')
    groups = {}
    for entry in sorted(os.listdir(samples)):
        if not entry.endswith('.png'):
            continue
        holders, spdx = licence(entry[:-4])
        with open(os.path.join(samples, entry + '.license'), 'w', encoding='utf-8') as out:
            for holder in holders:
                out.write('SPDX-FileCopyrightText: ' + holder + '\n')
            out.write('SPDX-License-Identifier: ' + spdx + '\n')
        groups[spdx] = groups.get(spdx, 0) + 1
    for spdx, count in sorted(groups.items()):
        print(count, spdx)


if __name__ == '__main__':
    main()
