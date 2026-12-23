#!/usr/bin/python3 -I
"""Row 888, continuation 2: which eye's picture a stream's frame 0 holds. The rig's client (eyes-client) paints the left
eye flat red and the right eye flat blue; FFmpeg decodes the stream's last picture, scaled down to 64x36, and this reads
the mean colour of each half: left and right for side by side, top and bottom for top and bottom, the whole picture for 2D.
FFmpeg only decodes here; the mark is read by readback.py's own parser.
Usage: eyes.py FILE.ts sbs|tb|2d EXPECTED      EXPECTED: red,blue (frame 0 the left eye) | blue,red (exchanged) | red (2D)
Prints one line per region, a check and a verdict line; exits 0 only when the colours are as expected."""
import json
import subprocess
import sys

W, H = 64, 36


def label(rgb):
    r, g, b = rgb
    if r > 150 and b < 90 and g < 90:
        return 'red'
    if b > 150 and r < 90 and g < 90:
        return 'blue'
    if max(rgb) < 40:
        return 'black'
    return 'other'


def mean(pixels, x0, y0, x1, y1):
    s = [0, 0, 0]
    n = 0
    for y in range(y0, y1):
        for x in range(x0, x1):
            i = (y * W + x) * 3
            for c in range(3):
                s[c] += pixels[i + c]
            n += 1
    return [round(v / n) for v in s]


def main():
    path, packing, expected = sys.argv[1], sys.argv[2], sys.argv[3].split(',')
    p = subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-map', '0:v:0', '-vf', f'scale={W}:{H}:flags=area', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'],
                       capture_output=True, timeout=300)
    frame = W * H * 3
    frames = len(p.stdout) // frame
    print(f"decoded {frames} pictures of {path} (FFmpeg exit {p.returncode}{', ' + p.stderr.decode(errors='replace').strip()[:200] if p.stderr else ''})")
    if not frames:
        print('VERDICT: FAIL (nothing decoded)')
        return 1
    last = p.stdout[(frames - 1) * frame:frames * frame]
    # a margin of two samples at each seam and edge: the encoder's blocks mix colours across the seam
    if packing == 'sbs':
        regions = {'left half (frame 0)': mean(last, 2, 2, W // 2 - 2, H - 2), 'right half (frame 1)': mean(last, W // 2 + 2, 2, W - 2, H - 2)}
    elif packing == 'tb':
        regions = {'top half (frame 0)': mean(last, 2, 2, W - 2, H // 2 - 2), 'bottom half (frame 1)': mean(last, 2, H // 2 + 2, W - 2, H - 2)}
    else:
        regions = {'whole picture': mean(last, 2, 2, W - 2, H - 2)}
    got = []
    for name, rgb in regions.items():
        got.append(label(rgb))
        print(f"{name}: mean RGB {rgb}, {label(rgb)}")
    ok = got == expected
    print(f"{'PASS' if ok else 'FAIL'} the last picture's halves are {','.join(expected)}: measured {','.join(got)}")
    print(json.dumps({'regions': regions, 'labels': got, 'expected': expected}))
    print(f"VERDICT: {'PASS' if ok else 'FAIL'}")
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main())
