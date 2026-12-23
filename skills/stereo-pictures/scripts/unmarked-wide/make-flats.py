#!/usr/bin/python3 -I
# make-flats.py FLATDIR MIDDLEDIR: the flat pictures inside the band that must become flat, and the hard middle (row 1311).
# Drawn with Pillow (fonts: DejaVu), photographs from the installed KDE and Debian wallpapers, each named with its author
# and licence as the wallpaper's own metadata.json gives them. Every picture is unmarked, PNG, inside 2:1 to 3.6:1.
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont, ImageOps

flat, middle = sys.argv[1], sys.argv[2]
os.makedirs(flat, exist_ok=True)
os.makedirs(middle, exist_ok=True)
W = '/usr/share/wallpapers'
PHOTO = {
    'EveningGlow': ('Ian-Hex', 'LGPL-3'), 'Path': ('Risto-Saukonpaa', 'LGPL-3'), 'FallenLeaf': ('Martin-Klapetek', 'LGPL-3'),
    'ColdRipple': ('Risto-Saukonpaa', 'LGPL-3'), 'summer_1am': ('Risto-Saukonpaa', 'LGPL-3'),
    'ColorfulCups': ('Dmitri-Popov', 'LGPL-3'), 'Mountain': ('Andy-Betts', 'CC-BY-SA-4.0'),
    'BytheWater': ('Maciej-Wiklo', 'LGPL-3'), 'OneStandsOut': ('Risto-Saukonpaa', 'LGPL-3'), 'Kite': ('Risto-Saukonpaa', 'LGPL-3'),
}


def photo(name):
    d = os.path.join(W, name, 'contents', 'images')
    f = max((os.path.join(d, x) for x in os.listdir(d)), key=os.path.getsize)
    return Image.open(f).convert('RGB')


def credit(*names):
    return '-'.join(f'{n}-by-{PHOTO[n][0]}-{PHOTO[n][1]}' for n in names)


def crop(im, w, h, cx=0.5, cy=0.5):
    s = max(w / im.width, h / im.height)
    im = im.resize((round(im.width * s), round(im.height * s)), Image.Resampling.LANCZOS)
    x = round((im.width - w) * cx)
    y = round((im.height - h) * cy)
    return im.crop((x, y, x + w, y + h))


def font(size, bold=False):
    return ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf' % ('-Bold' if bold else ''), size)


made = []


def save(folder, name, im):
    p = os.path.join(folder, name + f'-{im.width}x{im.height}.png')
    im.save(p)
    made.append((p, im.width / im.height))


# a web page header: logo, menu, search, a title and a button, over a gradient
im = Image.new('RGB', (2400, 800), (250, 250, 252))
d = ImageDraw.Draw(im)
for y in range(140, 800):
    t = (y - 140) / 660
    d.line([(0, y), (2400, y)], fill=(int(30 + 40 * t), int(60 + 60 * t), int(120 + 80 * t)))
d.rectangle((0, 0, 2400, 140), fill=(255, 255, 255))
d.ellipse((60, 30, 140, 110), fill=(40, 110, 200))
d.text((160, 40), 'Northwind Studio', font=font(56, True), fill=(30, 30, 40))
for i, w in enumerate(['Home', 'Products', 'Pricing', 'Blog', 'About us', 'Contact']):
    d.text((900 + i * 190, 50), w, font=font(36), fill=(60, 60, 70))
d.rounded_rectangle((2050, 40, 2350, 100), 20, outline=(150, 150, 160), width=3)
d.text((2080, 52), 'Search...', font=font(30), fill=(150, 150, 160))
d.text((120, 300), 'Build faster, ship calmer.', font=font(110, True), fill=(255, 255, 255))
d.text((120, 470), 'Tools for small teams who care about the details: planning, reviews and releases in one place.',
       font=font(40), fill=(220, 230, 245))
d.rounded_rectangle((120, 600, 560, 700), 30, fill=(255, 190, 60))
d.text((170, 622), 'Start free trial', font=font(44, True), fill=(40, 30, 10))
d.rounded_rectangle((620, 600, 1000, 700), 30, outline=(255, 255, 255), width=4)
d.text((680, 622), 'See a demo', font=font(44, True), fill=(255, 255, 255))
save(flat, 'banner-web-page-header', im)

# three photographs side by side (square crops)
im = Image.new('RGB', (3000, 1000))
for i, n in enumerate(['EveningGlow', 'Path', 'FallenLeaf']):
    im.paste(crop(photo(n), 1000, 1000), (i * 1000, 0))
save(flat, 'strip-three-photographs-' + credit('EveningGlow', 'Path', 'FallenLeaf'), im)
# two different photographs side by side
im = Image.new('RGB', (2560, 960))
im.paste(crop(photo('ColdRipple'), 1280, 960), (0, 0))
im.paste(crop(photo('summer_1am'), 1280, 960), (1280, 0))
save(flat, 'strip-two-different-photographs-' + credit('ColdRipple', 'summer_1am'), im)
# two different photographs with a white gap and captions, as in a slide
im = Image.new('RGB', (2700, 1000), (255, 255, 255))
im.paste(crop(photo('BytheWater'), 1250, 850), (50, 40))
im.paste(crop(photo('Mountain'), 1250, 850), (1400, 40))
d = ImageDraw.Draw(im)
d.text((60, 920), 'Figure 1: by the water, morning', font=font(40), fill=(40, 40, 40))
d.text((1410, 920), 'Figure 2: the mountain from the valley', font=font(40), fill=(40, 40, 40))
save(flat, 'slide-two-photographs-with-captions-' + credit('BytheWater', 'Mountain'), im)

# a timeline
im = Image.new('RGB', (3200, 1000), (255, 255, 255))
d = ImageDraw.Draw(im)
d.line((100, 520, 3100, 520), fill=(40, 40, 40), width=6)
years = list(range(2010, 2027))
events = {2011: 'First prototype', 2013: 'Public beta', 2014: 'Version 1.0', 2016: 'Mobile apps', 2018: 'Team of 40',
          2019: 'Office in Lisbon', 2021: 'Version 3, rewritten', 2023: 'One million users', 2025: 'Open source core'}
for i, y in enumerate(years):
    x = 150 + i * 180
    d.line((x, 500, x, 540), fill=(40, 40, 40), width=4)
    d.text((x - 45, 560), str(y), font=font(34), fill=(60, 60, 60))
    if y in events:
        up = (i % 2 == 0)
        y0 = 200 if up else 680
        d.line((x, 520, x, y0 + (90 if up else 0)), fill=(120, 140, 200), width=3)
        d.rounded_rectangle((x - 140, y0, x + 140, y0 + 90), 16, fill=(225, 232, 250), outline=(120, 140, 200), width=3)
        d.text((x - 125, y0 + 26), events[y], font=font(28), fill=(30, 30, 60))
d.text((100, 60), 'Our story, 2010 to 2026', font=font(70, True), fill=(30, 30, 30))
save(flat, 'timeline', im)

# a chart: two series over a grid, a legend
im = Image.new('RGB', (2800, 1000), (255, 255, 255))
d = ImageDraw.Draw(im)
x0, y0, x1, y1 = 160, 80, 2700, 880
for k in range(0, 11):
    y = y1 - k * (y1 - y0) / 10
    d.line((x0, y, x1, y), fill=(225, 225, 225), width=2)
    d.text((40, y - 18), f'{k * 10}', font=font(30), fill=(90, 90, 90))
for k in range(0, 25):
    x = x0 + k * (x1 - x0) / 24
    d.line((x, y1, x, y1 + 12), fill=(90, 90, 90), width=2)
    if k % 2 == 0:
        d.text((x - 20, y1 + 20), f'{k:02d}h', font=font(26), fill=(90, 90, 90))
d.line((x0, y0, x0, y1), fill=(60, 60, 60), width=3)
d.line((x0, y1, x1, y1), fill=(60, 60, 60), width=3)
rng = np.random.default_rng(5)
xs = np.linspace(x0, x1, 97)
a = 45 + 25 * np.sin(np.linspace(0, 3.3, 97)) + np.cumsum(rng.normal(0, 1.6, 97))
b = 30 + 0.25 * np.arange(97) + 8 * np.sin(np.linspace(0, 9, 97)) + rng.normal(0, 2, 97)
for series, col in ((a, (220, 80, 60)), (b, (50, 110, 200))):
    pts = [(float(x), float(y1 - v / 100 * (y1 - y0))) for x, v in zip(xs, series)]
    d.line(pts, fill=col, width=6)
d.rectangle((2250, 100, 2650, 220), fill=(255, 255, 255), outline=(180, 180, 180), width=2)
d.line((2270, 140, 2340, 140), fill=(220, 80, 60), width=6)
d.text((2360, 120), 'Requests (k)', font=font(30), fill=(40, 40, 40))
d.line((2270, 190, 2340, 190), fill=(50, 110, 200), width=6)
d.text((2360, 170), 'Latency (ms)', font=font(30), fill=(40, 40, 40))
save(flat, 'chart-two-series-grid', im)

# a panorama crop inside the band (one photograph, 3:1)
p = photo('EveningGlow')
save(flat, 'panorama-crop-3to1-' + credit('EveningGlow'), crop(p, p.width, p.width // 3, cy=0.55))
p = photo('Mountain')
save(flat, 'panorama-crop-3.5to1-' + credit('Mountain'), crop(p, p.width, round(p.width / 3.5), cy=0.5))

# the hard middle
tile = crop(photo('OneStandsOut'), 200, 200)
im = Image.new('RGB', (3000, 1000))
for y in range(0, 1000, 200):
    for x in range(0, 3000, 200):
        im.paste(tile, (x, y))
save(middle, 'tiled-pattern-200px-' + credit('OneStandsOut'), im)
im = Image.new('RGB', (2400, 1000), (245, 240, 230))
d = ImageDraw.Draw(im)
for k in range(12):
    d.ellipse((100 + k * 50, 100 + k * 30, 300 + k * 50, 300 + k * 30), outline=(180 - k * 10, 60, 40 + k * 15), width=5)
    d.rectangle((80 + k * 90, 650 - k * 20, 140 + k * 90, 900), fill=(60 + k * 12, 120, 160 - k * 8))
d.text((120, 480), 'NORTH WING', font=font(80, True), fill=(60, 50, 40))
half = im.crop((0, 0, 1200, 1000))
im.paste(ImageOps.mirror(half), (1200, 0))
save(middle, 'mirrored-design', im)
p = crop(photo('Path'), 1280, 960)
im = Image.new('RGB', (2560, 960))
im.paste(p, (0, 0))
im.paste(p, (1280, 0))
save(middle, 'two-copies-of-one-photograph-' + credit('Path'), im)
p = crop(photo('summer_1am'), 1280, 960)
after = ImageEnhance.Contrast(ImageEnhance.Color(p).enhance(1.6)).enhance(1.3).filter(ImageFilter.UnsharpMask(3, 120))
im = Image.new('RGB', (2560, 960))
im.paste(p, (0, 0))
im.paste(after, (1280, 0))
save(middle, 'before-and-after-one-scene-graded-' + credit('summer_1am'), im)
p = crop(photo('ColdRipple'), 1280, 960)
after = p.copy()
ImageDraw.Draw(after).rectangle((700, 300, 1000, 520), fill=(120, 120, 125))
im = Image.new('RGB', (2560, 960))
im.paste(p, (0, 0))
im.paste(after.filter(ImageFilter.GaussianBlur(1.2)), (1280, 0))
save(middle, 'before-and-after-one-scene-retouched-' + credit('ColdRipple'), im)
save(middle, 'blank-white', Image.new('RGB', (3000, 1000), (255, 255, 255)))
save(middle, 'blank-black', Image.new('RGB', (2560, 1080), (0, 0, 0)))
im = Image.new('RGB', (3000, 1000), (255, 255, 255))
ImageDraw.Draw(im).text((2600, 900), 'draft v2', font=font(40), fill=(150, 150, 150))
save(middle, 'nearly-blank-a-word-in-a-corner', im)
im = Image.new('RGB', (2560, 1080))
g = np.linspace(20, 60, 2560)[None, :, None].repeat(1080, 0).repeat(3, 2)
im = Image.fromarray(g.astype(np.uint8))
save(middle, 'nearly-blank-dark-gradient', im)
rng = np.random.default_rng(1311)
save(middle, 'pure-noise-independent-halves', Image.fromarray(rng.integers(0, 256, (1000, 2400, 3), dtype=np.uint8)))
n = rng.integers(0, 256, (1000, 1200, 3), dtype=np.uint8)
save(middle, 'pure-noise-the-same-in-both-halves', Image.fromarray(np.concatenate([n, n], axis=1)))
save(middle, 'repeating-cups-photograph-crop-' + credit('ColorfulCups'), crop(photo('ColorfulCups'), 2560, 1000))
for p, r in made:
    assert 2.0 <= r <= 3.6, (p, r)
    print(f'{r:5.3f}  {p}')
print(f'pictures made: {len(made)}')
