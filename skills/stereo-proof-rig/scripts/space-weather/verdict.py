#!/usr/bin/python3
# SPDX-License-Identifier: MIT
"""verdict.py ROW EXPECT...: one row's verdict, one line: PASS or FAIL, then what was measured; exit 0 on PASS.
EXPECT (a '+' stands for a space):
  aurora=yes|no      the aurora icon at the widget's place in the capture: every eye, desktop and panel (RMS below 8)
  after=yes|no       the same in the capture after the page's action (screen-after.png)
  text=WORDS         the page's texts hold WORDS          textafter=WORDS    the page's texts after the action hold WORDS
  status-changes     the page's status line after the action differs from before and starts with "Updated"
  sd=off-stops       the systemd stand-in: one run of the service, then StopUnit on the timer, no run and no StartUnit after
  sd=switch-on       after the page's action: StartUnit on the timer, then a run of the service that exits 0
  sd=button          after the page's action: StartUnit on the service by the page, then a run that exits 0
  requests-after=N   NOAA's stand-in answered exactly N requests after the page's action
  icon=NAME          the best match at the widget's place is NAME (RMS below 8) in every eye, desktop and panel; on a 3D
                     output both eyes find NAME's own views at the same position, so the pair's separation is unchanged
                     (with placeas=, at the offset the reference row's own icon has there instead)
  desktop=NAME, panel=NAME   the same for one region
  placeas=ROW        on a 3D output, the offset between the eyes of each region's icon equals the offset of the best
                     match at the same place in ROW (a path, e.g. the published set's capture under /refrows): a desktop
                     widget stands at its own depth, so its icon is not at 0; the panel's is
  tip=WORDS          the panel icon's tooltip holds WORDS: a label of plasmashell's accessibility tree during the hover
                     (hover-atspi.json) that was not there before it (atspi.json); Plasma's tooltip window is not marked
                     "showing", so its label is taken in any state and its box is said
  notpanel=A,B       no eye's best match in the panel is A or B with an error below 8 (a one-colour drawing cannot be
                     matched on its opaque pixels: a flat patch of its colour matches it)
  samepanelas=ROW    the panel icon's box (x 1874 to 1909, y 1036 to 1067 of each eye) is the same, within 8 levels, as in
                     the row ROW beside this one (its folder next to this row's)
"""
import json
import os
import sys
from datetime import datetime

R = sys.argv[1]
P = os.path.join(R, 'login', 'probe')
expect = sys.argv[2:]
bad, facts = [], []


def lines(path):
	try:
		return [l.rstrip('\n') for l in open(path)]
	except OSError:
		return None


def when(text):
	return datetime.fromisoformat(text.strip().replace('Z', '+00:00'))


def aurora(suffix):
	seen = {}
	for region in ('desktop', 'panel'):
		rows = [json.loads(l) for l in (lines(os.path.join(P, 'match-%s%s.jsonl' % (region, suffix))) or []) if l.startswith('{"name')]
		for eye in sorted({r['eye'] for r in rows}):
			rms = min((r['rms'] for r in rows if r['eye'] == eye and r['name'] == 'weather-aurora'), default=None)
			seen['%s/%s' % (region, eye)] = rms
	return seen


def offset(probe, region, name=None):
	"""the right eye's position minus the left eye's of NAME (or of each eye's best match), with the sizes"""
	rows = [json.loads(l) for l in (lines(os.path.join(probe, 'match-%s.jsonl' % region)) or []) if l.startswith('{"name')]
	pos = {}
	for eye in ('left', 'right'):
		mine = [r for r in rows if r['eye'] == eye and (name is None or r['name'] == name)]
		if mine:
			best = min(mine, key=lambda r: r['rms'])
			pos[eye] = (best['x'], best['y'], best['size'], best['name'])
	if len(pos) < 2:
		return None
	return pos['right'][0] - pos['left'][0], pos['right'][1] - pos['left'][1], pos['left'][2] == pos['right'][2], pos['left'][3]


def icon(region, name):
	rows = [json.loads(l) for l in (lines(os.path.join(P, 'match-%s.jsonl' % region)) or []) if l.startswith('{"name')]
	eyes = sorted({r['eye'] for r in rows})
	if not eyes:
		return ['%s: no capture matched' % region], []
	bad, seen, pos = [], [], {}
	for eye in eyes:
		mine = [r for r in rows if r['eye'] == eye]
		top = min(mine, key=lambda r: r['rms'])
		own = min((r for r in mine if r['name'] == name), key=lambda r: r['rms'], default=None)
		other = min((r['rms'] for r in mine if r['name'] != top['name']), default=None)
		seen.append('%s/%s %s %dpx rms %.2f (next %s)' % (region, eye, top['name'], top['size'], top['rms'], 'n/a' if other is None else '%.2f' % other))
		if top['name'] != name or top['rms'] >= 8:
			bad.append('%s/%s shows %s (rms %.2f), not %s' % (region, eye, top['name'], top['rms'], name))
		if own:
			pos[eye] = (own['x'], own['y'], own['size'])
	if 'left' in pos and 'right' in pos:
		dx, dy = pos['right'][0] - pos['left'][0], pos['right'][1] - pos['left'][1]
		want = (0, 0, 'its own pair at the same place')
		if REF:
			ref = offset(os.path.join(REF, 'login', 'probe'), region)
			if ref is None:
				bad.append('%s: no pair matched in the reference %s' % (region, REF))
				return bad, seen
			want = (ref[0], ref[1], '%s there in %s' % (ref[3], os.path.basename(REF.rstrip('/'))))
		seen.append('%s eyes dx %d dy %d (%s: dx %d dy %d)' % (region, dx, dy, want[2], want[0], want[1]))
		if (dx, dy) != want[:2] or pos['left'][2] != pos['right'][2]:
			bad.append('%s: %s at dx %d dy %d between the eyes, %s at dx %d dy %d' % (region, name, dx, dy, want[2], want[0], want[1]))
	return bad, seen


REF = next((i.partition('=')[2] for i in expect if i.startswith('placeas=')), None)
action_t0 = lines(os.path.join(P, 'action-t0.txt'))
action_t0 = when(action_t0[0]) if action_t0 else None
calls = [json.loads(l) for l in (lines(os.path.join(P, 'systemd.jsonl')) or [])]
for item in expect:
	key, _, value = item.partition('=')
	value = value.replace('+', ' ')
	if key in ('aurora', 'after'):
		seen = aurora('' if key == 'aurora' else '-after')
		if len(seen) < 2:
			bad.append('%s: no capture matched' % key)
			continue
		shown = {k: v is not None and v < 8 for k, v in seen.items()}
		facts.append('%s %s' % (key, ' '.join('%s:%s' % (k, 'n/a' if v is None else round(v, 2)) for k, v in sorted(seen.items()))))
		if (value == 'yes') != all(shown.values()) or (value == 'no' and any(shown.values())):
			bad.append('%s=%s, aurora RMS %s' % (key, value, seen))
	elif key in ('icon', 'desktop', 'panel'):
		for region in (('desktop', 'panel') if key == 'icon' else (key,)):
			b, f = icon(region, value)
			bad += b
			facts += f
	elif key == 'notpanel':
		rows = [json.loads(l) for l in (lines(os.path.join(P, 'match-panel.jsonl')) or []) if l.startswith('{"name')]
		for eye in sorted({r['eye'] for r in rows}):
			top = min((r for r in rows if r['eye'] == eye), key=lambda r: r['rms'])
			facts.append('panel/%s best %s rms %.2f' % (eye, top['name'], top['rms']))
			if top['name'] in value.split(',') and top['rms'] < 8:
				bad.append('panel/%s shows %s (rms %.2f)' % (eye, top['name'], top['rms']))
	elif key == 'samepanelas':
		import numpy as np
		from PIL import Image
		other = os.path.join(os.path.dirname(os.path.abspath(R)), value, 'login', 'probe', 'screen.png')
		mine = os.path.join(P, 'screen.png')
		if not (os.path.exists(other) and os.path.exists(mine)):
			bad.append('samepanelas: a capture is missing (%s)' % other)
			continue
		a, b = [np.asarray(Image.open(f).convert('RGB')).astype(int) for f in (mine, other)]
		eyes = 2 if a.shape[1] >= 3800 else 1
		for e in range(eyes):
			w = a.shape[1] // eyes
			box = lambda m: m[1036:1068, e * w + 1874:e * w + 1910]
			diff = int(np.abs(box(a) - box(b)).max())
			facts.append('panel box eye %d against %s: largest difference %d' % (e, value, diff))
			if diff > 8:
				bad.append('panel box eye %d differs from %s by %d' % (e, value, diff))
	elif key == 'tip':
		def labels(name):
			try:
				objs = json.load(open(os.path.join(P, name)))['objects']
			except (OSError, ValueError, KeyError):
				return None
			return [o for o in objs if value in ((o.get('name') or '') + '\n' + (o.get('text') or ''))]
		during, before = labels('hover-atspi.json'), labels('atspi.json')
		if during is None:
			bad.append('tooltip: no accessibility dump during the hover')
		elif not during:
			bad.append('tooltip missing: %s' % value)
		elif before:
			bad.append('tooltip: "%s" was already there before the hover' % value)
		else:
			o = during[0]
			facts.append('tooltip "%s" (%s at %s, showing %s, only during the hover)' % ((o.get('name') or o.get('text')).replace('\n', ' / '), o.get('role'), o.get('box'), o.get('showing')))
	elif key in ('text', 'textafter'):
		texts = lines(os.path.join(P, 'page-texts.txt' if key == 'text' else 'page-texts-after.txt')) or []
		if not any(value in t for t in texts):
			bad.append('%s missing: %s' % (key, value))
		else:
			facts.append('%s "%s"' % (key, value))
	elif key == 'status-changes':
		status = lambda name: next((t for t in (lines(os.path.join(P, name)) or []) if t.startswith(('Updated ', 'Not downloaded'))), None)
		before, after = status('page-texts.txt'), status('page-texts-after.txt')
		facts.append('status "%s" -> "%s"' % (before, after))
		if not after or before == after or not after.startswith('Updated '):
			bad.append('status did not change: "%s" -> "%s"' % (before, after))
	elif key == 'sd':
		runs = [c for c in calls if c.get('event') == 'run']
		exits = [c for c in calls if c.get('event') == 'exit']
		timer_calls = [c for c in calls if c.get('event') == 'call' and c['unit'].endswith('.timer')]
		facts.append('systemd: %s' % ', '.join('%s %s%s' % (c['time'][11:23], c.get('method') or c['event'], (' ' + c['unit'].split('.')[-1] + ' by ' + c['caller']) if c.get('event') == 'call' else (' (%s)' % c.get('why', c.get('status')))) for c in calls if c.get('event') != 'ready'))
		if value == 'off-stops':
			stops = [c for c in timer_calls if c['method'] == 'StopUnit']
			starts = [c for c in timer_calls if c['method'] == 'StartUnit']
			if len(runs) != 1 or len(stops) != 1 or starts or (stops and runs and when(stops[0]['time']) < when(runs[0]['time'])):
				bad.append('expected one run, then one StopUnit on the timer and nothing after: %d runs, %d StopUnit, %d StartUnit' % (len(runs), len(stops), len(starts)))
		elif value in ('switch-on', 'button'):
			unit = '.timer' if value == 'switch-on' else '.service'
			if action_t0 is None:
				bad.append('no page action recorded')
				continue
			started = [c for c in calls if c.get('event') == 'call' and c['method'] == 'StartUnit' and c['unit'].endswith(unit) and when(c['time']) >= action_t0]
			later = [c for c in runs if started and when(c['time']) >= when(started[0]['time'])]
			ok = [c for c in exits if later and when(c['time']) >= when(later[0]['time']) and c['status'] == 0]
			if not started or not later or not ok:
				bad.append('expected StartUnit on the %s after the action, then a run that exits 0: %d StartUnit, %d runs, %d clean exits' % (unit[1:], len(started), len(later), len(ok)))
			elif value == 'button' and started[0]['caller'] != 'kcmshell6':
				bad.append('StartUnit by %s, not the page' % started[0]['caller'])
	elif key == 'placeas':
		pass
	elif key == 'requests-after':
		requests = [json.loads(l) for l in (lines(os.path.join(R, 'sys', 'noaa-requests.jsonl')) or [])]
		after = [r for r in requests if action_t0 and when(r['time']) >= action_t0.replace(microsecond=0)]
		facts.append('%d requests after the action (%s)' % (len(after), ' '.join(str(r['status']) for r in after)))
		if len(after) != int(value):
			bad.append('%d requests after the action, expected %s' % (len(after), value))
	else:
		bad.append('unknown expectation %s' % item)
print(('FAIL ' + '; '.join(bad) + ' | ' if bad else 'PASS ') + '; '.join(facts))
sys.exit(1 if bad else 0)
