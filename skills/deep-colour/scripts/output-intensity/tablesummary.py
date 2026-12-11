"""Row 687 milestone 2: the table against the shader, from testOutputIntensity's lines (tables2/*.log)."""
import re, sys, glob, os
rows = {}
for path in sorted(glob.glob(os.path.join(sys.argv[1], "table-*.log"))):
    gpu, table, fmt = re.match(r".*table-(\w+)-(\d+)-(\d+)\.log", path).groups()
    cfg = "shader" if table == "0" else "table %s^3 %s" % (table, "f16" if fmt == "16" else "f32")
    for line in open(path, errors="replace"):
        m = re.search(r"(\w+) intensity ([\d.]+), (\d+) bits: worst ([\d.]+) levels.*?greys moved (\d+); Oklab lightness ([\d.]+), hue ([\d.]+) deg, chroma off the intensity ([\d.]+).*?grey ramp (\d+) levels \((\d+) unchanged\), red ramp (\d+) levels \((\d+) predicted\)", line)
        if m:
            sp, it, bits = m.group(1), m.group(2), int(m.group(3))
            rows.setdefault((gpu, cfg, sp, it, bits), {}).update(dict(worst5=float(m.group(4)), greys=int(m.group(5)), light=float(m.group(6)), hue=float(m.group(7)), chroma=float(m.group(8)), gramp=(int(m.group(9)), int(m.group(10))), rramp=(int(m.group(11)), int(m.group(12)))))
        m = re.search(r"(\w+) intensity ([\d.]+), (\d+) bits: off the prediction beyond the shader's own tolerance: (\d+) of (\d+) channels; worst ([\d.]+) levels, ([\d.]+) of white", line)
        if m:
            sp, it, bits = m.group(1), m.group(2), int(m.group(3))
            rows.setdefault((gpu, cfg, sp, it, bits), {}).update(dict(off=int(m.group(4)), n=int(m.group(5)), worstall=float(m.group(6)), lin=float(m.group(7))))
        m = re.search(r"cost: 1920x1080 into (\d+) bits, intensity ([\d.]+): processor ([\d.]+) ms, wall ([\d.]+) ms, GPU (\S+) ms", line)
        if m:
            rows.setdefault((gpu, cfg, "cost", m.group(2), int(m.group(1))), {}).update(dict(cpu=float(m.group(3)), wall=float(m.group(4)), gpums=m.group(5)))
cfgs = ["shader", "table 65^3 f32", "table 33^3 f32", "table 65^3 f16"]
print("## Precision: every colour of the test (24 chart patches, greys, primaries, two ramps, 8000 random colours), three blending spaces (sRGB, P3, night light)")
print("worst = levels off the double-precision prediction over every non-grey value; off = channels beyond the shader's own tolerance (1 level at 8-12 bits, 8 at 16, or 2e-5 of white in linear light)")
for gpu in ("llvmpipe", "amd", "nvidia"):
    print("\n### %s" % gpu)
    print("| intensity | bits | " + " | ".join(cfgs) + " |")
    print("|---|---|" + "---|" * len(cfgs))
    for it in ("0.0", "0.5", "0.8", "1.2", "1.5", "2.0"):
        for bits in (8, 10, 12, 16):
            cells = []
            for cfg in cfgs:
                worst = max((rows.get((gpu, cfg, sp, it, bits), {}).get("worstall", float("nan")) for sp in ("srgb", "p3", "nightlight")), default=float("nan"))
                off = sum(rows.get((gpu, cfg, sp, it, bits), {}).get("off", 0) for sp in ("srgb", "p3", "nightlight"))
                n = sum(rows.get((gpu, cfg, sp, it, bits), {}).get("n", 0) for sp in ("srgb", "p3", "nightlight"))
                extra = ""
                if bits == 16:
                    hue = max(rows.get((gpu, cfg, sp, it, bits), {}).get("hue", 0) for sp in ("srgb", "p3", "nightlight"))
                    ch = max(rows.get((gpu, cfg, sp, it, bits), {}).get("chroma", 0) for sp in ("srgb", "p3", "nightlight"))
                    li = max(rows.get((gpu, cfg, sp, it, bits), {}).get("light", 0) for sp in ("srgb", "p3", "nightlight"))
                    extra = "; hue %.2f deg, chroma off %.4f, L %.4f" % (hue, ch, li)
                gm = sum(rows.get((gpu, cfg, sp, it, bits), {}).get("greys", 0) for sp in ("srgb", "p3", "nightlight"))
                rr = [rows.get((gpu, cfg, sp, it, bits), {}).get("rramp", (0, 0)) for sp in ("srgb", "p3", "nightlight")]
                ramp = ",".join("%d/%d" % r for r in rr)
                cells.append("worst %.0f, off %d of %d, greys moved %d, red ramp %s%s" % (worst, off, n, gm, ramp, extra))
            print("| %s | %d | %s |" % (it, bits, " | ".join(cells)))
print("\n## The pass's cost at 1920x1080 (60 passes, glFinish after each): processor / wall / GPU timer, ms a pass")
print("| renderer | target | intensity | " + " | ".join(cfgs) + " |")
print("|---|---|---|" + "---|" * len(cfgs))
for gpu in ("llvmpipe", "amd", "nvidia"):
    for bits in (16, 8):
        for it in ("1.0", "0.5", "1.5", "2.0"):
            cells = []
            for cfg in cfgs:
                r = rows.get((gpu, cfg, "cost", it, bits), {})
                cells.append("%.2f / %.2f / %s" % (r.get("cpu", float("nan")), r.get("wall", float("nan")), r.get("gpums", "-")))
            print("| %s | %d bits | %s | %s |" % (gpu, bits, it, " | ".join(cells)))
