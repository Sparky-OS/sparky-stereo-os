#!/usr/bin/python3 -I
"""Row 888: the rows of the DLNA proof, run in the person's session (session.sh) as uid 1000.

Every row is judged against what PLAN.md says the Throw does. The stream is judged from the bytes the set fetched (the
capture on pc0, or what the fixture set kept), read by readback.py's own parser; what reached the television's side is
judged from the fixture's own records (OUT/fixture), never from the daemon's word. Continuation 2: the sets live in a
network namespace of their own (tv.sh), so every address below is a different host.

  N0  no network at the daemon's start: the list says so; the set is found once pc0 comes up (NET=later)
  F0  the fixture: the software renderer answers an M-SEARCH from its own address; not a row
  D1  gmediarender is found by SSDP and listed: name, identity, kind, its own address
  D2  its entry: the MPEG-TS spelling picked from its Sink, H.264 in MPEG-TS, and what it did not say, said
  H1..H9  hostile sets: a third address (control URL, URLBase), redirects, bodies one byte a second, bodies over the
      caps, a Sink of 1000 entries; each refused or bounded, and the listener on the third address records nothing
  K1..K10 Sinks: no MPEG-TS, a wildcard, each MIME spelling, MPEG-2 only, the person's mode and codec choices
  S1..S5  Throws to gmediarender: 2D; side by side switched on while it runs (the switch against the next key frame,
      and the decoded eyes); the output's eye swap (the mark stays left eye first, the decoded eyes exchanged); top and
      bottom; 3D back to 2D
  R1, R2  sets that fetch: HEAD, a Range (200 and the live stream), the raster, rate and sound their Sink names; the
      192-byte form
  E1..E3  sentences: Stop refused, a set that cannot be reached, a set that never plays (with and without naming the sound)
  E4..E9  sentences: Play refused, SetAVTransportURI not answered, answered with no SOAP, the stream never fetched, the set
          closing the Throw by itself, a chosen mode the set does not list
  W1      the network the set was found on goes down during a Throw (the last row: pc0 stays down)
  U1      (ROWSET unreadable) KWin's output device registry hidden from the daemon: the Throw says the format cannot be read
  M2, M3  (ROWSET openh264) an encoder that writes no mark: side by side set while throwing ends the Throw; the next Throw
          to the same set, whose screen KWin keeps in side by side, does not start
  G1  a set that stops answering during a Throw: three unanswered polls end it; its screen and its sound output go
  X1  a thousand announcements: at most 64 sets, the daemon answers, gmediarender still listed
  L1  (continuation 3) the list full and more announced: said
  B1..B3  goodbyes during a Throw: from another address (ignored); from the set's own while it still answers (a forged one:
      asked at once, ignored); a true one (gmediarender stopped first: the Throw ends); last, since the flood fills the 64 places
  Continuation 3 also: K9, K10 compared word for word; K12 one profile entry; K13 a Cast model's name; K14 DTCP only; Z1, Z2
      compressed answers; E10 nested entities; P1 paused and playing again; P2 a reader that never reads; F1 (ROWSET
      remakefail) the remade encoder cannot be made; F4 (ROWSET openh264) a fact: is the network screen offered once refused

Usage: scenario.py OUT_DIR CLI red|green|nomark|red2|swapred
       (env ENCODER, NET, ROWSET all|n0|stream|unreadable|openh264|remakefail|c3, RIG_COMMIT)
"""
import json
import os
import re
import socket
import subprocess
import sys
import time
import urllib.parse
import urllib.request

OUT, CLI, ROWS = sys.argv[1], sys.argv[2], sys.argv[3]
ENCODER = os.environ.get('ENCODER', 'libx264')
NET = os.environ.get('NET', 'start')
ROWSET = os.environ.get('ROWSET', 'all')
RENDERER_ID = '8f0a1c2e-0888-4d1a-9e2f-00000000a888'
RENDERER_NAME = 'Software TV'
ROWS_DIR = os.path.join(OUT, 'rows')
CTL = os.path.join(OUT, 'ctl')
FIX = os.path.join(OUT, 'fixture')
EYES = '/build2/eyes-client'
os.makedirs(ROWS_DIR, exist_ok=True)
results = []


def fixture_uuid(*keys):
    p = subprocess.run(['python3', '-I', '/scripts/dlna-rig/fixture.py', '--uuid', *keys], capture_output=True, text=True)
    return p.stdout.split()


KEYS = ['third-control', 'third-urlbase', 'redirect-desc', 'redirect-soap', 'trickle-desc', 'trickle-soap', 'big-desc', 'big-soap', 'many-sink',
        'sink-none', 'sink-wildcard', 'sink-mpeg', 'sink-tts', 'sink-mp2t', 'sink-mpegts', 'sink-case', 'sink-mpeg2', 'chosen-mode', 'chosen-codec',
        'renderer-eu', 'renderer-tts', 'stop-refuses', 'unreachable', 'never-plays', 'never-plays-sound', 'gone',
        'play-refuses', 'avt-silent', 'avt-garbage', 'never-fetches', 'closes', 'sink-lpcm',
        # continuation 3
        'gzip-soap', 'gzip-desc', 'pausing', 'never-reads', 'two-profiles', 'cast-model', 'sink-dtcp', 'entities-desc', 'entities-soap']
ID = dict(zip(KEYS, fixture_uuid(*KEYS)))


def now():
    return time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime())


def log(text):
    line = f'{now()} {text}'
    print(line, flush=True)
    with open(os.path.join(OUT, 'scenario.log'), 'a') as f:
        f.write(line + '\n')


def row(rid, claim, expected, measured, start, evidence=''):
    ok = expected == measured
    results.append((rid, ok))
    entry = {'row': rid, 'claim': claim, 'expected': expected, 'measured': measured, 'pass': ok, 'start': start, 'end': now(), 'evidence': evidence}
    with open(os.path.join(OUT, 'rows.jsonl'), 'a') as f:
        f.write(json.dumps(entry) + '\n')
    log(f"ROW {rid} {'PASS' if ok else 'FAIL'}: {claim}; expected {expected!r}, measured {measured!r}")


def run(*cmd, timeout=60):
    try:
        p = subprocess.run(list(cmd), capture_output=True, text=True, timeout=timeout)
        return p.returncode, p.stdout, p.stderr
    except FileNotFoundError as exc:
        return 127, '', str(exc)
    except subprocess.TimeoutExpired:
        return 124, '', 'timeout'


def listing():
    t0 = time.time()
    rc, out, err = run(CLI, 'list', timeout=30)
    took = time.time() - t0
    try:
        devs = {d['id']: d for d in json.loads(out)} if rc == 0 else {}
    except json.JSONDecodeError:
        devs = {}
    return devs, err, took


def devices():
    return listing()[0]


def wait_for(fn, seconds, step=0.5):
    end = time.time() + seconds
    while time.time() < end:
        value = fn()
        if value:
            return value
        time.sleep(step)
    return None


def daemon_log():
    try:
        return open(os.path.join(OUT, 'throwd.log'), errors='replace').read()
    except OSError:
        return ''


def daemon_pid():
    try:
        return int(open(os.path.join(OUT, 'daemon.pid')).read().strip())
    except (OSError, ValueError):
        return 0


def memory():
    """The daemon's resident memory now and at its highest, in KiB (/proc/PID/status VmRSS and VmHWM)."""
    got = {}
    try:
        for line in open(f'/proc/{daemon_pid()}/status'):
            if line.startswith(('VmRSS:', 'VmHWM:')):
                got[line.split(':')[0]] = int(line.split()[1])
    except OSError:
        pass
    return got.get('VmRSS', -1), got.get('VmHWM', -1)


def records(name):
    try:
        return [json.loads(l) for l in open(os.path.join(FIX, name + '.jsonl')) if l.strip()]
    except OSError:
        return []


def stream_port(after, name=RENDERER_NAME):
    found = re.findall(r'asking "?' + re.escape(name) + r'"? to play "?http://[\d.]+:(\d+)/', daemon_log())
    return int(found[after]) if len(found) > after or (after < 0 and found) else None


def screens():
    rc, out, _ = run('kscreen-doctor', '-j')
    try:
        return {o['name']: o for o in json.loads(out).get('outputs', [])}
    except json.JSONDecodeError:
        return {}


def set_stereo(name, value):
    """The network screen's format as a person sets it in Display Settings: the other 3D formats offered, then the twin of
    its mode with that stereo3D value (kscreen-doctor of our libkscreen: 0 2D, 1 side by side half, 2 top and bottom half)."""
    run('kscreen-doctor', f'output.{name}.otherStereoFormats.enable')
    time.sleep(1)
    cur = screens().get(name, {})
    size = next((m.get('size') for m in cur.get('modes', []) if str(m.get('id')) == str(cur.get('currentModeId'))), None)
    twins = {m.get('stereo3D'): m['id'] for m in cur.get('modes', []) if m.get('size') == size}
    target = twins.get(value)
    t_before = time.time()
    rc, o, e = run('kscreen-doctor', f'output.{name}.mode.{target}')
    t_after = time.time()
    log(f'kscreen-doctor {name} mode {target} (stereo3D {value}): rc {rc} {e.strip()[:160]}; issued {t_before:.3f}, returned {t_after:.3f}')
    return target is not None and rc == 0, t_before, t_after


def throw(id_, wait=40):
    rc, out, err = run(CLI, 'throw', id_, '--wait', str(wait), timeout=wait + 10)
    log(f'throw {id_}: rc {rc} {out.strip()} {err.strip()}')
    return rc, (out + err).strip()


def stop(id_):
    rc, out, err = run(CLI, 'stop', id_)
    log(f'stop {id_}: rc {rc} {err.strip()}')
    return rc


def status(id_):
    rc, out, _ = run(CLI, 'status', id_)
    try:
        return json.loads(out)
    except json.JSONDecodeError:
        return {}


def readback(name, port, *expect):
    path = os.path.join(ROWS_DIR, f'{name}-readback.txt')
    if port is None:
        with open(path, 'w') as f:
            f.write('no stream port: the daemon never asked the renderer to play a stream\nVERDICT: FAIL (nothing was fetched)\n')
        return False
    time.sleep(2)
    rc, out, err = run('python3', '-I', '/scripts/readback.py', os.path.join(OUT, 'pc0.pcap'), str(port), os.path.join(ROWS_DIR, name), *expect,
                       timeout=180)
    with open(path, 'w') as f:
        f.write(out + err)
    log(f'readback {name} (port {port}): rc {rc}; ' + ' | '.join(l for l in out.splitlines() if l.startswith(('FAIL', 'VERDICT', 'switch'))))
    return rc == 0


def readback_ts(name, ts, *expect):
    path = os.path.join(ROWS_DIR, f'{name}-readback.txt')
    if not os.path.exists(ts):
        with open(path, 'w') as f:
            f.write(f'{ts} does not exist: the set fetched nothing\nVERDICT: FAIL\n')
        return False
    rc, out, err = run('python3', '-I', '/scripts/readback.py', '--ts', ts, *expect, timeout=180)
    with open(path, 'w') as f:
        f.write(out + err)
    log(f'readback {name} ({ts}): rc {rc}; ' + ' | '.join(l for l in out.splitlines() if l.startswith(('FAIL', 'VERDICT'))))
    return rc == 0


def eyes(name, packing, expected):
    path = os.path.join(ROWS_DIR, f'{name}-eyes.txt')
    ts = os.path.join(ROWS_DIR, name, 'received.ts')
    if not os.path.exists(ts):
        with open(path, 'w') as f:
            f.write('no received stream\nVERDICT: FAIL\n')
        return False, []
    rc, out, err = run('python3', '-I', '/scripts/eyes.py', ts, packing, expected, timeout=320)
    with open(path, 'w') as f:
        f.write(out + err)
    labels = []
    for l in out.splitlines():
        if l.startswith('{'):
            labels = json.loads(l).get('labels', [])
    log(f'eyes {name}: rc {rc}; ' + ' | '.join(l for l in out.splitlines() if l.startswith(('PASS', 'FAIL'))))
    return rc == 0, labels


class EyesClient:
    """The two flat-coloured eyes, declared full side by side, fullscreen on the Throw's network screen."""

    def __init__(self, output, noise=False):
        self.output = output
        self.log = open(os.path.join(ROWS_DIR, f'eyes-client-{int(time.time())}.log'), 'w')
        self.p = subprocess.Popen([EYES, '--output', output] + (['--noise'] if noise else []), stdout=self.log, stderr=subprocess.STDOUT)
        self.ok = bool(wait_for(lambda: 'declared' in open(self.log.name).read() or self.p.poll() is not None, 10))
        log(f'eyes-client on {output}: {open(self.log.name).read().strip()[:200]}')

    def close(self):
        self.p.terminate()
        try:
            self.p.wait(5)
        except subprocess.TimeoutExpired:
            self.p.kill()
        self.log.close()


def ctl(name):
    open(os.path.join(CTL, name), 'w').close()


def fixture_probe():
    """F0: an M-SEARCH from the computer's side, the description and GetProtocolInfo, read without the daemon."""
    info = {'start': now()}
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.setsockopt(socket.IPPROTO_IP, socket.IP_MULTICAST_IF, socket.inet_aton('10.88.0.1'))
    s.bind(('10.88.0.1', 0))
    s.settimeout(4)
    s.sendto(b'M-SEARCH * HTTP/1.1\r\nHOST: 239.255.255.250:1900\r\nMAN: "ssdp:discover"\r\nMX: 2\r\n'
             b'ST: urn:schemas-upnp-org:device:MediaRenderer:1\r\n\r\n', ('239.255.255.250', 1900))
    answers = []
    try:
        while True:
            data, addr = s.recvfrom(4096)
            answers.append({'from': addr[0], 'text': data.decode(errors='replace')})
    except socket.timeout:
        pass
    info['answers'] = len(answers)
    info['answer_addresses'] = sorted({a['from'] for a in answers})
    gmr = [a for a in answers if RENDERER_ID in a['text']]
    loc = next((re.search(r'(?im)^location:\s*(\S+)', a['text']).group(1) for a in gmr if re.search(r'(?im)^location:', a['text'])), None)
    info['gmediarender_location'] = loc
    info['end'] = now()
    with open(os.path.join(ROWS_DIR, 'F0-fixture.json'), 'w') as f:
        json.dump(info, f, indent=1)
    log(f"F0 fixture: {len(answers)} SSDP answers from {info['answer_addresses']}; gmediarender at {loc}")
    return info


def stream_rows():
    """S1..S5: Throws to gmediarender, each with the two coloured eyes on its network screen."""
    name = f'Virtual-{RENDERER_ID}'
    n = 0

    def begin():
        # KWin keeps a network screen's settings by its name and gives them back to the next Throw to the same set (found
        # in the rig: row S4 began in row S3's side by side with the swap); so each row first sets the screen to 2D
        # without the swap, as a person would, and its stream is judged from then on (readback --from)
        nonlocal n
        rc, said = throw(RENDERER_ID)
        wait_for(lambda: status(RENDERER_ID).get('state') == 'throwing', 30)
        wait_for(lambda: name in screens(), 10)
        run('kscreen-doctor', f'output.{name}.swapEyes.disable')
        set_stereo(name, 0)
        time.sleep(1.5)
        t_from = time.time()
        client = EyesClient(name)
        time.sleep(3)
        n += 1
        return rc, client, t_from

    def end(client):
        stop(RENDERER_ID)
        client.close()
        time.sleep(2)

    # S1: 2D
    start = now()
    rc, client, t_from = begin()
    st = status(RENDERER_ID)
    time.sleep(17)
    st2 = status(RENDERER_ID)
    with open(os.path.join(ROWS_DIR, 'S1-status.json'), 'w') as f:
        json.dump({'at-throwing': st, 'after-20-s': st2}, f, indent=1)
    end(client)
    ok = readback('S1', stream_port(n - 1), '--from', f'{t_from:.3f}', '--expect-no-sei', '--fps', '30', '--min-seconds', '15', '--size', '1920x1080')
    e_ok, labels = eyes('S1', '2d', 'red')
    row('S1', 'a Throw in 2D: throwing, gmediarender PLAYING; the bytes it fetched are a live MPEG-TS with the DLNA answer, H.264 1920x1080, '
        'the 30 pictures a second asked within 5 % at both ends (the mean, shortest and longest step reported), no frame packing SEI; the decoded picture is the left eye (red) (rows/S1-*)',
        (0, 'throwing', 'PLAYING', True, ['red']), (rc, st.get('state'), st2.get('playerState'), ok, labels), start)

    # S2: switched to side by side while it runs; the switch against the next key frame
    start = now()
    rc, client, t_from = begin()
    switched, t0, t1 = set_stereo(name, 1)
    time.sleep(15)
    end(client)
    ok = readback('S2', stream_port(n - 1), '--from', f'{t_from:.3f}', '--expect-sei', '3:1', '--fps', '30', '--min-seconds', '15', '--switch-at', f'{t0:.3f}:to3d')
    e_ok, labels = eyes('S2', 'sbs', 'red,blue')
    row('S2', 'side by side (half) set while it runs: every frame packing SEI is type 3 with content 1, a marked key frame arrives within 1 s '
        'of the switch and no later key frame is unmarked; the decoded halves are the left eye then the right (red, blue) (rows/S2-*)',
        (0, True, True, ['red', 'blue']), (rc, switched, ok, labels), start)

    # S3: the output's eye swap
    start = now()
    rc, client, t_from = begin()
    set_stereo(name, 1)
    time.sleep(3)
    rcs, _, errs = run('kscreen-doctor', f'output.{name}.swapEyes.enable')
    log(f'kscreen-doctor {name}.swapEyes.enable: rc {rcs} {errs.strip()[:160]}')
    time.sleep(15)
    st = status(RENDERER_ID)
    with open(os.path.join(ROWS_DIR, 'S3-status.json'), 'w') as f:
        json.dump(st, f, indent=1)
    end(client)
    ok = readback('S3', stream_port(n - 1), '--from', f'{t_from:.3f}', '--expect-last-sei', '3:1', '--expect-sei', '3:1', '--fps', '30', '--min-seconds', '12')
    e_ok, labels = eyes('S3', 'sbs', 'blue,red')
    row('S3', f"the output's eye swap while {ENCODER} encodes: the Throw goes on, every frame packing SEI stays type 3 with content 1 (left eye "
        "first), and the decoded halves are exchanged: frame 0 holds the right eye (blue, red) (rows/S3-*)",
        ('throwing', True, ['blue', 'red']), (st.get('state'), ok, labels), start)

    # S4: top and bottom
    start = now()
    rc, client, t_from = begin()
    switched, t0, t1 = set_stereo(name, 2)
    time.sleep(15)
    end(client)
    ok = readback('S4', stream_port(n - 1), '--from', f'{t_from:.3f}', '--expect-sei', '4:1', '--fps', '30', '--min-seconds', '15', '--switch-at', f'{t0:.3f}:to3d')
    e_ok, labels = eyes('S4', 'tb', 'red,blue')
    row('S4', 'top and bottom (half) set while it runs: every frame packing SEI is type 4 with content 1, a marked key frame within 1 s of the '
        'switch; the decoded top half is the left eye (red, blue) (rows/S4-*)', (0, True, True, ['red', 'blue']), (rc, switched, ok, labels), start)

    # S5: 3D back to 2D
    start = now()
    rc, client, t_from = begin()
    set_stereo(name, 1)
    time.sleep(6)
    switched, t0, t1 = set_stereo(name, 0)
    time.sleep(12)
    end(client)
    ok = readback('S5', stream_port(n - 1), '--from', f'{t_from:.3f}', '--fps', '30', '--min-seconds', '15', '--switch-at', f'{t0:.3f}:to2d')
    e_ok, labels = eyes('S5', '2d', 'red')
    row('S5', f'side by side, then 2D again while {ENCODER} encodes: a key frame without a 3D mark within 1 s of the switch and no 3D mark '
        'from it on; the decoded picture is one eye (red) (rows/S5-*)', (0, True, True, ['red']), (rc, switched, ok, labels), start)


def main():
    log(f"{os.environ.get('RIG_COMMIT', '')}")
    log(f'rows {ROWS}, rowset {ROWSET}, network {NET}, encoder {ENCODER}, with {CLI}')
    if NET == 'later':
        start = now()
        devs, err, took = listing()
        with open(os.path.join(ROWS_DIR, 'N0-list-before.txt'), 'w') as f:
            f.write(json.dumps(devs, indent=1) + '\n--- stderr\n' + err)
        said = 'No network is up' in err
        none = not any(d.get('kind') == 'dlna' for d in devs.values())
        ctl('net-up')
        t_up = time.time()
        found = wait_for(lambda: devices().get(RENDERER_ID), 40)
        took_found = round(time.time() - t_up, 1)
        row('N0', 'the daemon started with no network up: its list says no network is up and lists no television; when pc0 comes up, '
            'gmediarender is found (rows/N0-list-before.txt)', (True, True, True), (said, none, bool(found)), start, f'found {took_found} s after pc0 came up')
    else:
        time.sleep(1)
    if ROWSET == 'n0':
        return verdict()
    fixture_probe()

    start = now()
    found = wait_for(lambda: devices().get(RENDERER_ID), 30)
    row('D1', 'gmediarender is found by SSDP and listed: its name, its identity (the UDN), kind dlna, at its own address in its own namespace',
        (RENDERER_NAME, RENDERER_ID, 'dlna', '10.88.0.2'), ((found or {}).get('name'), (found or {}).get('id'), (found or {}).get('kind'),
                                                             (found or {}).get('address')), start)
    if ROWSET == 'stream':
        stream_rows()
        return verdict()
    if ROWSET == 'unreadable':
        unreadable_row()
        return verdict()
    if ROWSET == 'openh264':
        openh264_rows()
        return verdict()
    if ROWSET == 'remakefail':
        remakefail_row()
        return verdict()
    if ROWSET == 'cast':
        cast_row()
        return verdict()
    if ROWSET == 'sound':
        sound_row()
        return verdict()

    # the hostile sets need up to 10 s each, the trickled ones longer on a daemon without a total limit
    time.sleep(22)
    devs, err, _ = listing()
    with open(os.path.join(ROWS_DIR, 'D-devices.json'), 'w') as f:
        json.dump(devs, f, indent=1)
    dl = daemon_log()
    start = now()
    d = devs.get(RENDERER_ID, {})
    said = d.get('notSaid', [])
    row('D2', "gmediarender's entry: the MPEG-TS spelling picked from its Sink (video/mpeg, the first of its two), H.264 in MPEG-TS; that it did not "
        'say which video, sizes or sounds it takes is said; every one of its 337 Sink entries is read (continuation 3: no cap on entries)',
        ('video/mpeg', 'h264', 'mpegts', True, True, True, True, 337),
        (d.get('mime'), d.get('codec'), d.get('container'), any('without saying which video' in s for s in said),
         any('which picture sizes' in s for s in said), any('which sounds' in s for s in said), 'lists 337 formats' in dl and 'the first 256' not in dl,
         len(d.get('sink', []))), start)

    third = records('third')
    with open(os.path.join(ROWS_DIR, 'H-third.json'), 'w') as f:
        json.dump(third, f, indent=1)

    def third_hits(key):
        return [r for r in third if f'/d/{key}/' in r.get('path', '')]

    start = now()
    row('H1', 'a control URL on a third address (10.88.0.3): the set is not listed, its name and the URL are logged, and nothing reaches the third address',
        (False, True, 0), (ID['third-control'] in devs, 'Fixture third-control' in dl and 'http://10.88.0.3:49300' in dl, len(third_hits('third-control'))), start)
    row('H2', "a URLBase on a third address: not listed, logged with the set's name, nothing reaches the third address",
        (False, True, 0), (ID['third-urlbase'] in devs, 'Fixture third-urlbase (' + ID['third-urlbase'] + '): its URLBase http://10.88.0.3:49300' in dl,
                           len(third_hits('third-urlbase'))), start)
    row('H3', 'a description answered with a redirect to a third address: not followed, the set not listed, the refusal logged',
        (False, True, 0), (ID['redirect-desc'] in devs, ID['redirect-desc'] in dl and 'was not read' in dl, len(third_hits('redirect-desc'))), start)
    rs = devs.get(ID['redirect-soap'], {})
    row('H4', 'a GetProtocolInfo answered with a redirect to a third address: not followed; the set is listed with what went wrong, and cannot be thrown to',
        (True, True, 0), (bool(rs), bool(rs.get('sinkError')) and bool(rs.get('planError')), len(third_hits('redirect-soap'))), start,
        json.dumps({'sinkError': rs.get('sinkError'), 'planError': rs.get('planError')}))
    td = records('trickle-desc')
    row('H5', 'a description sent one byte a second: closed by the daemon within the 10 s total limit (at most 12 s open), the set not listed',
        (True, False), (bool(td) and td[-1]['seconds_open'] <= 12 and 'closed' in td[-1]['end'], ID['trickle-desc'] in devs), start, json.dumps(td))
    ts_ = records('trickle-soap')
    tsd = devs.get(ID['trickle-soap'], {})
    row('H6', 'a GetProtocolInfo answer sent one byte a second: closed within the 10 s total limit; the set listed with that said, not thrown to',
        (True, True), (bool(ts_) and ts_[-1]['seconds_open'] <= 12 and 'closed' in ts_[-1]['end'], bool(tsd.get('sinkError'))), start,
        json.dumps({'fixture': ts_, 'sinkError': tsd.get('sinkError')}))
    row('H7', 'a well-formed description of 300 KiB: refused over the 256 KiB cap, the set not listed, the refusal logged',
        (False, True), (ID['big-desc'] in devs, ID['big-desc'] in dl and '256 KiB' in dl), start)
    bs = devs.get(ID['big-soap'], {})
    row('H8', 'a well-formed GetProtocolInfo answer of about 300 KiB: refused over the 256 KiB cap (continuation 3); the set listed with that said, '
        'not thrown to', (True, True, True), (bool(bs), '256 KiB' in (bs.get('sinkError') or ''), bool(bs.get('planError'))), start,
        json.dumps({'sinkError': bs.get('sinkError')}))
    ms = devs.get(ID['many-sink'], {})
    st_ms = {}
    if ms.get('mime') and not ms.get('planError'):
        throw(ID['many-sink'], 30)
        st_ms = status(ID['many-sink'])
        stop(ID['many-sink'])
    row('H9', 'a Sink of 1000 entries whose one MPEG-TS entry is the last: every entry read (no cap on entries, continuation 3), so the set is '
        'listed as video/mpeg and a Throw to it plays', (1000, 'video/mpeg', '', 'throwing'),
        (len(ms.get('sink', [])), ms.get('mime'), ms.get('planError'), st_ms.get('state')), start,
        json.dumps({'planError': ms.get('planError'), 'status': st_ms}))

    def sink_row(rid, key, claim, expected, fields):
        dv = devs.get(ID[key], {})
        measured = tuple(f(dv) for f in fields)
        row(rid, claim, expected, measured, start, json.dumps({k: dv.get(k) for k in ('mime', 'mode', 'soundId', 'planError', 'notSaid', 'profiles', 'sink')}))

    sink_row('K1', 'sink-none', 'a Sink without MPEG-TS: listed, and why it cannot be thrown to is said', (True, True),
             [bool, lambda dv: 'does not list an MPEG transport stream over HTTP' in (dv.get('planError') or '')])
    sink_row('K2', 'sink-wildcard', 'a Sink of http-get:*:*:* only: MPEG-TS is tried as video/mpeg and that the set did not say which video is said',
             ('video/mpeg', True, ''), [lambda dv: dv.get('mime'), lambda dv: any('without saying which video' in s for s in dv.get('notSaid', [])),
                                        lambda dv: dv.get('planError')])
    sink_row('K3', 'sink-mpeg', 'video/mpeg with AVC_TS_NA_ISO: that spelling, 1920x1080 at 30 (an NA system), stereo AAC first of the sounds it lists',
             ('video/mpeg', '1920x1080@30', 'aac', ['AVC_TS_NA_ISO']), [lambda dv: dv.get('mime'), lambda dv: dv.get('mode'),
                                                                         lambda dv: dv.get('soundId'), lambda dv: dv.get('profiles')])
    sink_row('K4', 'sink-tts', 'video/vnd.dlna.mpeg-tts with AVC_TS_NA_T: the 192-byte spelling kept', ('video/vnd.dlna.mpeg-tts', ''),
             [lambda dv: dv.get('mime'), lambda dv: dv.get('planError')])
    sink_row('K5', 'sink-mp2t', 'video/mp2t: matched as MPEG-TS, in that spelling', ('video/mp2t', ''), [lambda dv: dv.get('mime'), lambda dv: dv.get('planError')])
    sink_row('K6', 'sink-mpegts', 'video/mpegts: matched as MPEG-TS, in that spelling', ('video/mpegts', ''), [lambda dv: dv.get('mime'), lambda dv: dv.get('planError')])
    sink_row('K7', 'sink-case', 'Video/MPEG with AVC_TS_HD_EU_ISO: matched without regard to case; 1920x1080 at 25 (a 50 Hz system)',
             (True, '1920x1080@25', ''), [lambda dv: (dv.get('mime') or '').lower() == 'video/mpeg', lambda dv: dv.get('mode'), lambda dv: dv.get('planError')])
    sink_row('K8', 'sink-mpeg2', 'MPEG-TS listed only with MPEG-2 profile names: why it cannot be thrown to is said, with the names', (True,),
             [lambda dv: 'only with other video than H.264 (MPEG_TS_SD_NA_ISO, MPEG_TS_HD_NA_ISO)' in (dv.get('planError') or '')])
    k9 = ('The Throw to Fixture chosen-mode cannot start as chosen: 3840x2160@30 is not a mode Fixture chosen-mode takes in H.264. '
          'Choose another mode on its page.')
    sink_row('K9', 'chosen-mode', "the person's mode 3840x2160 at 30, which the set does not list: told, not replaced, in the whole sentence with "
             "the set's name and what to do (continuation 3, compared word for word); no container or sound shown", (k9, '', ''),
             [lambda dv: dv.get('planError'), lambda dv: dv.get('container'), lambda dv: dv.get('soundId')])
    sink_row('K11', 'sink-lpcm', 'AVC_TS_HD_60_LPCM_T, a profile whose only sound is LPCM, which a Throw does not carry in MPEG-TS: why it '
             'cannot be thrown to is said, with the sound', (True,),
             [lambda dv: 'lists only sounds a Throw cannot carry in MPEG-TS: LPCM' in (dv.get('planError') or '')])
    k10 = ('The Throw to Fixture chosen-codec cannot start as chosen: a television is thrown to in H.264 only, not in HEVC. '
           'Choose H.264 on its page.')
    sink_row('K10', 'chosen-codec', "the person's codec HEVC (Codec=hevc) for a television: told in the whole sentence, the codec named "
             '(continuation 3, compared word for word); no container or sound shown', (k10, '', ''),
             [lambda dv: dv.get('planError'), lambda dv: dv.get('container'), lambda dv: dv.get('soundId')])
    # continuation 3: one profile entry, no Cast table row, protected streams, the compressed answers
    sink_row('K12', 'two-profiles', "the second reading's Sink (AVC_TS_HD_50_AC3_ISO in video/mpeg, AVC_TS_HD_60_AAC_T in the 192-byte form): "
             'mode, sound and spelling from ONE entry, the best by raster then rate (the 60 Hz one): 192-byte, 1920x1080 at 30, AAC',
             ('video/vnd.dlna.mpeg-tts', '1920x1080@30', 'aac', ''),
             [lambda dv: dv.get('mime'), lambda dv: dv.get('mode'), lambda dv: dv.get('soundId'), lambda dv: dv.get('planError')])
    sink_row('K13', 'cast-model', 'a set named "Google Nest Hub" (a model of Cast\'s table, whose row is 1280x720) that says nothing of its pictures: '
             'the settled 1920x1080 at 30 with stereo AAC, and that it did not say is said; never the Cast row',
             ('1920x1080@30', 'aac', True, ''),
             [lambda dv: dv.get('mode'), lambda dv: dv.get('soundId'), lambda dv: any('which picture sizes' in s for s in dv.get('notSaid', [])),
              lambda dv: dv.get('generation') or ''])
    sink_row('K14', 'sink-dtcp', 'a Sink whose MPEG-TS entries are all DTCP link-protected: told as that, with the profile names', (True,),
             [lambda dv: 'only with DTCP link protection (DTCP_AVC_TS_HD_NA_ISO, DTCP_AVC_TS_HD_NA_T)' in (dv.get('planError') or '')])
    gz = records('gzip')
    gzs = devs.get(ID['gzip-soap'], {})
    soap_gz = next((r for r in gz if r.get('key') == 'gzip-soap'), {})
    row('Z1', 'a GetProtocolInfo answer sent compressed (gzip, about 20 KiB on the wire, 20 MiB once decoded): no compression was asked for '
        '(no Accept-Encoding), the answer is not decoded, the set is listed with that said, and its 700001 entries are never read',
        (True, None, True, False), (bool(gzs), soap_gz.get('accept_encoding'), 'compressed (Content-Encoding: gzip)' in (gzs.get('sinkError') or ''),
                                    bool(re.search(r'"Fixture gzip-soap" lists \d{5,} formats', dl))), start,
        json.dumps({'sinkError': gzs.get('sinkError'), 'fixture': soap_gz, 'daemon VmRSS, VmHWM KiB': memory()}))
    desc_gz = next((r for r in gz if r.get('key') == 'gzip-desc'), {})
    row('Z2', 'a description sent compressed (small on the wire, 1 MiB decoded): counted as decoded, refused over the 256 KiB cap, not listed',
        (False, True), (ID['gzip-desc'] in devs, (ID['gzip-desc'] + ' at 10.88.0.2 was not read: the description passed 256 KiB') in dl), start,
        json.dumps({'fixture': desc_gz}))
    entities_row()
    if ROWSET == 'c3':
        # continuation 3's new rows alone (a quicker run while they are made): the readers, the flood and the goodbyes
        reader_rows()
        late_rows()
        return verdict()

    stream_rows()

    # R1, R2: the sets that fetch
    start = now()
    for key in ('renderer-eu', 'renderer-tts'):
        throw(ID[key], 30)
    time.sleep(20)
    st = {k: status(ID[k]) for k in ('renderer-eu', 'renderer-tts')}
    for key in ('renderer-eu', 'renderer-tts'):
        stop(ID[key])
    time.sleep(4)
    http = {k: (records(f'{k}-http') or [{}])[-1] for k in ('renderer-eu', 'renderer-tts')}
    with open(os.path.join(ROWS_DIR, 'R-http.json'), 'w') as f:
        json.dump({'status': st, 'http': http}, f, indent=1)
    eu = http['renderer-eu']
    head_ok = bool(eu.get('head')) and eu['head']['head'][0].startswith('HTTP/1.1 200') and eu['head']['body_bytes'] == 0 and \
        any(h.lower().startswith('contentfeatures.dlna.org') for h in eu['head']['head'])
    range_ok = bool(eu.get('range')) and eu['range']['head'][0].startswith('HTTP/1.1 200') and eu['range']['body_bytes'] >= 65536 and \
        not any(h.lower().startswith('content-range') for h in eu['range']['head'])
    ok_eu = readback_ts('R1', os.path.join(FIX, 'renderer-eu-stream.ts'), '--fps', '25', '--min-seconds', '8', '--size', '1920x1080', '--sound', 'ac3-6')
    row('R1', 'a set listing AVC_TS_HD_50_AC3_ISO: HEAD answered 200 with the DLNA headers and no body; a Range answered 200 with the live stream '
        '(no Content-Range); the stream it fetched is 1920x1080, the 25 pictures a second asked within 5 % at both ends, with AC-3 5.1 (rows/R1-readback.txt, R-http.json)',
        ('throwing', True, True, True), (st['renderer-eu'].get('state'), head_ok, range_ok, ok_eu), start)
    ok_tts = readback_ts('R2', os.path.join(FIX, 'renderer-tts-stream.ts'), '--fps', '30', '--min-seconds', '8', '--size', '1920x1080', '--sound', 'aac-2')
    rb = open(os.path.join(ROWS_DIR, 'R2-readback.txt')).read() if os.path.exists(os.path.join(ROWS_DIR, 'R2-readback.txt')) else ''
    row('R2', 'a set listing only video/vnd.dlna.mpeg-tts (AVC_TS_HD_60_AAC_MULT5_T): the stream is the 192-byte form, 1920x1080, the 30 pictures a second asked within 5 % at both ends, '
        'stereo AAC (rows/R2-readback.txt)', ('throwing', True, True), (st['renderer-tts'].get('state'), '"packet_size": 192' in rb, ok_tts), start)

    # E1, E2, K2b: sentences of the control
    start = now()
    rc, said1 = throw(ID['stop-refuses'], 20)
    rc, said2 = throw(ID['unreachable'], 30)
    rc, said3 = throw(ID['sink-wildcard'], 20)
    d1, d2, d3 = (status(ID[k]).get('detail', '') for k in ('stop-refuses', 'unreachable', 'sink-wildcard'))
    row('E1', 'a set that refuses the first Stop with fault 501: the Throw does not start, and the set\'s own words are told',
        (True,), ('refused to stop what it was playing: Action Failed (UPnP error 501). The Throw has not started.' in d1,), start, d1)
    # the daemon's own words: "could not be reached" (the system's reason may follow, "Connection refused" for a closed port),
    # never the words it uses for a set's own refusal ("refused to ...", "refused the ...")
    row('E2', 'a set whose AVTransport cannot be reached: told as not reached, not as a refusal by the set', (True, False),
        ('could not be reached' in d2, 'refused to' in d2 or 'refused the' in d2), start, d2)
    row('K2b', 'the wildcard set refuses the stream with fault 714: its own words are told', (True,),
        ('refused the stream: Illegal MIME-type (UPnP error 714)' in d3,), start, d3)

    # E4 to E9: the other ways a Throw to a television fails, each with its own sentence (continuation 2, step 4); the
    # two that take long (never-fetches 20 s, closes 8 s of playing) run beside the others
    start = now()
    for key in ('never-fetches', 'closes'):
        run(CLI, 'throw', ID[key])
    t_bg = time.time()
    throw(ID['play-refuses'], 20)
    throw(ID['avt-silent'], 30)
    throw(ID['avt-garbage'], 20)
    throw(ID['chosen-mode'], 20)
    s4, s5, s6, s9 = (status(ID[k]) for k in ('play-refuses', 'avt-silent', 'avt-garbage', 'chosen-mode'))
    d4, d5, d6, d9 = (s.get('detail', '') for s in (s4, s5, s6, s9))
    row('E4', 'a set that refuses Play with fault 501: the Throw ends with its own words', ('failed', True),
        (s4.get('state'), 'refused to play the stream: Action Failed (UPnP error 501)' in d4), start, d4)
    row('E5', 'a set that never answers SetAVTransportURI: told as not answered within the 10 s total time, not as a refusal', ('failed', True, False),
        (s5.get('state'), 'did not answer the SetAVTransportURI request within 10 seconds' in d5, 'refused' in d5), start, d5)
    row('E6', 'a set that answers SetAVTransportURI with a body that is not SOAP: told as not answering as a television does', ('failed', True),
        (s6.get('state'), 'did not answer the SetAVTransportURI request as a television does' in d6), start, d6)
    row('E9', "a Throw to the set whose chosen mode (3840x2160 at 30) it does not list: refused with that said, the mode not replaced",
        ('failed', True, False), (s9.get('state'), '3840x2160' in d9, bool(records('chosen-mode-http'))), start, d9)
    wait_for(lambda: all(status(ID[k]).get('state') in ('failed', 'stopped') for k in ('never-fetches', 'closes')),
             max(5, 45 - (time.time() - t_bg)), 1)
    s7, s8 = status(ID['never-fetches']), status(ID['closes'])
    with open(os.path.join(ROWS_DIR, 'E4-E9-status.json'), 'w') as f:
        json.dump({k: status(ID[k]) for k in ('play-refuses', 'avt-silent', 'avt-garbage', 'never-fetches', 'closes', 'chosen-mode')}, f, indent=1)
    row('E7', 'a set that says OK and never fetches the stream: the Throw ends saying it did not fetch within 20 seconds', ('failed', True),
        (s7.get('state'), 'did not fetch the stream within 20 seconds' in s7.get('detail', '')), start, s7.get('detail', ''))
    row('E8', 'a set that plays and then says STOPPED by itself: the Throw ends saying the set closed it', ('stopped', True),
        (s8.get('state'), 'Fixture closes closed the Throw.' in daemon_log()), start, json.dumps(s8))

    # E3 and G1: sets that never play, and a set that stops answering, at the same time
    start = now()
    before = {k: devices().get(ID[k], {}).get('soundId') for k in ('never-plays', 'never-plays-sound')}
    for key in ('never-plays', 'never-plays-sound'):
        run(CLI, 'throw', ID[key])
    rc, said = throw(ID['gone'], 30)
    gname = f"Virtual-{ID['gone']}"
    had_screen = gname in screens()
    rc_s, sinks_before, _ = run('pw-cli', 'ls', 'Node')
    ctl('tv-stop-gone')
    t_stop = time.time()
    gone_end = wait_for(lambda: status(ID['gone']).get('state') in ('failed', 'stopped') and time.time(), 70, 1)
    gst = status(ID['gone'])
    time.sleep(2)
    screen_left = gname in screens()
    rc_s, sinks_after, _ = run('pw-cli', 'ls', 'Node')
    ctl('tv-cont-gone')
    row('G1', 'a set that stops answering during a Throw (its process stopped): after three unanswered polls the Throw ends saying the set no longer '
        'answers; its network screen and its "Throw: <set>" sound output are gone', ('failed', True, True, False, True),
        (gst.get('state'), 'no longer answers' in gst.get('detail', ''), had_screen, screen_left,
         'Fixture gone' in sinks_before and 'Fixture gone' not in sinks_after), start,
        f"ended {round(gone_end - t_stop, 1) if gone_end else None} s after the set stopped: {gst.get('detail', '')}")
    wait_for(lambda: all(status(ID[k]).get('state') in ('failed', 'stopped') for k in ('never-plays', 'never-plays-sound')), 75, 2)
    np1, np2 = status(ID['never-plays']), status(ID['never-plays-sound'])
    after = {k: devices().get(ID[k], {}).get('soundId') for k in ('never-plays', 'never-plays-sound')}
    with open(os.path.join(ROWS_DIR, 'E3-status.json'), 'w') as f:
        json.dump({'never-plays': np1, 'never-plays-sound': np2, 'sound before': before, 'sound after': after}, f, indent=1)
    row('E3', 'a set that never plays: its own sentence (did not start playing within 60 seconds, what it said), no "at 0.0 s"; the sound is '
        'recorded as failed only for the set whose words name it (AAC), so only its next sound changes',
        (True, False, True, True, True), ('did not start playing within 60 seconds' in np1.get('detail', ''), 'at 0.0 s' in np1.get('detail', ''),
                                          before['never-plays'] == after['never-plays'], before['never-plays-sound'] != after['never-plays-sound'],
                                          'did not start playing within 60 seconds' in np2.get('detail', '')), start,
        json.dumps({'detail': np1.get('detail'), 'detail-sound': np2.get('detail'), 'before': before, 'after': after}))

    reader_rows()
    late_rows()

    # W1, the last row: the network the set was found on goes down during a Throw (setup.sh sets pc0 down on ctl/net-down)
    start = now()
    eu = ID['renderer-eu']
    throw(eu, 30)
    st0 = status(eu)
    name = f'Virtual-{eu}'
    had_screen = name in screens()
    ctl('net-down')
    ended = wait_for(lambda: status(eu).get('state') in ('failed', 'stopped') or eu not in devices(), 20)
    time.sleep(2)
    stw = status(eu)
    dl = daemon_log()
    row('W1', 'the network the set was found on goes down during a Throw (pc0 set down): the Throw ends saying so, and its network screen goes',
        ('throwing', True, True, True, False), (st0.get('state'), had_screen, bool(ended),
                                               'on which Fixture renderer-eu was found went down' in dl or 'went down' in stw.get('detail', ''),
                                               name in screens()), start, stw.get('detail', '') or dl[-300:])

    return verdict()


def late_rows():
    """X1, L1, B1..B3: the flood, the full list, the goodbyes (late: the flood fills the 64 places)."""
    # X1: a thousand announcements
    start = now()
    ctl('flood')
    time.sleep(25)
    devs, err, took = listing()
    ctl('flood-counts')
    time.sleep(1)
    counts = next((r['flood_counts'] for r in reversed(records('commands')) if 'flood_counts' in r), {})
    flood_listed = sum(1 for d in devs.values() if d.get('name', '').startswith('Flood '))
    found = devices().get(RENDERER_ID)
    row('X1', 'a thousand announcements of distinct renderers: at most 64 sets listed or read in all, at most 64 descriptions fetched, the list '
        'answers within 3 s, and gmediarender, listed before, is still listed',
        (True, True, True, True), (len(devs) <= 64, counts.get('desc', 10 ** 6) <= 64, took < 3, bool(found)), start,
        json.dumps({'listed': len(devs), 'flood listed': flood_listed, 'fixture counts': counts, 'list took s': round(took, 2)}))
    row('L1', 'the list full (64) and more announced: the daemon says that more televisions were announced than are listed (continuation 3, '
        'settled 4; the command line prints what the device data carries)', (True,),
        ('More televisions were announced on the network than are listed here.' in err,), start, err.strip()[:300])
    # B1, B2: goodbyes during a Throw to gmediarender
    start = now()
    rc, said = throw(RENDERER_ID)
    time.sleep(4)
    ctl('byebye-foreign')
    time.sleep(8)
    st1 = status(RENDERER_ID)
    row('B1', 'a goodbye for gmediarender sent from another address (10.88.0.4) during a Throw: ignored and logged; the Throw goes on',
        ('throwing', True), (st1.get('state'), 'ignored a goodbye for Software TV sent from 10.88.0.4' in daemon_log()), start)
    # B2: a goodbye from gmediarender's own address while it still answers: anyone on the network can send one (SSDP has no
    # sender check), so the set is asked at once and the Throw goes on (continuation 3, settled 3)
    start = now()
    ctl('byebye-own')
    time.sleep(12)
    st2 = status(RENDERER_ID)
    row('B2', "a goodbye from gmediarender's own address while it still answers (a forged one): the set is asked at once, it answers, the "
        'goodbye is logged and ignored, and the Throw goes on', ('throwing', True, True),
        (st2.get('state'), 'a goodbye for "Software TV" while it is thrown to: asked whether it is there' in daemon_log(),
         'a goodbye for "Software TV" was heard, but it still answers' in daemon_log()), start, st2.get('detail', ''))
    # B3: a true goodbye: gmediarender stopped (SIGSTOP), then the goodbye from its address: the poll gets no answer, the Throw ends
    start = now()
    ctl('tv-stop-gmr')
    time.sleep(1)
    ctl('byebye-own-2')
    ended = wait_for(lambda: status(RENDERER_ID).get('state') in ('failed', 'stopped', 'idle', None) and time.time(), 30)
    st3 = status(RENDERER_ID)
    ctl('tv-cont-gmr')
    row('B3', "a true goodbye (gmediarender stopped, then its goodbye): the set does not answer the poll sent at once, and the Throw ends saying "
        'it said goodbye and did not answer', ('failed', True),
        (st3.get('state'), 'said goodbye on the network and did not answer when asked' in st3.get('detail', '')), start, st3.get('detail', ''))
    stop(RENDERER_ID)



def unreadable_row():
    """U1: the daemon runs with KWin's output device registry hidden (scripts/hide-registry.c preloaded by session.sh):
    the screen's 3D format cannot be known, so a Throw to a television does not start as if it were 2D."""
    start = now()
    throw(RENDERER_ID, 30)
    st = status(RENDERER_ID)
    dl = daemon_log()
    with open(os.path.join(ROWS_DIR, 'U1-status.json'), 'w') as f:
        json.dump(st, f, indent=1)
    row('U1', "KWin's output device registry hidden from the daemon: the Throw to a television does not start as if the screen were 2D; "
        'it says the format cannot be read and why', (True, 'failed', True, True),
        ('hide-registry: hid the global kde_output_device_registry_v2' in dl, st.get('state'), 'cannot be read' in st.get('detail', ''),
         'does not offer its output device registry' in st.get('detail', '')), start, st.get('detail', ''))
    stop(RENDERER_ID)


def openh264_rows():
    """M2, M3: libopenh264 writes no frame packing SEI; a television switches to 3D only by it, so a 3D screen is not thrown
    to it flat: the Throw ends (M2) or does not start (M3), saying why and what the person can do."""
    name = f'Virtual-{RENDERER_ID}'
    start = now()
    throw(RENDERER_ID)
    wait_for(lambda: status(RENDERER_ID).get('state') == 'throwing', 30)
    wait_for(lambda: name in screens(), 10)
    run('kscreen-doctor', f'output.{name}.swapEyes.disable')
    set_stereo(name, 0)
    time.sleep(3)
    st0 = status(RENDERER_ID)
    switched, t0, t1 = set_stereo(name, 1)
    ended = wait_for(lambda: status(RENDERER_ID).get('state') in ('failed', 'stopped'), 15)
    st1 = status(RENDERER_ID)
    row('M2', 'libopenh264, which writes no mark: side by side set while throwing ends the Throw, saying the encoder cannot write the 3D mark',
        ('throwing', True, True, 'failed', True, True, False), (st0.get('state'), switched, bool(ended), st1.get('state'),
                                                                'cannot write the 3D mark of side by side' in st1.get('detail', ''),
                                                                'The Throw has ended' in st1.get('detail', ''),
                                                                'Display Settings' in st1.get('detail', '')), start, st1.get('detail', ''))
    start = now()
    asked = daemon_log().count('asking "Software TV" to play')
    throw(RENDERER_ID, 20)
    st2 = status(RENDERER_ID)
    asked_after = daemon_log().count('asking "Software TV" to play')
    row('M3', 'the next Throw to the same set, whose screen KWin keeps in side by side: it does not start and says why, before the set is '
        'asked to play anything; it advises nothing the person cannot do (finding 4: no Display Settings step)',
        ('failed', True, True, 0, False), (st2.get('state'), 'cannot write the 3D mark' in st2.get('detail', ''),
                                           'The Throw has not started' in st2.get('detail', ''), asked_after - asked,
                                           'Display Settings' in st2.get('detail', '')), start,
        st2.get('detail', ''))
    # finding 4, a fact for the report (not a row): can the person set this network screen to 2D once the Throw is refused?
    time.sleep(2)
    rc, out, err = run('kscreen-doctor', '-o')
    listed = name in screens()
    log(f"F4 FACT: after M3, kscreen-doctor (the backend Display Settings uses) lists the network screen {name}: {listed}; "
        f"outputs listed: {sorted(screens())}")
    with open(os.path.join(ROWS_DIR, 'F4-kscreen-doctor.txt'), 'w') as f:
        f.write(out + err)
    stop(RENDERER_ID)


def cast_row():
    """C1 (ROWSET cast, continuation 3, settled 7): the Cast route keeps its published stream in this package. A Cast Throw to the
    package's own fake Cast device (tests/fake-cast-device.py, setup.sh), its screen set to side by side as a person sets it: the
    stream the device fetched carries no frame packing mark (read by readback.py from the capture, remuxed to MPEG-TS by FFmpeg's
    copy, the bitstream unchanged)."""
    start = now()
    cid = '5d7a9c4e81ab4c3d9e2f000000000881'
    found = wait_for(lambda: devices().get(cid), 40)
    name = f'Virtual-{cid}'
    throw(cid, 40)
    wait_for(lambda: name in screens(), 10)
    client = EyesClient(name)
    switched, _, _ = set_stereo(name, 1)
    time.sleep(25)
    st = status(cid)
    stop(cid)
    client.close()
    time.sleep(4)
    caps = sorted(f for f in os.listdir(os.path.join(OUT, 'cast')) if f.startswith('capture-'))
    ok = False
    if caps:
        ts = os.path.join(ROWS_DIR, 'C1.ts')
        rc, o, e = run('ffmpeg', '-y', '-v', 'error', '-i', os.path.join(OUT, 'cast', caps[-1]), '-map', '0:v', '-c', 'copy', '-f', 'mpegts', ts,
                       timeout=120)
        log(f'C1: {caps[-1]} remuxed to MPEG-TS: rc {rc} {e.strip()[:200]}')
        ok = readback_ts('C1', ts, '--expect-no-sei')
    row('C1', "a Cast Throw (the package's fake Cast device) whose screen is set to side by side: the stream it fetched carries no frame packing "
        'mark, as the Cast route published it (settled 7: no mark for Cast until its own row proves it)', (True, True, 'throwing', True, True),
        (bool(found), switched, st.get('state'), bool(caps), ok), start, json.dumps({'captures': caps, 'status': st})[:400])


def sound_row():
    """U2 (ROWSET sound, continuation 3): "nothing upmixed", measured. A Throw to the set whose Sink names AC-3 (renderer-eu,
    AVC_TS_HD_50_AC3_ISO: AC-3 5.1); a stereo tone, 1 kHz on the left and 1.5 kHz on the right, played by pw-play into the
    Throw's sound output; the AC-3 the set fetched, decoded by FFmpeg, each channel's level read by its astats filter. The
    front pair carries the tone; the centre, the LFE and the side or rear pair must be silent."""
    start = now()
    key = 'renderer-eu'
    tone = os.path.join(ROWS_DIR, 'tone.wav')
    run('ffmpeg', '-y', '-v', 'error', '-f', 'lavfi', '-i', 'sine=frequency=1000:duration=20', '-f', 'lavfi', '-i', 'sine=frequency=1500:duration=20',
        '-filter_complex', '[0][1]join=inputs=2:channel_layout=stereo', '-ar', '48000', tone, timeout=60)
    # the fixture's sets are read after gmediarender (this row set starts right after D1): the set is waited for, then thrown to
    wait_for(lambda: devices().get(ID[key]), 40)
    throw(ID[key], 30)
    wait_for(lambda: status(ID[key]).get('state') == 'throwing', 20)
    st0 = status(ID[key])
    sink = st0.get('sink') or ''
    player = subprocess.Popen(['pw-play', '--target', sink, '--channel-map', 'FL,FR', tone], stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True)
    time.sleep(18)
    rc_n, nodes, _ = run('pw-cli', 'ls', 'Node')
    stop(ID[key])
    try:
        player.wait(10)
    except subprocess.TimeoutExpired:
        player.kill()
    time.sleep(3)
    ts = os.path.join(FIX, f'{key}-stream.ts')
    rc_p, layout, _ = run('ffprobe', '-v', 'error', '-select_streams', 'a', '-show_entries', 'stream=codec_name,channels,channel_layout', '-of', 'csv=p=0', ts)
    rc, o, e = run('ffmpeg', '-v', 'info', '-i', ts, '-map', '0:a', '-af', 'astats=measure_overall=none:measure_perchannel=RMS_level+Peak_level',
                   '-f', 'null', '-', timeout=120)
    levels = {}
    ch = None
    for line in e.splitlines():
        m = re.search(r'Channel: (\d+)', line)
        if m:
            ch = int(m.group(1))
            continue
        m = re.search(r'(RMS level|Peak level) dB: (\S+)', line)
        if m and ch is not None:
            v = m.group(2)
            levels.setdefault(ch, {})[m.group(1)] = float('-inf') if v in ('-inf', 'inf') and v.startswith('-') else float(v)
    with open(os.path.join(ROWS_DIR, 'U2-levels.json'), 'w') as f:
        json.dump({'status': st0, 'layout': layout.strip(), 'levels dB by channel (1 = first)': {str(k): v for k, v in levels.items()},
                   'pw-play': (player.stderr.read() if player.stderr else '')[-400:]}, f, indent=1)
    def rms(c):
        return levels.get(c, {}).get('RMS level', float('nan'))
    def peak(c):
        return levels.get(c, {}).get('Peak level', float('nan'))
    front = rms(1) > -40 and rms(2) > -40
    rest = all(peak(c) < -90 for c in (3, 4, 5, 6))
    row('U2', 'a stereo tone played into the Throw\'s sound output of a set that gets AC-3 5.1: the front pair carries it, the centre, the LFE '
        'and the other pair are silent (nothing upmixed; each channel of the decoded AC-3 read by FFmpeg\'s astats)',
        ('throwing', 'ac3,6', True, True), (st0.get('state'), ','.join(layout.strip().split(',')[:2]), front, rest), start,
        json.dumps({k: levels[k] for k in sorted(levels)})[:500])


def remakefail_row():
    """F1 (ROWSET remakefail, NVENC): the encoder KPipeWire remakes once the card's conversion settles cannot be made (its open fails
    on purpose: scripts/fail-open.c, consumed by the next video encoder open once ctl/fail-next-video-open exists): the Throw is told
    and ends, and nothing waits for pictures from a null encoder (continuation 3, settled 9)."""
    start = now()
    name = f'Virtual-{RENDERER_ID}'
    throw(RENDERER_ID)
    st0 = status(RENDERER_ID)
    # the remake comes with a new frame after the card's conversion settles (10 to 35 s on an empty compile cache): a
    # client draws, so frames come (a still screen sends none, and the remake waited for ever in the first try)
    wait_for(lambda: name in screens(), 10)
    client = EyesClient(name)
    ctl('fail-next-video-open')
    ended = wait_for(lambda: status(RENDERER_ID).get('state') in ('failed', 'stopped') and time.time(), 75, 1)
    client.close()
    st = status(RENDERER_ID)
    dl = daemon_log()
    alive = memory()[0] > 0
    row('F1', "the encoder remade when the card's conversion settles cannot be made (its open fails on purpose): the Throw ends saying the "
        'picture could not be encoded, and the daemon lives on', ('throwing', True, 'failed', True, True),
        (st0.get('state'), 'fail-open: the open of the video encoder h264_nvenc fails on purpose' in dl, st.get('state'),
         'could not be encoded: Could not remake the video encoder' in st.get('detail', ''), alive), start, st.get('detail', ''))
    stop(RENDERER_ID)


def reader_rows():
    """P1, P2 (continuation 3, settled 2): a reader that stops reading never makes the daemon keep the stream. Both Throws carry the
    noise client, so the stream has a bitrate that fills buffers in seconds."""
    # P1: paused on the television, then playing again
    start = now()
    key = 'pausing'
    name = f'Virtual-{ID[key]}'
    throw(ID[key], 30)
    wait_for(lambda: name in screens(), 10)
    client = EyesClient(name, noise=True)
    time.sleep(6)
    mem0 = memory()
    t_pause = time.time()
    ctl('pause-pausing')
    seen = wait_for(lambda: devices().get(ID[key], {}).get('pausedOnTelevision') and time.time(), 12, 0.5)
    view = devices().get(ID[key], {})
    time.sleep(20)
    mem1 = memory()
    ctl('resume-pausing')
    resumed = wait_for(lambda: devices().get(ID[key], {}).get('pausedOnTelevision') is False and time.time(), 12, 0.5)
    time.sleep(8)
    st = status(ID[key])
    stop(ID[key])
    client.close()
    time.sleep(2)
    readback('P1', stream_port(-1, 'Fixture pausing'), '--fps', '25')
    pics = []
    try:
        pics = [json.loads(l) for l in open(os.path.join(ROWS_DIR, 'P1', 'pictures.jsonl')) if l.strip()]
    except OSError:
        pass
    burst, idr_at, gap = None, None, None
    if len(pics) > 2:
        gap, at = max((b['t'] - a['t'], i + 1) for i, (a, b) in enumerate(zip(pics, pics[1:])))
        after = pics[at:]
        burst = sum(1 for q in after if q['t'] <= after[0]['t'] + 1.0)
        idr_at = next((k for k, q in enumerate(after) if q['idr']), None)
    dl = daemon_log()
    grew = (mem1[0] - mem0[0]) if mem0[0] > 0 and mem1[0] > 0 else None
    held = [int(x) for x in re.findall(r'the most the stream server held for a reader in this Throw: (\d+) bytes', dl)]
    with open(os.path.join(ROWS_DIR, 'P1-measured.json'), 'w') as f:
        json.dump({'paused seen after s': round(seen - t_pause, 1) if seen else None, 'device data while paused': view, 'memory before, after the pause (KiB, RSS and HWM)': [mem0, mem1],
                   'longest arrival gap s': gap, 'pictures in the second after the gap': burst, 'first IDR after the gap (index)': idr_at,
                   'status at the end': st}, f, indent=1)
    row('P1', 'paused on the television (PAUSED_PLAYBACK) for 20 s, then playing: the device data says paused and the Throw stays; nothing is '
        'queued meanwhile (the stream server held at most 4 MiB for the reader, its log says; the daemon grew by less than 16 MiB); at PLAYING '
        'the stream goes on live from the next key frame (at most 90 pictures come in the first second after the pause, an IDR among the '
        'first 60), and the Throw goes on',
        (True, 'throwing', True, True, True, True, True, True, 'throwing'),
        (bool(seen), view.get('state'), 'the stream waits' in dl, bool(held) and held[-1] <= 4 * 1024 * 1024, grew is not None and grew < 16 * 1024,
         bool(resumed), burst is not None and burst <= 90, idr_at is not None and idr_at <= 60, st.get('state')), start,
        json.dumps({'held bytes': held[-1] if held else None, 'grew KiB': grew, 'burst': burst, 'first IDR at': idr_at, 'gap s': gap}))
    # P2: a reader that fetches and never reads again, while the set says PLAYING
    start = now()
    key = 'never-reads'
    name = f'Virtual-{ID[key]}'
    throw(ID[key], 30)
    wait_for(lambda: name in screens(), 10)
    client = EyesClient(name, noise=True)
    mem0 = memory()
    t_reads = time.time()
    ended = wait_for(lambda: status(ID[key]).get('state') in ('failed', 'stopped') and time.time(), 90, 1)
    mem1 = memory()
    st = status(ID[key])
    stop(ID[key])
    client.close()
    time.sleep(2)
    held = [int(x) for x in re.findall(r'the most the stream server held for a reader in this Throw: (\d+) bytes', daemon_log())]
    grew = (mem1[0] - mem0[0]) if mem0[0] > 0 and mem1[0] > 0 else None
    row('P2', 'a set that fetches the stream, says PLAYING and never reads again: the daemon holds at most 4 MiB for it, then the Throw ends '
        'saying the set stopped taking the stream', ('failed', 'Fixture never-reads stopped taking the stream. The Throw to it has ended.', True, True),
        (st.get('state'), st.get('detail'), bool(held) and held[-1] <= 4 * 1024 * 1024, grew is not None and grew < 16 * 1024), start,
        json.dumps({'held bytes (last Throw)': held[-1] if held else None, 'grew KiB': grew, 'ended after s': round(ended - t_reads, 1) if ended else None}))


def entities_row():
    """E10 (continuation 3, finding 14): nested internal entities (nine levels of ten, 10^9 copies of "ha") in a description's
    friendlyName and in GetProtocolInfo's Sink: what libxml2 and GUPnP do, and that the daemon stays bounded and answers."""
    start = now()
    devs, err, took = listing()
    dl = daemon_log()
    ed = devs.get(ID['entities-desc'], {})
    es = devs.get(ID['entities-soap'], {})
    facts = {'entities-desc listed': bool(ed), 'its name length': len(ed.get('name', '')), 'entities-soap listed': bool(es),
             'its Sink entries': len(es.get('sink', [])), 'its sinkError': es.get('sinkError'), 'memory KiB (RSS, HWM)': memory(),
             'list took s': round(took, 2),
             'log lines': [l for l in dl.splitlines() if ID['entities-desc'] in l or ID['entities-soap'] in l or 'entities' in l][:12]}
    with open(os.path.join(ROWS_DIR, 'E10-facts.json'), 'w') as f:
        json.dump(facts, f, indent=1)
    # judged by what an expansion would inflate (a name, a Sink) and by the list's answer; the daemon's memory is kept as a
    # fact only: an absolute ceiling measured the encoder's libraries (NVENC's CUDA: 701 MB at the highest before any
    # stream, run f2-g-nvenc), not the entities
    row('E10', 'nested internal entities in a description and in a GetProtocolInfo answer: nothing is expanded (no name or Sink of more '
        'than 64 KiB) and the list answers within 3 s; the daemon alive', (True, True, True),
        (len(ed.get('name', '')) <= 65536 and sum(len(s) for s in es.get('sink', [])) <= 65536, took < 3, memory()[0] > 0), start,
        json.dumps(facts)[:600])


def verdict():
    passed = sum(1 for _, ok in results if ok)
    failed = [r for r, ok in results if not ok]
    log(f"VERDICT: {'PASS' if not failed else 'FAIL'} ({passed} of {len(results)} rows pass{'; failing: ' + ', '.join(failed) if failed else ''})")
    if ROWS in ('red', 'nomark'):
        log(f'RED RUN ({ROWS}): {len(failed)} of {len(results)} rows fail')
    return 0 if not failed else 1


if __name__ == '__main__':
    sys.exit(main())
