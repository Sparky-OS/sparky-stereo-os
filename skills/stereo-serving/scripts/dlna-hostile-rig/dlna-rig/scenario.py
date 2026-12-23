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
  Continuation 4: Z1 asks with Accept-Encoding: identity; K15 the combinations one entry holds and the default said; K16 a
      mode and a sound from two entries; E9 word for word; E10 a memory ceiling per encoder; P1 the first key frame after
      the pause is a new picture (the frame counter); P2 ends after 8 s of nothing taken; P3 a slow but honest set goes on;
      P4 the 192-byte form's arrival stamps across a pause; A1 one bound and at most four connections per Throw; L2 the
      list has room again; B4 a flood of goodbyes; B5 a goodbye before the stream starts; M2 (openh264) the running warning
      and its way back; the page (ROWSET page)
  Continuation 8: F5 (ROWSET rotate) the network screen turned and turned back while the Throw runs; F6 (ROWSET rotatefail)
      the encoder rebuilt for the turned screen cannot be made
  Continuation 9: E11..E13 (ROWSET encoder) the encoder that made the stream, read from its bytes, is the one named by the
      state, the device's data and the page; N1 (ROWSET words) a name holding "%1"; V1..V3 the Cast plan's refusal and the
      codec list's sentence; W5 a header write that fails is not told as our refusal
  Continuation 12: DE1..DE6 (ROWSET german) the installed service in a German session: a translated refusal is told in German,
      one whose translation is owed in English (which of the two is read from the installed catalogue)

Usage: scenario.py OUT_DIR CLI red|green|nomark|red2|red3|swapred
       (env ENCODER, NET, ROWSET all|n0|stream|unreadable|openh264|remakefail|rotate|rotatefail|encoder|german|midencoder|screengone|words|cast|sound|c3|c4|page|nosearch, RIG_COMMIT)
"""
import calendar
import gettext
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
# CONVERSION=processor (run.sh): NVENC's pictures converted on the processor, so nothing is remade and a size change
# rebuilds the process's first NVENC session (F5, F6)
CONVERSION = os.environ.get('CONVERSION', '')
# what the stream rows expect of the card's conversion: a row passes on that verdict alone (readback.py --expect), and says it in its claim.
# No row here plants a refusal of the card; one that does passes '--expect', 'REFUSED' to readback() itself, and says so
MAY_BE_NVENC = ENCODER == 'auto' or 'nvenc' in ENCODER
EXPECT = 'PROCESSOR' if MAY_BE_NVENC and CONVERSION == 'processor' else ''
CARD_CLAIM = (f"nothing is expected of the card's conversion: {ENCODER} is no NVENC encoder" if not MAY_BE_NVENC
              else "the card's conversion is switched off (CONVERSION=processor), so the row expects THE PROCESSOR ASKED FOR" if EXPECT
              else "the row expects READY of the card's conversion" + (', where the daemon names an NVENC encoder' if ENCODER == 'auto' else ''))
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
        'gzip-soap', 'gzip-desc', 'pausing', 'never-reads', 'two-profiles', 'cast-model', 'sink-dtcp', 'entities-desc', 'entities-soap',
        # continuation 4
        'slow-reads', 'many-conns', 'pausing-tts', 'bye-early', 'bye-flood', 'split-chosen', 'wildcard-sd',
        # continuation 9
        'named']
ID = dict(zip(KEYS, fixture_uuid(*KEYS)))


def now():
    return time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime())


def log(text):
    line = f'{now()} {text}'
    print(line, flush=True)
    with open(os.path.join(OUT, 'scenario.log'), 'a') as f:
        f.write(line + '\n')


def row(rid, claim, expected, measured, start, evidence=''):
    if rid.startswith('S'):
        with open(os.path.join(OUT, rid+'.cpu.stat'),'w') as f:
            f.write(open('/sys/fs/cgroup/cpu.stat').read())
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
    if '--fps' in expect:
        expect += ('--remakes', os.path.join(OUT, 'throwd.log'))  # the one long step a stream may have is named by the daemon's log
        if ENCODER != 'auto':
            expect += ('--encoder', ENCODER)  # what session.sh told KPipeWire to use; the daemon's log names what it used
        if EXPECT and '--expect' not in expect:
            expect += ('--expect', EXPECT)
    rc, out, err = run('python3', '-I', '/scripts/readback.py', os.path.join(OUT, 'pc0.pcap'), str(port), os.path.join(ROWS_DIR, name), *expect,
                       timeout=180)
    with open(path, 'w') as f:
        f.write(out + err)
    log(f'readback {name} (port {port}): rc {rc}; ' + ' | '.join(l for l in out.splitlines() if l.startswith(('FAIL', 'VERDICT', 'switch')) or 'one remake: ' in l or "the card's" in l or 'the encoder is the one asked for' in l))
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

    def __init__(self, output, noise=False, counter=False):
        self.output = output
        self.log = open(os.path.join(ROWS_DIR, f'eyes-client-{int(time.time() * 1000)}.log'), 'w')
        self.p = subprocess.Popen([EYES, '--output', output] + (['--noise'] if noise else []) + (['--counter'] if counter else []),
                                  stdout=self.log, stderr=subprocess.STDOUT)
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


def dbus_call(method, *args):
    """A method of the daemon, as the page calls it: busctl on the session bus, the answer's JSON text."""
    rc, out, err = run('busctl', '--user', '--json=short', 'call', 'org.sparky.Throw', '/org/sparky/Throw', 'org.sparky.Throw', method,
                       's' * len(args), *args)
    try:
        return json.loads(json.loads(out)['data'][0])
    except (ValueError, KeyError, IndexError, TypeError):
        return {'busctl': rc, 'out': out.strip()[:300], 'err': err.strip()[:300]}


def held_bytes(text=None):
    """The most the stream server held for a Throw's readers, from the daemon's own end-of-Throw line (continuation 4: the Throw's
    total; continuation 3's build said it per reader)."""
    return [int(x) for x in re.findall(r'the most the stream server held for (?:this Throw\'s readers|a reader in this Throw): (\d+) bytes',
                                       text if text is not None else daemon_log())]


def counters(ts):
    """Every decoded picture of a stream: its frame counter (the eyes client's --counter blocks, read from the decoded top band of
    the left eye) and whether it is a key frame, in decoding order."""
    rc, out, err = run('ffprobe', '-v', 'error', '-select_streams', 'v', '-show_entries', 'frame=key_frame', '-of', 'csv=p=0', ts, timeout=240)
    keys = [l.strip().split(',')[0] == '1' for l in out.splitlines() if l.strip()]
    # every decoded picture once, in order (-fps_mode passthrough: without it FFmpeg's rawvideo output repeated pictures to a
    # constant rate, 466 for 457, and the key flags fell out of step)
    p = subprocess.run(['ffmpeg', '-v', 'quiet', '-i', ts, '-map', '0:v', '-fps_mode', 'passthrough', '-vf',
                        'crop=iw:ih/8:0:ih/24,scale=16:1:flags=area,format=gray', '-f', 'rawvideo', '-'], capture_output=True, timeout=240)
    raw = p.stdout
    values = []
    for i in range(len(raw) // 16):
        bits = raw[i * 16:(i + 1) * 16]
        values.append(sum((1 << (15 - k)) for k, b in enumerate(bits) if b >= 128))
    return [{'counter': v, 'key': k} for v, k in zip(values, keys)], len(values), len(keys)


def client_clock(log_path):
    """The eyes client's own record: (counter, wall clock) every 30 frames."""
    out = []
    try:
        for line in open(log_path):
            m = re.match(r'counter (\d+) at ([\d.]+)', line)
            if m:
                out.append((int(m.group(1)), float(m.group(2))))
    except OSError:
        pass
    return out


def ats_steps(path):
    """The 192-byte form: each packet's 30-bit arrival time stamp (27 MHz), the largest step between packets in seconds."""
    try:
        data = open(path, 'rb').read()
    except OSError:
        return None, 0
    n = len(data) // 192
    prev, largest = None, 0
    for i in range(n):
        ats = int.from_bytes(data[i * 192:i * 192 + 4], 'big') & 0x3fffffff
        if data[i * 192 + 4] != 0x47:
            return None, i
        if prev is not None:
            largest = max(largest, ((ats - prev) & 0x3fffffff) / 27e6)
        prev = ats
    return largest, n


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
        'the 30 pictures a second asked within 5 % at both ends (the mean, shortest and longest step reported), no frame packing SEI; the decoded picture is the left eye (red) (rows/S1-*); ' + CARD_CLAIM,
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
        'of the switch and no later key frame is unmarked; the decoded halves are the left eye then the right (red, blue) (rows/S2-*); ' + CARD_CLAIM,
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
        "first), and the decoded halves are exchanged: frame 0 holds the right eye (blue, red) (rows/S3-*); " + CARD_CLAIM,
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
        'switch; the decoded top half is the left eye (red, blue) (rows/S4-*); ' + CARD_CLAIM, (0, True, True, ['red', 'blue']), (rc, switched, ok, labels), start)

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
        'from it on; the decoded picture is one eye (red) (rows/S5-*); ' + CARD_CLAIM, (0, True, True, ['red']), (rc, switched, ok, labels), start)


def recovery_rows():
    import signal
    first, second, third = ID['renderer-eu'], ID['two-profiles'], ID['cast-model']
    page = Page()
    try:
        if not wait_for(lambda: {first, second, third} <= devices().keys(), 35):
            row('D0', 'recovery sets listed', True, False, now())
            return
        start = now()
        owner = daemon_pid()
        # Warm up the connection, so even the old daemon can submit a
        # request while the rig compositor is stopped.
        throw(first, 15)
        if ROWSET == "noanswer":
            kwin = int(open(os.path.join(OUT, 'kwin.pid')).read())
            os.kill(kwin, signal.SIGSTOP)
            try:
                run(CLI, 'throw', second, timeout=3)
                timed = wait_for(lambda: status(second).get('state') == 'failed', 8, .2)
                detail = status(second).get('detail', '')
                row('D2a', 'no reply within five seconds ends the wait', (True, True),
                    (bool(timed), 'within 5 seconds' in detail), start, detail)
            finally:
                os.kill(kwin, signal.SIGCONT)
            stop(second)
            stop(first)
            return
        time.sleep(1)
        start = now()
        before = screens()
        ctl('fail-dispatch')
        run(CLI, 'throw', second)
        ids = [first, second]
        wait_for(lambda: all(status(i).get('state') == 'failed' for i in ids), 6, .2)
        details = [status(i) for i in ids]
        phrase = 'lost its connection to the desktop'
        row('D2b', 'both the live Throw and the pending one report the lost connection',
            (True, True, True), ('Virtual-' + first in before, 'fixture: fatal dispatch' in daemon_log(),
             all(d.get('state') == 'failed' and phrase in d.get('detail', '') for d in details)), start, json.dumps(details))
        shown = [page.wait_text(d['detail'], 5) if phrase in d.get('detail', '') else False for d in details]
        row('D2c', 'both messages are on the page', [True, True], shown, start, page.capture('D2c-connection'))
        remaining = screens()
        row('D2d', 'the original desktop remains alone after the failure',
            ['Virtual-0'], sorted(remaining), start)
        rc, _ = throw(RENDERER_ID, 12)
        row('D2e', 'a fresh Throw in the same daemon plays again', (0, True, True),
            (rc, owner == daemon_pid(), 'Virtual-' + RENDERER_ID in screens()), start)
        stop(RENDERER_ID)
        for i in ids:
            stop(i)
    finally:
        page.close()


def overlap_rows():
    """Repeat E4 to E8. Also issue E6 and Stop back to back to exercise
    the same ordering even when the set's STOPPED poll arrives late."""
    from gi.repository import Gio, GLib
    bus = Gio.bus_get_sync(Gio.BusType.SESSION)

    def call(action, key):
        reply = bus.call_sync('org.sparky.Throw', '/org/sparky/Throw', 'org.sparky.Throw',
                              action, GLib.Variant('(s)', (ID[key],)), GLib.VariantType.new('(s)'),
                              Gio.DBusCallFlags.NONE, 5000, None)
        return reply.unpack()[0]

    def dead():
        return 'the Wayland connection ended' in daemon_log()

    keys = ('never-fetches', 'closes', 'play-refuses', 'avt-silent', 'avt-garbage')
    if not wait_for(lambda: set(map(ID.get, keys)) <= devices().keys(), 35):
        row('W0', 'all overlap fixtures found', True, False, now())
        return
    for n in range(30):
        start = now()
        log(f'overlap {n+1} load {os.getloadavg()}')
        previous = len(records('avt-garbage-soap'))
        if n == 0:
            for key in keys[:2]:
                run(CLI, 'throw', ID[key])
            for key in keys[2:]:
                throw(ID[key], 20)
                if dead():
                    break
        else:
            # The ordinary E8 answers STOPPED at a poll after eight seconds.
            # Stop it explicitly here so the end lands just after the E6 request.
            if call('Throw', 'closes') or not wait_for(
                    lambda: dead() or status(ID['closes']).get('state') == 'throwing', 8, .1):
                row(f'W{n+1:02}', 'E8 started', True, False, start)
                return
            if not dead():
                log(f"E6 Throw: {call('Throw', 'avt-garbage')!r} E8 Stop: {call('Stop', 'closes')!r}")
        wait_for(lambda: dead() or status(ID['avt-garbage']).get('state') == 'failed', 5, .1)
        s = status(ID['avt-garbage'])
        row(f'W{n+1:02}', 'E6 reaches the television and ends on its malformed answer, connection alive',
            (True, False), ('avt-garbage' in s.get('detail', '') and s.get('state') == 'failed'
                            and len(records('avt-garbage-soap')) > previous, dead()), start, json.dumps(s))
        if dead():
            log(f'outputs after failure: {list(screens())}')
            throw(ID['play-refuses'], 4)
            log(f"later E4 status: {status(ID['play-refuses'])}")
            return
        if n == 0:
            for key in keys[:2]:
                stop(ID[key])


def main():
    log(f"{os.environ.get('RIG_COMMIT', '')}")
    log(f'rows {ROWS}, rowset {ROWSET}, network {NET}, encoder {ENCODER}, with {CLI}')
    if ROWSET == 'page':
        page_rows()
        return verdict()
    if ROWSET == 'nosearch':
        nosearch_rows()
        return verdict()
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
    if ROWSET.startswith(('refuse-', 'write-')):
        fault_row()
        return verdict()
    if ROWSET in ('nodesktop', 'missingdisplay', 'x11'):
        start = now()
        throw(RENDERER_ID, 15)
        st = status(RENDERER_ID)
        expected = ('Throw could not connect to a Wayland display. Sign in to Plasma (Wayland) and try again.' if ROWSET != 'missingdisplay'
                    else 'Throw could not connect to the desktop. Try again.')
        row({'nodesktop':'D3','missingdisplay':'D4','x11':'D5'}[ROWSET], 'tell the desktop connection failure directly',
            ('failed', f'The Throw to Software TV could not start. {expected}'), (st.get('state'), st.get('detail')), start)
        return verdict()
    if ROWSET == 'replace':
        time.sleep(8)
        replacement_row()
        return verdict()
    if ROWSET in ('recovery', 'noanswer'):
        recovery_rows()
        return verdict()
    if ROWSET == 'overlap':
        overlap_rows()
        return verdict()
    if ROWSET == 'server':
        time.sleep(10)
        server_rows()
        return verdict()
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
    if ROWSET == 'words':
        words_rows()
        return verdict()
    if ROWSET == 'german':
        german_rows()
        return verdict()
    if ROWSET == 'encoder':
        encoder_rows()
        return verdict()
    if ROWSET == 'screengone':
        screengone_row()
        return verdict()
    if ROWSET == 'newlogin':
        newlogin_rows()
        return verdict()
    if ROWSET == 'midencoder':
        midencoder_row()
        return verdict()
    if ROWSET == 'rotate':
        rotate_row()
        return verdict()
    if ROWSET == 'rotatefail':
        rotatefail_row()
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
         any('said nothing about its formats, so it gets 1920x1080@30 with stereo AAC sound' in s for s in said), True,
         'lists 337 formats' in dl and 'the first 256' not in dl, len(d.get('sink', []))), start)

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
        'not thrown to', (True, True, True), (bool(bs), '256 KiB' in (bs.get('sinkError') or ''), 'this computer’s limit of 256 KiB' in bs.get('planError', '')), start,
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
           'Open Details and select Use H.264.')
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
             [lambda dv: dv.get('mode'), lambda dv: dv.get('soundId'),
              lambda dv: 'Fixture cast-model said nothing about its formats, so it gets 1920x1080@30 with stereo AAC sound.' in dv.get('notSaid', []),
              lambda dv: dv.get('generation') or ''])
    sink_row('K14', 'sink-dtcp', 'a Sink whose MPEG-TS entries are all DTCP link-protected: told as that, with the profile names', (True,),
             [lambda dv: 'only with DTCP link protection (DTCP_AVC_TS_HD_NA_ISO, DTCP_AVC_TS_HD_NA_T)' in (dv.get('planError') or '')])
    # continuation 4, settled 5: the combinations one entry holds, the default said, and a choice no entry holds refused
    k15_split = ('Fixture two-profiles takes Dolby Digital (AC-3), 5.1 sound only with 1920x1080@25, 1280x720@50. Automatic takes the largest '
                 'picture at the highest rate first, 1920x1080@30 with AAC sound; choose Dolby Digital (AC-3), 5.1 under Sound format to have it.')
    k15_combos = [['1920x1080@30', 'aac'], ['1920x1080@25', 'ac3-5.1'], ['1280x720@60', 'aac'], ['1280x720@50', 'ac3-5.1']]
    sink_row('K15', 'two-profiles', 'the page is given the modes and sounds one entry holds together (AAC with the 60 Hz modes, AC-3 5.1 with '
             'the 50 Hz ones), and the default and the way to the other combination are said, word for word', (k15_combos, [k15_split]),
             [lambda dv: [[c.get('mode'), c.get('sound')] for c in dv.get('combinations', [])], lambda dv: dv.get('split')])
    k16 = ('The Throw to Fixture split-chosen cannot start as chosen: Fixture split-chosen does not take 1920x1080@30 together with Dolby Digital '
           '(AC-3), 5.1 sound. Choose another mode or sound on its page.')
    sink_row('K16', 'split-chosen', 'a mode (1920x1080 at 30) and a sound (AC-3 5.1) the set lists only in two different entries: refused '
             'in a sentence that says so, word for word, never "does not list" the sound (finding F)', (k16,), [lambda dv: dv.get('planError')])
    sink_row('K17', 'wildcard-sd', 'the only named H.264 mode wins over a wildcard even when it comes second',
             ('720x576@25', 'aac', ''), [lambda dv: dv.get('mode'), lambda dv: dv.get('soundId'), lambda dv: dv.get('planError')])
    gz = records('gzip')
    gzs = devs.get(ID['gzip-soap'], {})
    soap_gz = next((r for r in gz if r.get('key') == 'gzip-soap'), {})
    z1 = 'Fixture gzip-soap answered in a compressed form this computer did not ask for and does not read, so the formats it plays are not known.'
    row('Z1', 'a GetProtocolInfo answer sent compressed although no coding was asked for (gzip, about 50 KiB on the wire, 20 MiB once decoded): '
        'the request said Accept-Encoding: identity (RFC 9110 12.5.3), the answer is not decoded, its 700001 entries are never read, and the '
        'set is listed with a sentence that does not blame it, word for word',
        (True, 'identity', z1, False), (bool(gzs), soap_gz.get('accept_encoding'), gzs.get('planError'),
                                        bool(re.search(r'"Fixture gzip-soap" lists \d{5,} formats', dl))), start,
        json.dumps({'sinkError': gzs.get('sinkError'), 'fixture': soap_gz, 'daemon VmRSS, VmHWM KiB': memory()}))
    desc_gz = next((r for r in gz if r.get('key') == 'gzip-desc'), {})
    row('Z2', 'a description sent compressed (small on the wire, 1 MiB decoded): counted as decoded, refused over the 256 KiB cap, not listed',
        (False, True), (ID['gzip-desc'] in devs, (ID['gzip-desc'] + ' at 10.88.0.2 was not read: the description passed 256 KiB') in dl), start,
        json.dumps({'fixture': desc_gz}))
    entities_row()
    if ROWSET in ('c3', 'c4'):
        # the newer rows alone (a quicker run while they are made): the readers, the flood and the goodbyes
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
        (True,), ('refused to stop what it was playing: Action Failed (error 501). The Throw has not started.' in d1,), start, d1)
    # the daemon's own words: "could not be reached" (the system's reason may follow, "Connection refused" for a closed port),
    # never the words it uses for a set's own refusal ("refused to ...", "refused the ...")
    row('E2', 'a set whose AVTransport cannot be reached: told as not reached, not as a refusal by the set', (True, False),
        ('could not be reached' in d2, 'refused to' in d2 or 'refused the' in d2), start, d2)
    row('K2b', 'the wildcard set refuses the stream with fault 714: its own words are told', (True,),
        ('refused the stream: Illegal MIME-type (error 714)' in d3,), start, d3)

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
        (s4.get('state'), 'refused to play the stream: Action Failed (error 501)' in d4), start, d4)
    row('E5', 'a set that never answers SetAVTransportURI: told as not answered within the 10 s total time, not as a refusal', ('failed', True, False),
        (s5.get('state'), 'did not answer within 10 seconds' in d5, 'refused' in d5), start, d5)
    row('E6', 'a set that answers SetAVTransportURI with a body that is not SOAP: told as not answering as a television does', ('failed', True),
        (s6.get('state'), 'could not use the reply from' in d6 and ': the reply was not in the expected format.' in d6), start, d6)
    row('E9', "a Throw to the set whose chosen mode (3840x2160 at 30) it does not list: refused in the whole sentence, word for word, the mode "
        'not replaced, nothing fetched', ('failed', k9, False), (s9.get('state'), d9, bool(records('chosen-mode-http'))), start, d9)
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
        (True, False, True, True, True), ('did not start playing within 60 seconds' in np1.get('detail', '') and 'TRANSITIONING' not in np1.get('detail', ''), 'at 0.0 s' in np1.get('detail', ''),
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
    # L1 is read while the list is full: a hostile set's refused description frees a place now and then, and a list with room
    # no longer says that more were announced (continuation 4, finding Q), so the line is looked for at each listing. The
    # daemon counts the sets it is still reading as well as those listed, so the list a look shows can hold fewer than 64
    # while it is full
    said_full, seen = False, []
    for _ in range(40):
        time.sleep(0.6)
        d_, e_, _ = listing()
        seen.append(len(d_))
        if 'More televisions were announced on the network than are listed here.' in e_:
            said_full = True
            break
    time.sleep(max(0, 25 - 0.6 * len(seen)))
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
        'settled 4; the command line prints what the device data carries), while the list is full', (True,), (said_full,), start,
        json.dumps({'listed at each look': seen, 'stderr at the end': err.strip()[:200]}))
    # L2 (continuation 4, finding Q): the flooded renderers say goodbye, the list has room again, and the line goes
    start = now()
    ctl('flood-bye')
    time.sleep(4)
    devs2, err2, _ = listing()
    row('L2', 'the flooded renderers say goodbye from their own address: the list has room again, and the line that more were announced '
        'than are listed is gone (before, it stayed for the max-age announced, 30 min)', (True, False),
        (len(devs2) < 64, 'More televisions were announced' in err2), start, json.dumps({'listed': len(devs2), 'stderr': err2.strip()[:200]}))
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
        (st2.get('state'), 'a goodbye for Software TV while a Throw to it runs: it is asked whether it is there' in daemon_log(),
         'a goodbye for Software TV was received, and 0 more while it was asked, but it answered (PLAYING): ignored' in daemon_log()), start,
        st2.get('detail', ''))
    # B3: a true goodbye: gmediarender stopped (SIGSTOP), then the goodbye from its address: the poll gets no answer, the Throw ends
    start = now()
    ctl('tv-stop-gmr')
    time.sleep(1)
    ctl('byebye-own-2')
    ended = wait_for(lambda: status(RENDERER_ID).get('state') in ('failed', 'stopped', 'idle', None) and time.time(), 30)
    st3 = status(RENDERER_ID)
    ctl('tv-cont-gmr')
    row('B3', "a true goodbye (gmediarender stopped, then its goodbye): the set does not answer the poll sent at once, and the Throw ends saying "
        'what was received and that the set did not answer, never that it said goodbye (continuation 4, finding D), word for word', ('failed',
        'Software TV did not answer after a goodbye for it was received on the network. The Throw to it has ended.'),
        (st3.get('state'), st3.get('detail', '')), start, st3.get('detail', ''))
    stop(RENDERER_ID)
    # B4 (continuation 4, finding C): a thousand goodbyes for a set at once, from its own address, while a Throw to it runs: one
    # question at a time, the rest counted; the log stays within its per-kind budget; the Throw goes on
    start = now()
    key = 'bye-flood'
    throw(ID[key], 30)
    wait_for(lambda: status(ID[key]).get('state') == 'throwing', 20)
    lines0 = daemon_log().count('a goodbye for Fixture bye-flood')
    t0 = time.time()
    ctl(f'byeflood-{key}')
    time.sleep(8)
    st4 = status(ID[key])
    asked = [r for r in records('requests') if r.get('key') == key and r.get('action') == 'GetTransportInfo' and t0 <= r.get('t', 0) <= t0 + 8]
    dl4 = daemon_log()
    lines = dl4.count('a goodbye for Fixture bye-flood') - lines0
    heard = dl4.count('a goodbye for Fixture bye-flood while a Throw to it runs')
    stop(ID[key])
    # how many of the thousand datagrams the daemon's socket took depends on its load; the budget's end is said when the
    # heard kind reached its 256 lines
    row('B4', 'a thousand goodbyes for a set at once from its own address while a Throw to it runs: the set is asked one question at a time '
        '(at most 100 GetTransportInfo in 8 s, the regular polls included), the log of them stays within its budget (256 lines a kind, two '
        'kinds: heard and answered; the end of the budget said when the heard kind reached it), and the Throw goes on', ('throwing', True, True, True),
        (st4.get('state'), len(asked) <= 100, lines <= 2 * 257, heard < 256 or 'further refusals of this kind are not logged: "heldbye"' in dl4), start,
        json.dumps({'GetTransportInfo in 8 s': len(asked), 'log lines': lines, 'heard lines': heard, 'state': st4.get('state'), 'detail': st4.get('detail')}))
    # B5 (continuation 4, finding D): a goodbye while the Throw is being made, before its stream starts: confirmed the same way. The
    # window is about a tenth of a second (the Throw's start to its stream server's), so the goodbye is sent as soon as the daemon
    # logs the start, and the row reads the order from the clocks: the fixture's send time against the stream server's start
    start = now()
    key = 'bye-early'
    attempts = []
    st5, ok_order = {}, False
    for attempt in range(4):
        offset = len(daemon_log())
        p = subprocess.Popen([CLI, 'throw', ID[key]], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        wait_for(lambda: '"Fixture bye-early" -> "starting"' in daemon_log()[offset:], 10, 0.005)
        ctl(f'byebye-key-{attempt}-{key}')
        p.wait(30)
        wait_for(lambda: status(ID[key]).get('state') in ('throwing', 'failed', 'stopped'), 30)
        time.sleep(3)
        st5 = status(ID[key])
        sent = next((r.get('at') for r in records('commands') if r.get('command') == f'byebye-key-{attempt}-{key}'), None)
        m = re.search(r'(\S+)Z org.sparky.throw: streaming .* serving on', daemon_log()[offset:])
        serving = None
        if m:
            serving = calendar.timegm(time.strptime(m.group(1)[:19], '%Y-%m-%dT%H:%M:%S')) + float(m.group(1)[19:] or 0)
        attempts.append({'sent': sent, 'stream server at': serving, 'state': st5.get('state'), 'detail': st5.get('detail')})
        stop(ID[key])
        time.sleep(2)
        if sent is not None and serving is not None and sent < serving:
            ok_order = True
            break
        if st5.get('state') != 'throwing':
            break
    row('B5', 'a goodbye for a set while the Throw to it is being made, before its stream starts (the order read from the clocks): it is '
        'asked, it answers, the goodbye is ignored, and the Throw starts', (True, 'throwing'), (ok_order, st5.get('state')), start,
        json.dumps({'attempts': attempts})[:600])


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
         'does not provide screen information to Throw' in st.get('detail', '')), start, st.get('detail', ''))
    stop(RENDERER_ID)


def openh264_rows():
    """M2, M3: libopenh264 writes no frame packing SEI; a television switches to 3D only by it. Side by side set while the Throw runs:
    the Throw goes on, flat, and warns at once that KWin keeps the format and the next Throw will be refused until the screen is set
    back to 2D, which it can be while this Throw runs (continuation 4, settled 6; M2b sets it back). The next Throw to a set whose
    screen KWin keeps in side by side does not start (M3)."""
    name = f'Virtual-{RENDERER_ID}'
    start = now()
    throw(RENDERER_ID)
    wait_for(lambda: status(RENDERER_ID).get('state') == 'throwing', 30)
    wait_for(lambda: name in screens(), 10)
    run('kscreen-doctor', f'output.{name}.swapEyes.disable')
    set_stereo(name, 0)
    time.sleep(3)
    st0 = status(RENDERER_ID)
    t_from = time.time()
    switched, t0, t1 = set_stereo(name, 1)
    time.sleep(6)
    st1 = status(RENDERER_ID)
    listed = name in screens()
    m2 = ("This computer’s H.264 encoder cannot write the 3D mark for the format of the screen for Software TV: side by side, left eye first. "
          "Both eyes appear in one 2D picture. Open Display Settings now and set this screen to 2D before stopping. "
          "Otherwise the next Throw to Software TV cannot start.")
    row('M2', 'libopenh264, which writes no mark: side by side set while throwing: the Throw goes on and warns at once, word for word, that '
        'the television shows the screen flat and that the next Throw will be refused until the screen is set back to 2D, which Display '
        'Settings can do while this Throw runs (the network screen is listed there)', ('throwing', True, 'throwing', m2, True),
        (st0.get('state'), switched, st1.get('state'), st1.get('warning'), listed), start, json.dumps(st1)[:500])
    # M2b: set back to 2D while the Throw runs: the warning goes, the Throw goes on
    start = now()
    back, tb, _ = set_stereo(name, 0)
    time.sleep(4)
    st2 = status(RENDERER_ID)
    row('M2b', 'the screen set back to 2D in Display Settings while the Throw runs: the warning goes and the Throw goes on',
        (True, 'throwing', ''), (back, st2.get('state'), st2.get('warning')), start, json.dumps(st2)[:300])
    # side by side again, then the Throw stopped: KWin keeps side by side for the next one
    set_stereo(name, 1)
    time.sleep(3)
    stop(RENDERER_ID)
    time.sleep(3)
    ok = readback('M2', stream_port(-1), '--from', f'{t_from:.3f}', '--expect-no-sei')
    log(f'M2 stream from the first switch on: no frame packing SEI: {ok}')
    start = now()
    m3 = ("This computer’s H.264 encoder cannot write the 3D mark for the format saved for Software TV: side by side, left eye first. "
          "Both eyes would appear in one 2D picture. The Throw has not started.")
    asked = daemon_log().count('asking "Software TV" to play')
    throw(RENDERER_ID, 20)
    st3 = status(RENDERER_ID)
    asked_after = daemon_log().count('asking "Software TV" to play')
    row('M3', 'the next Throw to the same set, whose screen KWin keeps in side by side: it does not start and says why, word for word, before the set is '
        'asked to play anything; it advises nothing the person cannot do (no Display Settings step); the stream of the Throw before carried '
        'no mark from the first switch on', ('failed', m3, 0, True), (st3.get('state'), st3.get('detail'), asked_after - asked, ok), start,
        json.dumps(st3)[:500])
    row('M4', 'the saved format refusal names no internal desktop or media library',
        (True, []), ('H.264 encoder' in st3.get('detail',''), [word for word in ('FFmpeg', 'KWin', 'libx264', 'h264_vaapi', 'h264_nvenc', 'libopenh264') if word in st3.get('detail', '') + st1.get('warning','')]), start, st3.get('detail', ''))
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


# what the person reads when the running picture's encoder ends: a sentence of the Throw, with none of KPipeWire's words in it
NoLongerEncoded = f'This computer could no longer encode the picture for {RENDERER_NAME}. The Throw to it has ended. Try again.'


def words_rows():
    """ROWSET words (continuation 9): a television's name is never a format string; a Cast plan that cannot be met says so whole, on
    the list and at the Throw; the codec list says why a codec cannot be encoded; an answer the socket did not take is not told as
    a refusal of ours."""
    start = now()
    wait_for(lambda: devices().get(ID['named']), 30)
    throw(ID['named'], 20)
    st = wait_for(lambda: (lambda s: s if s.get('state') == 'failed' else None)(status(ID['named'])), 20) or status(ID['named'])
    row('N1', 'a television named "TV %1 %2 100%" that does not answer: its name stays as its owner typed it, the seconds stand in their place',
        ('TV %1 %2 100%', 'TV %1 %2 100% did not answer within 10 seconds. Check the television and try again.'),
        (devices().get(ID['named'], {}).get('name'), st.get('detail')), start, st.get('said', ''))
    start = now()
    cid = '5d7a9c4e81ab4c3d9e2f000000000881'
    found = wait_for(lambda: devices().get(cid), 40)
    dbus_call('SetChoice', cid, 'av1', '')
    whole = 'The Throw to Cast fixture cannot start as chosen: this computer has no AV1 encoder a Throw can use. Choose another codec or mode on its page.'
    d = devices().get(cid, {})
    missing = {c.get('codec'): c.get('missing') for c in d.get('codecs', []) if not c.get('available')}
    row('V1', 'a Cast device kept with AV1: its entry says whole why the Throw cannot start and what to do', (True, whole),
        (bool(found), d.get('planError')), start, json.dumps(d)[:600])
    row('V2', 'the codec list of that device says why each codec it takes cannot be encoded here',
        {'av1': 'this computer has no AV1 encoder a Throw can use', 'vp9': 'the VP9 encoder on this computer gives no picture for a live screen'},
        missing, start)
    throw(cid, 10)
    row('V3', 'the refused Throw says the same sentence', ('failed', whole), (status(cid).get('state'), status(cid).get('detail')), start)
    start = now()
    key = 'renderer-eu'
    wait_for(lambda: devices().get(ID[key]), 25)
    ctl('header')
    throw(ID[key], 30)
    armed = wait_for(lambda: "fault: the answer's header" in daemon_log(), 20)
    line = 'could not answer a request for the stream: its connection is gone'
    logged = wait_for(lambda: line in daemon_log(), 5)
    time.sleep(10)
    st = status(ID[key])
    said = st.get('detail', '') + st.get('warning', '')
    row('W5', 'the socket does not take the answer to a request for the stream: logged as a connection that is gone, nothing is told as a '
        "refusal of ours, and the television's next request plays the Throw", (True, True, 'throwing', False),
        (bool(armed), bool(logged), st.get('state'), 'could not answer a request' in said), start,
        json.dumps([st, [r.get('method', r) for r in records(key + '-http')][-4:]])[:600])
    stop(ID[key])


def installed_words(language, context, sentence, *values):
    """(the sentence as the installed catalogue gives it with its values, whether it has a translation there)"""
    path = f'/usr/share/locale/{language}/LC_MESSAGES/sparky-stereo-throw.mo'
    with open(path, 'rb') as f:
        words = gettext.GNUTranslations(f).pgettext(context, sentence)
    whole = re.sub(r'%(\d)', lambda m: values[int(m[1]) - 1], words)
    return whole, words != sentence


def german_rows():
    """ROWSET german (continuation 12): the installed service, started by the session bus in a session whose language is German
    (LANG=de_DE.UTF-8, LANGUAGE=de). A Cast device kept with AV1, which no computer encodes for a Throw: the refusal is German
    where a person reads it (the notification, the command's output, the settings page). A television kept with HEVC: what is
    expected is read from the installed catalogue, German where the sentence has a translation and English only where it has
    none, and the row says which; so an English sentence shown for an entry that has its German is red."""
    start = now()
    pid = daemon_pid()
    env = dict(e.split(b'=', 1) for e in open(f'/proc/{pid}/environ', 'rb').read().split(b'\0') if b'=' in e)
    exe = os.readlink(f'/proc/{pid}/exe')
    row('DE1', 'the service is the installed program, started by the session bus, with the session\'s language and nothing preloaded',
        ('/usr/lib/x86_64-linux-gnu/libexec/sparky-stereo-throwd', 'de_DE.UTF-8', 'de', None, None),
        (exe, env.get(b'LANG', b'').decode(), env.get(b'LANGUAGE', b'').decode(), env.get(b'LD_PRELOAD'), env.get(b'KPIPEWIRE_FORCE_ENCODER')),
        start, f'pid {pid}, parent {open(f"/proc/{pid}/stat").read().split()[3]}')

    def told():
        try:
            return [json.loads(line) for line in open(os.path.join(OUT, 'notifications.jsonl'), encoding='utf-8')]
        except OSError:
            return []

    german = ('Der Throw zu Cast fixture kann nicht wie gewählt starten: dieser Rechner hat keinen AV1-Encoder, den ein Throw nutzen kann. '
              'Wählen Sie auf seiner Seite einen anderen Codec oder Modus.')
    start = now()
    cid = '5d7a9c4e81ab4c3d9e2f000000000881'
    found = wait_for(lambda: devices().get(cid), 40)
    rc, _, e = run(CLI, 'choose', cid, 'av1')
    log(f'choose av1: rc {rc} {e.strip()}')
    rc, words = throw(cid, 20)
    row('DE2', "the Throw to a Cast device kept with AV1 is refused, and the command's output says why in German", (True, True, True),
        (bool(found), rc != 0, german in words), start, words)
    said = wait_for(lambda: [n for n in told() if german in n['body']], 10)
    row('DE3', 'the notification says the same sentence', True, bool(said), start, json.dumps(told(), ensure_ascii=False))
    start = now()
    due, translated = installed_words('de', "@info a Throw cannot start as chosen; %1 the television's name, %2 a codec",
                                      'The Throw to %1 cannot start as chosen: a television is thrown to in H.264 only, not in %2. Open Details and select '
                                      'Use H.264.', 'Fixture chosen-codec', 'HEVC')
    which = 'the German of the installed catalogue' if translated else 'English, since the installed catalogue has no German for it'
    log(f'DE4 and DE6 expect {which}: {due}')
    tv = wait_for(lambda: devices().get(ID['chosen-codec']), 40)
    rc, words = throw(ID['chosen-codec'], 20)
    row('DE4', 'the Throw to a television kept with HEVC is refused, and its sentence is told as the catalogue has it: ' + which, (True, True, True),
        (bool(tv), rc != 0, due in words), start, words)
    page = Page()
    start = now()
    shown = page.wait_text(german, 30)
    row('DE5', 'the settings page shows the German sentence on the line of the Cast device', True, shown, start, page.capture('DE5-german') or '')
    row('DE6', "the page shows the television's sentence as the catalogue has it: " + which, True, page.has(due), start)
    page.close()


def encoder_rows():
    """ROWSET encoder (continuation 9): the encoder that makes the picture is named truthfully in the daemon's state, in the device's
    entry and on its page. The truth is read from the stream the television fetched: x264 writes its name into the first picture
    (an SEI message, "x264 - core"), NVENC does not. The Throw is left running: session.sh stops the daemon during it."""
    page = Page()
    start = now()
    before = len(re.findall('to play', daemon_log()))
    throw(RENDERER_ID)
    name = f'Virtual-{RENDERER_ID}'
    wait_for(lambda: name in screens(), 10)
    client = EyesClient(name)
    time.sleep(12)
    st = status(RENDERER_ID)
    d = devices().get(RENDERER_ID, {})
    page.device(RENDERER_NAME)
    readback('E11', stream_port(-1), '--expect-no-sei')
    ts = [os.path.join(r, f) for r, _, fs in os.walk(os.path.join(ROWS_DIR, 'E11')) for f in fs if f.endswith('.ts')]
    data = open(ts[0], 'rb').read() if ts else b''
    truth = 'none' if not data else 'libx264' if b'x264 - core' in data else 'h264_nvenc'
    expected = 'libx264' if os.environ.get('SMALL_FAILS') or ENCODER == 'libx264' else 'h264_nvenc'
    row('E11', "the stream the television fetched was made by the encoder this run is about (read from the stream's own bytes)", expected, truth, start,
        f'{len(data)} bytes, {before} Throws before')
    row('E12', "the daemon's state and the device's entry name the encoder that made that stream", ('throwing', truth, truth),
        (st.get('state'), st.get('encoder'), d.get('encoder')), start)
    words = f'The processor ({truth})' if truth.startswith('lib') else f'The graphics card ({truth})'
    shown = page.wait_text(words, 10)
    row('E13', f"the device's page names it: {words}", True, shown, start, page.capture('E13-encoder') or '')
    client.close()
    page.close()


def newlogin_rows():
    """NL1 to NL3 (ROWSET newlogin): the act that the refusal advises, done as a person does it. The service starts on a computer where
    no H.264 encoder is found (scripts/fail-open.c while ctl/hide-h264 exists); the encoder arrives while the service runs, as with an
    installed update; then the service is started again, as a new login starts it."""
    want = ('The Throw to Software TV cannot start: no H.264 encoder was found on this computer, and a television is sent H.264 only. '
            'Install system updates, log out and log in again, then try again. If the problem continues, report it to Sparky Stereo OS.')
    marker = os.path.join(OUT, 'ctl', 'hide-h264')

    def found():
        """what a program started now finds: the same preload and marker as the daemon's, asked for libx264"""
        rc, out, err = run('env', f'LD_PRELOAD={OUT}/fail-open.so', f'HIDE_H264_MARKER={marker}', 'python3', '-I', '-c',
                           'import ctypes; f = ctypes.CDLL(None).avcodec_find_encoder_by_name; f.restype = ctypes.c_void_p; print(bool(f(b"libx264")))')
        return out.strip()

    def tried():
        before = daemon_log().count('asking "Software TV" to play')
        rc, words = throw(RENDERER_ID, 40)
        st = status(RENDERER_ID)
        return rc, words, st, daemon_log().count('asking "Software TV" to play') - before

    start = now()
    pid = daemon_pid()
    here = found()
    entry = devices().get(RENDERER_ID, {}).get('planError')
    rc, words, st, asked = tried()
    row('NL1', 'no H.264 encoder when the service starts: the television is listed with the whole sentence, the Throw is refused with it and the '
        'television is asked nothing', ('False', want, True, True, 0), (here, entry, rc != 0, want in words, asked), start, json.dumps([rc, words, st])[:700])
    start = now()
    os.unlink(marker)
    here = found()
    rc, words, st, asked = tried()
    row('NL2', 'the encoder arrives while the service runs (a program started now finds it): the same service still refuses, with the same sentence, '
        'which is why the sentence says to log out', ('True', True, True, True, 0), (here, daemon_pid() == pid, rc != 0, want in words, asked), start,
        json.dumps([rc, words, st])[:700])
    start = now()
    new = restart_daemon('NL3a')
    wait_for(lambda: devices().get(RENDERER_ID), 60, 1)
    entry = devices().get(RENDERER_ID, {}).get('planError')
    rc, words, st, asked = tried()
    row('NL3', 'the service started again, as a new login starts it: the television is listed without the sentence and the Throw starts',
        (True, '', 0, 'throwing', 1), (new != pid, entry, rc, st.get('state'), asked), start, json.dumps([rc, words, st])[:700])
    stop(RENDERER_ID)


def midencoder_row():
    """E14 (ROWSET midencoder; continuation 10): the video filter of a running Throw fails once (scripts/fail-open.c, consumed by the
    next picture taken from it once ctl/fail-next-filter exists), so KPipeWire goes on with the next encoder of its order,
    libx264, which NVENC's failure leaves: from then on the daemon's state, the device's entry and its page name libx264."""
    page = Page()
    start = now()
    throw(RENDERER_ID)
    name = f'Virtual-{RENDERER_ID}'
    wait_for(lambda: name in screens(), 10)
    client = EyesClient(name)
    first = wait_for(lambda: status(RENDERER_ID).get('encoder'), 20)
    # after the remake of the settled conversion, so the filter that fails is the one that stays
    remade = ENCODER == 'libx264' or CONVERSION == 'processor' or bool(wait_for(lambda: 'remaking the encoder' in daemon_log(), 75, 1))
    time.sleep(3)
    page.device(RENDERER_NAME)
    before = page.wait_text(f'The graphics card ({first})', 10)
    ctl('fail-next-filter')
    time.sleep(8)
    st = status(RENDERER_ID)
    d = devices().get(RENDERER_ID, {})
    made = 'the video filter graph fails on purpose' in daemon_log()
    row('E14', "the encoder changes in the middle of a Throw (NVENC's filter fails once on purpose): the Throw goes on, and the daemon's state and the "
        "device's entry name the encoder in use from then on", ('h264_nvenc', True, True, 'throwing', 'libx264', 'libx264'),
        (first, remade, made, st.get('state'), st.get('encoder'), d.get('encoder')), start, st.get('detail', ''))
    row('E15', "the device's open page named the graphics card's encoder before and names the processor's after", (True, True),
        (bool(before), page.wait_text('The processor (libx264)', 10)), start, page.capture('E15-encoder') or '')
    client.close()
    page.close()
    stop(RENDERER_ID)


def screengone_row():
    """E16, E17 (ROWSET screengone; continuation 10): the network screen's stream goes while the Throw runs. E16: its PipeWire node is
    destroyed, so KPipeWire's word (its stream ended) comes before KWin's (the screen was closed). E17: the person turns the
    screen off, and KWin's word came first in every run seen. Both times the person is told of the screen, not of an encoder."""
    for row_id, how in (('E16', 'node destroyed'), ('E17', 'screen turned off')):
        start = now()
        throw(RENDERER_ID)
        name = f'Virtual-{RENDERER_ID}'
        wait_for(lambda: name in screens(), 10)
        client = EyesClient(name)
        playing = wait_for(lambda: status(RENDERER_ID).get('state') == 'throwing', 30)
        time.sleep(3)
        node = re.findall(r'network screen created, node (\d+)', daemon_log())[-1]
        t = time.time()
        rc, o, e = run('pw-cli', 'destroy', node) if row_id == 'E16' else run('kscreen-doctor', f'output.{name}.disable')
        log(f'{how}: rc {rc} {o.strip()[:120]} {e.strip()[:120]}')
        wait_for(lambda: status(RENDERER_ID).get('state') in ('failed', 'stopped'), 20, 0.2)
        took = round(time.time() - t, 2)
        st = status(RENDERER_ID)
        row(row_id, f"the network screen of a running Throw goes ({how}): the Throw ends within 10 s, and what is told is the closed screen, not "
            "an encoder", (True, 'stopped', 'network-screen-closed', True), (bool(playing), st.get('state'), st.get('detail'), took < 10), start, f'after {took} s')
        client.close()
        time.sleep(2)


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
        'picture can no longer be encoded, in a whole sentence of its own, and the daemon lives on', ('throwing', True, 'failed', True, True),
        (st0.get('state'), re.search(r'fail-open: the open of the video encoder h264_nvenc at \d+x\d+ fails on purpose', dl) is not None, st.get('state'),
         st.get('detail') == NoLongerEncoded, alive), start, st.get('detail', ''))
    stop(RENDERER_ID)


def turn_moment():
    """When F5 and F6 turn the screen: with NVENC 3 s after the remake of the settled conversion (the remake has closed the
    process's first NVENC session alone, so the turn rebuilds a later one); with CONVERSION=processor 5 s after the
    network screen appeared, nothing remade, so the turn rebuilds the process's first NVENC session (the order NVIDIA's
    driver faults on when the old session is closed after the new one opened). Returns (the order held, its words)."""
    if ENCODER == 'h264_nvenc' and CONVERSION == 'processor':
        time.sleep(5)
        return 'remaking the encoder' not in daemon_log(), "5 s in, NVENC on the processor's conversion, nothing remade"
    remade = ENCODER != 'h264_nvenc' or bool(wait_for(lambda: 'remaking the encoder' in daemon_log(), 75, 1))
    time.sleep(3)
    return remade, '3 s after the remake with NVENC'


def rotate_row():
    """F5 (ROWSET rotate; continuation 8, settled 2): the network screen is turned and turned back while the Throw runs, as
    Display Settings turns a screen (the network screen offers one mode, so a turn is the change of size a person can make
    there): each turn changes the size of the stream KWin gives, and KPipeWire rebuilds the encoder for it
    (reconfigureStream). With NVENC the turn comes 3 s after the remake of the settled conversion. The Throw goes on, or
    ends saying why; the daemon lives."""
    start = now()
    name = f'Virtual-{RENDERER_ID}'
    throw(RENDERER_ID)
    st0 = status(RENDERER_ID)
    wait_for(lambda: name in screens(), 10)
    client = EyesClient(name)
    remade, when = turn_moment()
    turns = []
    for value in ('left', 'none'):
        t = time.time()
        rc, o, e = run('kscreen-doctor', f'output.{name}.rotation.{value}')
        log(f'kscreen-doctor {name} rotation {value}: rc {rc} {e.strip()[:160]}; issued {t:.3f}')
        time.sleep(8)
        turns.append([value, rc, status(RENDERER_ID).get('state'), memory()[0] > 0])
    client.close()
    dl = daemon_log()
    sizes = [line[:200] for line in dl.splitlines() if 'Source size changed' in line]
    st = status(RENDERER_ID)
    alive = memory()[0] > 0
    went_on = st.get('state') == 'throwing'
    told = st.get('state') in ('failed', 'stopped') and bool(st.get('detail') or st.get('said'))
    row('F5', f'the network screen turned and turned back while the Throw runs ({when}): the stream changes '
        'size twice, the Throw goes on or ends saying why, and the daemon lives',
        ('throwing', True, 2, True, True), (st0.get('state'), remade, len(sizes), alive, went_on or told), start,
        json.dumps({'turns': turns, 'sizes': sizes, 'state': st.get('state'), 'detail': st.get('detail', ''), 'said': st.get('said', '')}))
    stop(RENDERER_ID)


def rotatefail_row():
    """F6 (ROWSET rotatefail; continuation 8, settled 2): the encoder KPipeWire rebuilds for the turned network screen cannot be
    made (its open fails on purpose: scripts/fail-open.c, consumed by the next video encoder open once ctl/fail-next-video-open
    exists, set after the remake of the settled conversion with NVENC): the Throw is told and ends, as F1 for the remake, and
    the daemon lives; nothing waits for pictures from an encoder that is not there."""
    start = now()
    name = f'Virtual-{RENDERER_ID}'
    throw(RENDERER_ID)
    st0 = status(RENDERER_ID)
    wait_for(lambda: name in screens(), 10)
    client = EyesClient(name)
    remade, when = turn_moment()
    ctl('fail-next-video-open')
    t = time.time()
    rc, o, e = run('kscreen-doctor', f'output.{name}.rotation.left')
    log(f'kscreen-doctor {name} rotation left: rc {rc} {e.strip()[:160]}; issued {t:.3f}')
    ended = wait_for(lambda: status(RENDERER_ID).get('state') in ('failed', 'stopped') and time.time(), 45, 1)
    client.close()
    st = status(RENDERER_ID)
    dl = daemon_log()
    alive = memory()[0] > 0
    row('F6', f"the encoder rebuilt for the turned network screen ({when}) cannot be made (its open fails on purpose): the Throw "
        'ends saying the picture can no longer be encoded, in a whole sentence of its own, and the daemon lives on', ('throwing', True, True, 'failed', True, True),
        (st0.get('state'), remade, 'fail-open: the open of the video encoder' in dl and 'fails on purpose' in dl, st.get('state'),
         st.get('detail') == NoLongerEncoded, alive), start,
        json.dumps({'ended after turn (s)': round(ended - t, 2) if ended else None, 'state': st.get('state'), 'detail': st.get('detail', ''),
                    'size lines': [line[:200] for line in dl.splitlines() if 'Source size changed' in line or 'Failed to' in line]}))
    stop(RENDERER_ID)


def reader_rows():
    """P1..P4, A1: a reader that stops reading never makes the daemon keep the stream (continuation 3, settled 2), a slow but
    honest set is not ended, and one bound holds for a whole Throw (continuation 4, settled 1, 2 and 7). The Throws carry the
    noise client, so the stream has a bitrate that fills buffers in seconds; P1's client also numbers its frames."""
    bound = 4 * 1024 * 1024
    # P1: paused on the television, then playing again
    start = now()
    key = 'pausing'
    name = f'Virtual-{ID[key]}'
    throw(ID[key], 30)
    wait_for(lambda: name in screens(), 10)
    client = EyesClient(name, noise=True, counter=True)
    time.sleep(6)
    mem0 = memory()
    t_pause = time.time()
    ctl('pause-pausing')
    seen = wait_for(lambda: devices().get(ID[key], {}).get('pausedOnTelevision') and time.time(), 12, 0.5)
    view = devices().get(ID[key], {})
    time.sleep(20)
    mem1 = memory()
    t_resume = time.time()
    ctl('resume-pausing')
    resumed = wait_for(lambda: devices().get(ID[key], {}).get('pausedOnTelevision') is False and time.time(), 12, 0.5)
    time.sleep(8)
    st = status(ID[key])
    stop(ID[key])
    client.close()
    time.sleep(3)
    clock = client_clock(client.log.name)
    pics, n_decoded, n_keys = counters(os.path.join(FIX, f'{key}-stream.ts'))
    # the pause in the pictures: the largest step of the frame counter between two decoded pictures; the first picture after it
    # must be a key frame drawn after the resume (its counter at or past the one the client drew when the set was told to play)
    jump_at, jump = None, 0
    for i in range(1, len(pics)):
        step = pics[i]['counter'] - pics[i - 1]['counter']
        if step > jump:
            jump, jump_at = step, i
    first_new = pics[jump_at] if jump_at is not None else {}
    at_resume = max((c for c, w in clock if w <= t_resume), default=None)
    rate = (clock[-1][0] - clock[0][0]) / (clock[-1][1] - clock[0][1]) if len(clock) > 1 and clock[-1][1] > clock[0][1] else None
    stale_after = sum(1 for q in pics[jump_at:] if at_resume is not None and q['counter'] < at_resume) if jump_at is not None else None
    dl = daemon_log()
    grew = (mem1[0] - mem0[0]) if mem0[0] > 0 and mem1[0] > 0 else None
    held = held_bytes(dl)
    with open(os.path.join(ROWS_DIR, 'P1-measured.json'), 'w') as f:
        json.dump({'paused seen after s': round(seen - t_pause, 1) if seen else None, 'device data while paused': view,
                   'memory before, after the pause (KiB, RSS and HWM)': [mem0, mem1], 'decoded pictures': n_decoded, 'frame types read': n_keys,
                   'largest counter step': jump, 'at picture': jump_at, 'first picture after it': first_new,
                   'client counter at the resume': at_resume, 'client frames a second': rate,
                   'pictures after the step drawn before the resume': stale_after, 'held bytes': held[-1] if held else None,
                   'status at the end': st, 'pictures (counter, key)': [[q['counter'], int(q['key'])] for q in pics]}, f)
    row('P1', 'paused on the television (PAUSED_PLAYBACK) for 20 s, then playing: the device data says paused and the Throw stays; nothing is '
        'queued meanwhile (the stream server held at most 4 MiB, the daemon grew by less than 16 MiB); at PLAYING the stream goes on live: '
        'the first picture after the pause (the largest step of the frame counter the client draws) is a key frame drawn after the set was '
        'told to play, and no picture after it was drawn before (continuation 4, finding K)',
        (True, 'throwing', True, True, True, True, True, True, 0, 'throwing'),
        (bool(seen), view.get('state'), 'the stream waits' in dl, bool(held) and held[-1] <= bound, grew is not None and grew < 16 * 1024,
         bool(resumed), bool(first_new.get('key')), at_resume is not None and first_new.get('counter', -1) >= at_resume, stale_after,
         st.get('state')), start,
        json.dumps({'held bytes': held[-1] if held else None, 'grew KiB': grew, 'counter step': jump, 'first after': first_new,
                    'at resume': at_resume, 'decoded': n_decoded}))
    # P2: a reader that fetches and never reads again, while the set says PLAYING
    start = now()
    key = 'never-reads'
    name = f'Virtual-{ID[key]}'
    throw(ID[key], 30)
    wait_for(lambda: name in screens(), 10)
    client = EyesClient(name, noise=True)
    mem0 = memory()
    ended = wait_for(lambda: status(ID[key]).get('state') in ('failed', 'stopped') and time.time(), 90, 1)
    mem1 = memory()
    st = status(ID[key])
    stop(ID[key])
    client.close()
    time.sleep(2)
    dl = daemon_log()
    held = held_bytes(dl)
    grew = (mem1[0] - mem0[0]) if mem0[0] > 0 and mem1[0] > 0 else None
    full = [m.group(1) for m in re.finditer(r'(\S+Z) .*"Fixture never-reads" holds \d+ bytes of the stream unread: its queue is looked at', dl)]
    gone = [m.group(1) for m in re.finditer(r'(\S+Z) .*"Fixture never-reads" took nothing of the', dl)]
    took = None
    if full and gone:
        took = round(time.mktime(time.strptime(gone[-1][:19], '%Y-%m-%dT%H:%M:%S')) + float(gone[-1][19:-1] or 0)
                     - time.mktime(time.strptime(full[-1][:19], '%Y-%m-%dT%H:%M:%S')) - float(full[-1][19:-1] or 0), 1)
    p2 = ('Fixture never-reads has not taken the stream for 8 seconds, so the Throw to it has ended. A weak network between this computer and '
          'the television is the usual cause.')
    row('P2', 'a set that fetches the stream, says PLAYING and never reads again: the daemon holds at most 4 MiB for it, looks at it and asks it '
        'for 8 s, then the Throw ends saying what the daemon knows, word for word', ('failed', p2, True, True, True),
        (st.get('state'), st.get('detail'), bool(held) and held[-1] <= bound, grew is not None and grew < 16 * 1024,
         took is not None and 7.5 <= took <= 12), start,
        json.dumps({'held bytes (last Throw)': held[-1] if held else None, 'grew KiB': grew, 'full to end s': took}))
    # P3: a slow but honest set: twice it takes nothing for 6 s, saying TRANSITIONING, then reads again (finding B)
    start = now()
    key = 'slow-reads'
    name = f'Virtual-{ID[key]}'
    offset = len(daemon_log())
    throw(ID[key], 30)
    wait_for(lambda: name in screens(), 10)
    client = EyesClient(name, noise=True)
    time.sleep(28)
    st = status(ID[key])
    stop(ID[key])
    client.close()
    time.sleep(2)
    dl = daemon_log()[offset:]
    stalls = [r for r in records(f'{key}-reads') if r.get('what', '').startswith('takes nothing')]
    row('P3', 'a slow but honest set: twice it takes nothing for 6 s, saying TRANSITIONING, then reads again: the daemon holds at most 4 MiB, '
        'watches it, and the stream goes on live each time it has taken what it held; the Throw is never ended (continuation 4, finding B)',
        (True, True, True, 'throwing'), (len(stalls) >= 2, '"Fixture slow-reads" holds' in dl, '"Fixture slow-reads" took what it held' in dl,
                                         st.get('state')), start,
        json.dumps({'stalls': len(stalls), 'went on live': dl.count('"Fixture slow-reads" took what it held'), 'state': st.get('state'),
                    'detail': st.get('detail')}))
    # P4: the 192-byte form paused and played again: its arrival time stamps go on from where they stopped (finding H)
    start = now()
    key = 'pausing-tts'
    name = f'Virtual-{ID[key]}'
    throw(ID[key], 30)
    wait_for(lambda: name in screens(), 10)
    client = EyesClient(name, noise=True)
    time.sleep(5)
    ctl('pause-pausing-tts')
    wait_for(lambda: devices().get(ID[key], {}).get('pausedOnTelevision'), 12, 0.5)
    time.sleep(10)
    ctl('resume-pausing-tts')
    wait_for(lambda: devices().get(ID[key], {}).get('pausedOnTelevision') is False, 12, 0.5)
    time.sleep(6)
    st = status(ID[key])
    stop(ID[key])
    client.close()
    time.sleep(3)
    largest, packets = ats_steps(os.path.join(FIX, f'{key}-stream.ts'))
    row('P4', 'the 192-byte form (AVC_TS_HD_60_AAC_T) paused 10 s and played again: the stream goes on, and the arrival time stamps go on '
        'from where they stopped: no step between two packets longer than 1 s (continuation 4, finding H)', ('throwing', True, True),
        (st.get('state'), packets > 1000, largest is not None and largest < 1.0), start,
        json.dumps({'packets': packets, 'largest arrival step s': largest}))
    replacement_row()
    server_rows()


def fault_row():
    action = ROWSET.split('-')[1]
    bound = ROWSET.startswith('refuse')
    key = 'never-reads' if bound else 'renderer-eu'
    wait_for(lambda: devices().get(ID[key]), 25)
    start = now()
    throw(ID[key], 30)
    name = f'Virtual-{ID[key]}'
    wait_for(lambda: name in screens(), 10)
    client = EyesClient(name, noise=True)
    try:
        wait_for(lambda: status(ID[key]).get('state') == 'throwing', 20)
        if bound:
            wait_for(lambda: 'nothing more is queued' in daemon_log(), 40, .1)
            ctl('pad')
            ctl('ask-' + action)
            wait_for(lambda: status(ID[key]).get('state') == 'failed', 16, .1)
            st = status(ID[key])
            proof = records(key+'-refused')
            row('P6' if action=='HEAD' else 'P7', action+' refused at the total bound without blaming the network',
                (True,True,'failed',True,False), ('queued 4194304 before '+action in daemon_log(),
                bool(proof) and proof[-1]['head']==[''], st.get('state'), 'could not answer a request' in st.get('detail',''),
                'weak network' in st.get('detail','')), start, json.dumps([st,proof]))
            return
        retry = action=='retry'
        fault = 'reset' if retry else action
        marker, cause = {'reset':('ECONNRESET during TS write','could not send the stream'),
                         'room':('exhausted room','exceeded the buffer limit'),
                         'mux':('mux EINVAL','could not prepare the stream')}[fault]
        wait_for(lambda: records(key+'-active'), 8, .1)
        if retry:
            ctl('again')
        ctl(fault)
        armed = wait_for(lambda: 'fault: '+marker in daemon_log(), 6, .05)
        begin = time.monotonic()
        st = status(ID[key])
        if retry:
            reply = wait_for(lambda: records(key+'-retry'), 6, .1)
            time.sleep(9)
        else:
            wait_for(lambda: status(ID[key]).get('state') == 'failed', 11, .1)
        elapsed = time.monotonic() - begin
        end = status(ID[key])
        detail = end.get('detail','')
        recovery = (bool(reply) and reply[-1]['ts'] and reply[-1]['body_bytes']>=65536 and not end.get('warning')
                    if retry else 7.8 <= elapsed < 10 and cause in detail and '8 seconds' in detail)
        row('W'+str(('reset','room','mux','retry').index(action)+1), action+' during streaming, warning then '+('new GET' if retry else 'eight-second expiry'),
            (True,'throwing',True,'throwing' if retry else 'failed',True,False), (bool(armed),st.get('state'),cause in st.get('warning',''),
             end.get('state'),recovery,any(w in detail for w in ('could not be encoded','Invalid argument','weak network'))),
            start,json.dumps([st,end,elapsed]))
    finally:
        stop(ID[key])
        client.close()


def replacement_row():
    start = now()
    key = 'never-reads'
    offset = len(daemon_log())
    throw(ID[key], 30)
    name = f'Virtual-{ID[key]}'
    wait_for(lambda: name in screens(), 10)
    client = EyesClient(name, noise=True)
    try:
        filled = wait_for(lambda: 'nothing more is queued' in daemon_log()[offset:], 40, .1)
        ctl('fetch-again')
        got = wait_for(lambda: records(f'{key}-replacement'), 7, .1)
        reply = got[-1] if got else {}
        row('P5', 'the P2 set fetches again after the reader watch starts and receives a new TS stream',
            (True, True, True, True), (bool(filled), reply.get('head', [''])[0].startswith('HTTP/1.1 200'),
             reply.get('body_bytes', 0) >= 65536, reply.get('ts')), start, json.dumps(reply))
    finally:
        stop(ID[key])
        client.close()


def server_rows():
    bound = 4 * 1024 * 1024
    # A1: a set that opens many connections and reads none (finding A)
    start = now()
    key = 'many-conns'
    name = f'Virtual-{ID[key]}'
    throw(ID[key], 30)
    wait_for(lambda: name in screens(), 10)
    client = EyesClient(name, noise=True)
    mem0 = memory()
    wait_for(lambda: records(f'{key}-http'), 60, 1)
    mem1 = memory()
    st = status(ID[key])
    stop(ID[key])
    client.close()
    time.sleep(2)
    http = (records(f'{key}-http') or [{}])[-1]
    held = held_bytes()
    row('A2', 'four idle arrivals leave the active GET and the three newest idle sockets',
        ['ESTABLISHED', 'CLOSE', 'ESTABLISHED', 'ESTABLISHED', 'ESTABLISHED'], http.get('live then idle'), start)
    grew = (mem1[0] - mem0[0]) if mem0[0] > 0 and mem1[0] > 0 else None
    idle = http.get('idle after 1.5 s', [])
    gets = http.get('gets after 2 s', [])
    row('A1', 'a set that opens six connections that send nothing, then eight GETs one after another and reads none: at most four of a Throw\'s '
        'connections are open (the kernel of the set says ESTABLISHED), each replaced reader is closed without its queue, the stream server '
        'holds at most 4 MiB for the Throw in all, and the daemon grows by less than 16 MiB', (6, True, 8, True, True, True),
        (len(idle), idle.count('ESTABLISHED') <= 4, len(gets), gets.count('ESTABLISHED') <= 4, bool(held) and held[-1] <= bound,
         grew is not None and grew < 16 * 1024), start,
        json.dumps({'idle': idle, 'gets after 2 s': gets, 'gets at the end': http.get('gets at the end'), 'held': held[-1] if held else None,
                    'grew KiB': grew, 'state': st.get('state'), 'detail': st.get('detail')})[:600])


    start = now()
    key = 'bye-flood'
    throw(ID[key], 20)
    offset = len(daemon_log())
    for n in range(5):
        ctl(f'byeflood-{n}-{key}')
        if wait_for(lambda: 'further refusals of this kind are not logged: "heldbye"' in daemon_log()[offset:], 1, .1):
            break
    exhausted = 'further refusals of this kind are not logged: "heldbye"' in daemon_log()[offset:]
    logged = []
    for other in ('bye-early', key):
        if other == key:
            stop(ID[key])
        throw(ID[other], 20)
        i = len(daemon_log())
        ctl(f'byebye-key-9-{other}')
        logged.append(bool(wait_for(lambda: f'a goodbye for Fixture {other} while a Throw' in daemon_log()[i:], 3)))
        stop(ID[other])
    row('B6', 'after exhausting one budget another set and the next Throw each log their goodbye',
        (True, [True, True]), (exhausted, logged), start)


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
    # judged by what an expansion would inflate (a name, a Sink), by the list's answer, and by the daemon's memory at its highest
    # against a ceiling that fits the encoder (continuation 4, finding I): the libraries of a software encoder leave the daemon
    # near 210 MiB at its highest, NVENC's CUDA near 690 MiB, measured in round three's runs; the expansion would be 2 GB
    ceiling = 1024 * 1024 if ENCODER.endswith('nvenc') else 384 * 1024
    facts['ceiling KiB'] = ceiling
    row('E10', 'nested internal entities in a description and in a GetProtocolInfo answer: nothing is expanded (no name or Sink of more '
        'than 64 KiB), the list answers within 3 s, and the daemon at its highest stays under the ceiling of its encoder (384 MiB for '
        'software, 1 GiB for NVENC)', (True, True, True),
        (len(ed.get('name', '')) <= 65536 and sum(len(s) for s in es.get('sink', [])) <= 65536, took < 3, 0 < memory()[1] <= ceiling), start,
        json.dumps(facts)[:600])


class Page:
    """The Throw page of System Settings (kcmshell6 kcm_sparkystereo_throw) on the rig's KWin, read and driven through its
    accessibility tree (AT-SPI: the names a screen reader speaks, every control's action), its keys sent through KWin's fake
    input (scripts/page: the proof-rig skill's fakeinput), its pictures taken by KWin's ScreenShot2 (continuation 4, items
    9 to 11). Needs the rig image with the page's packages (rig-image.sh: Python GI, AT-SPI, Plasma's Qt Quick style)."""

    def __init__(self):
        import gi
        gi.require_version('Gio', '2.0')
        gi.require_version('Atspi', '2.0')
        from gi.repository import Atspi, Gio, GLib
        self.Atspi, self.Gio, self.GLib = Atspi, Gio, GLib
        env = dict(os.environ, QT_QPA_PLATFORM='wayland', QT_LINUX_ACCESSIBILITY_ALWAYS_ON='1', QT_ACCESSIBILITY='1',
                   QT_QUICK_CONTROLS_STYLE='org.kde.desktop', QT_QPA_PLATFORMTHEME='kde')
        # Breeze's icons, as a Plasma session names them (kdeglobals [Icons] Theme)
        with open(os.path.join(os.environ['HOME'], '.config', 'kdeglobals'), 'a') as f:
            f.write('\n[Icons]\nTheme=breeze\n')
        self.log = open(os.path.join(ROWS_DIR, 'page-kcmshell.log'), 'w')
        self.p = subprocess.Popen(['kcmshell6', 'kcm_sparkystereo_throw'], env=env, stdout=self.log, stderr=subprocess.STDOUT)
        Atspi.init()
        self.app = wait_for(self.find_app, 40, 1)
        log(f'page: kcmshell6 started, its accessible application found: {bool(self.app)}')
        time.sleep(2)
        self.keys = None
        self.place()
        # and KWin's own shortcut for it, Meta+PgUp (Maximize Window), sent as a person sends it: the window is the active one
        self.key('125+104')
        time.sleep(1.5)

    def place(self):
        # the page's window over the whole screen, active (KWin's scripting; every window it saw is printed to kwin.log)
        self.kwin_js("for (const w of workspace.stackingOrder) { print('P888 window', String(w.resourceClass), String(w.caption), "
                     "w.frameGeometry.width, w.frameGeometry.height); if (String(w.resourceClass).indexOf('kcmshell') >= 0 || "
                     "String(w.caption) == 'Throw') { w.setMaximize(false, false); w.frameGeometry = {x: 0, y: 0, width: 1600, height: 1000}; "
                     "workspace.activeWindow = w; } }")
        time.sleep(1)

    def find_app(self):
        desktop = self.Atspi.get_desktop(0)
        for i in range(desktop.get_child_count()):
            a = desktop.get_child_at_index(i)
            if a and 'kcmshell' in (a.get_name() or ''):
                return a
        return None

    def walk(self, limit=6000):
        out, stack = [], [(self.app, 0)] if self.app else []
        while stack and len(out) < limit:
            acc, depth = stack.pop()
            try:
                role = acc.get_role_name()
                name = acc.get_name() or ''
                states = acc.get_state_set()
                showing = states.contains(self.Atspi.StateType.SHOWING)
                focused = states.contains(self.Atspi.StateType.FOCUSED)
                out.append({'acc': acc, 'role': role, 'name': name, 'showing': showing, 'focused': focused, 'depth': depth})
                n = acc.get_child_count()
            except Exception:
                continue
            for i in range(n - 1, -1, -1):
                try:
                    c = acc.get_child_at_index(i)
                except Exception:
                    c = None
                if c is not None and depth < 60:
                    stack.append((c, depth + 1))
        return out

    def texts(self):
        return [e['name'] for e in self.walk() if e['showing'] and e['name']]

    def has(self, words):
        return any(words in s for s in self.texts())

    def wait_text(self, words, seconds=30):
        return bool(wait_for(lambda: self.has(words), seconds, 1))

    def press(self, name):
        for e in self.walk():
            if e['name'] == name and e['role'] in ('push button', 'button', 'toggle button'):
                action = e['acc'].get_action_iface()
                if action and action.get_n_actions() > 0:
                    try:
                        ok = action.do_action(0)
                    except Exception as error:
                        # a busy machine: the page had not answered within AT-SPI's time; the press may have been taken,
                        # and what the page then shows is what judges the row
                        log(f'page: pressed "{name}", no answer in time: {error}')
                        return True
                    log(f'page: pressed "{name}" ({e["role"]}, action {action.get_action_name(0)}): {ok}')
                    return bool(ok)
        log(f'page: no button named "{name}" is shown')
        return False

    def back(self):
        # the list again: a device's page has the page's own "Navigate Back"
        for e in self.walk():
            if e['name'] == 'Navigate Back' and e['showing']:
                self.press('Navigate Back')
                time.sleep(1.5)
                return True
        return False

    def device(self, name):
        self.back()
        ok = self.press(f'Details of {name}')
        time.sleep(1.5)
        return ok

    def focused(self):
        # the control that has the keyboard: AT-SPI also marks the panels around it focused, so the focused control proper
        # (a button, a choice, a box) is taken, else the deepest focused one
        entries = [e for e in self.walk() if e['focused']]
        controls = [e for e in entries if e['role'] in ('push button', 'button', 'combo box', 'check box', 'toggle button', 'slider')]
        pick = max(controls or entries, key=lambda e: e['depth'], default=None)
        return pick['name'] if pick else None

    def dump(self, name):
        with open(os.path.join(ROWS_DIR, f'page-accessible-{name}.txt'), 'w') as f:
            for e in self.walk():
                f.write(f"{'  ' * min(e['depth'], 30)}{e['role']}: {e['name']!r}{' (shown)' if e['showing'] else ''}{' (focused)' if e['focused'] else ''}\n")

    def kwin_js(self, js):
        Gio, GLib = self.Gio, self.GLib
        tag = f'P888{int(time.monotonic() * 1000)}'
        path = os.path.join(os.environ['XDG_RUNTIME_DIR'], tag + '.js')
        open(path, 'w').write(js)
        bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
        sid = bus.call_sync('org.kde.KWin', '/Scripting', 'org.kde.kwin.Scripting', 'loadScript', GLib.Variant('(ss)', (path, tag)),
                            GLib.VariantType('(i)'), Gio.DBusCallFlags.NONE, 5000, None).unpack()[0]
        for obj in (f'/Scripting/Script{sid}', f'/{sid}'):
            try:
                bus.call_sync('org.kde.KWin', obj, 'org.kde.kwin.Script', 'run', None, None, Gio.DBusCallFlags.NONE, 5000, None)
                break
            except GLib.Error:
                pass
        time.sleep(0.5)
        bus.call_sync('org.kde.KWin', '/Scripting', 'org.kde.kwin.Scripting', 'unloadScript', GLib.Variant('(s)', (tag,)),
                      GLib.VariantType('(b)'), Gio.DBusCallFlags.NONE, 5000, None)
        os.unlink(path)

    def capture(self, name):
        """The rig's own screen (the first virtual output), as KWin draws it, into rows/page-NAME.png (a flat picture: the page is 2D)."""
        import threading
        self.place()
        import numpy
        from PIL import Image
        Gio, GLib = self.Gio, self.GLib
        bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
        r, w = os.pipe()
        fds = Gio.UnixFDList.new()
        index = fds.append(w)
        os.close(w)
        data = bytearray()

        def drain():
            with os.fdopen(r, 'rb') as f:
                while True:
                    chunk = f.read(1 << 20)
                    if not chunk:
                        break
                    data.extend(chunk)

        reader = threading.Thread(target=drain, daemon=True)
        reader.start()
        options = {'native-resolution': GLib.Variant('b', True), 'include-cursor': GLib.Variant('b', False)}
        try:
            res, _ = bus.call_with_unix_fd_list_sync('org.kde.KWin', '/org/kde/KWin/ScreenShot2', 'org.kde.KWin.ScreenShot2', 'CaptureScreen',
                                                     GLib.Variant('(sa{sv}h)', ('Virtual-0', options, index)), GLib.VariantType('(a{sv})'),
                                                     Gio.DBusCallFlags.NONE, 30000, fds, None)
        except GLib.Error as exc:
            log(f'page: capture {name} failed: {exc.message}')
            return None
        del fds
        reader.join(30)
        info = res.unpack()[0]
        wd, ht, stride, fmt = info['width'], info['height'], info['stride'], info['format']
        raw = numpy.frombuffer(bytes(data[:stride * ht]), numpy.uint8).reshape(ht, stride)
        px = raw[:, :4 * wd].reshape(ht, wd, 4)[..., [2, 1, 0]] if fmt in (4, 5, 6) else raw[:, :4 * wd].reshape(ht, wd, 4)[..., :3]
        path = os.path.join(ROWS_DIR, f'page-{name}.png')
        Image.fromarray(numpy.ascontiguousarray(px), 'RGB').save(path)
        log(f'page: captured {path} ({wd}x{ht})')
        self.dump(name)
        return path

    def key(self, code):
        if self.keys is None:
            fin, fack = os.path.join(OUT, 'fake-in'), os.path.join(OUT, 'fake-ack')
            for f in (fin, fack):
                if not os.path.exists(f):
                    os.mkfifo(f)
            self.fake = subprocess.Popen(['/build2/fakeinput', '--serve', fin, fack], stdout=open(os.path.join(ROWS_DIR, 'page-fakeinput.log'), 'w'),
                                         stderr=subprocess.STDOUT)
            self.keys = open(fin, 'w')
            self.acks = open(fack)
        self.keys.write(f'k:{code}\n')
        self.keys.flush()
        return self.acks.readline().strip() == 'ok'

    def tab_to(self, name, most=80):
        for _ in range(most):
            if self.focused() == name:
                return True
            self.key(15)
            time.sleep(0.15)
        return self.focused() == name

    def close(self):
        self.p.terminate()
        try:
            self.p.wait(5)
        except subprocess.TimeoutExpired:
            self.p.kill()
        if self.keys is not None:
            self.keys.close()
            self.fake.terminate()


def restart_daemon(rid='Q9a'):
    """The daemon stopped and started again with the same command and environment (the page's row Q9: a choice kept across a
    restart; the row set newlogin); its new process is written to daemon.pid."""
    import signal
    pid = daemon_pid()
    argv = open(f'/proc/{pid}/cmdline', 'rb').read().split(b'\0')[:-1]
    env = dict(e.split(b'=', 1) for e in open(f'/proc/{pid}/environ', 'rb').read().split(b'\0') if b'=' in e)
    os.kill(pid, signal.SIGTERM)
    wait_for(lambda: not os.path.exists(f'/proc/{pid}'), 15)
    with open(os.path.join(OUT, 'throwd.log'), 'ab') as f:
        p = subprocess.Popen(argv, env=env, stdout=f, stderr=subprocess.STDOUT, start_new_session=True)
    # A CLI list here can activate a second daemon before the intended
    # replacement claims its name. Query the bus itself without activation.
    from gi.repository import Gio, GLib
    bus = Gio.bus_get_sync(Gio.BusType.SESSION)
    def owns_name():
        try:
            reply = bus.call_sync('org.freedesktop.DBus', '/org/freedesktop/DBus', 'org.freedesktop.DBus',
                                  'GetConnectionUnixProcessID', GLib.Variant('(s)', ('org.sparky.Throw',)),
                                  GLib.VariantType.new('(u)'), Gio.DBusCallFlags.NO_AUTO_START, 2000, None)
            return reply.unpack()[0] == p.pid
        except GLib.Error:
            return False
    up = wait_for(owns_name, 15, .1)
    row(rid, 'the restarted process owns the Throw bus name before any CLI call', True, bool(up), now())
    if not up:
        raise RuntimeError('the replacement daemon did not acquire its name')
    with open(os.path.join(OUT, 'daemon.pid'), 'w') as f:
        f.write(f'{p.pid}\n')
    log(f'page: the daemon (pid {pid}) stopped and started again as pid {p.pid}: answering {bool(up)}')
    return p.pid


def page_rows():
    """Q0..Q12, Q14 (ROWSET page; ENCODER libopenh264, so the warning of a 3D screen it cannot mark can be shown; NET later): every
    state of the Throw page for televisions, each captured, and its actions driven through the page itself."""
    page = Page()
    pics = {}
    # Q0: no network is up yet
    start = now()
    said = page.wait_text('No network is up, so no television can be found.', 20)
    pics['Q0'] = page.capture('Q0-no-network')
    row('Q0', 'no network up: the page says so', (True,), (said,), start, pics['Q0'] or '')
    ctl('net-up')
    wait_for(lambda: devices().get(RENDERER_ID) and devices().get(ID['two-profiles']), 60, 1)
    # Q1: the list
    start = now()
    listed = page.wait_text('Software TV', 30)
    kind = page.wait_text('Television (DLNA) — ', 10)
    time.sleep(2)
    pics['Q1'] = page.capture('Q1-list')
    entries = page.walk()
    unnamed = [e['role'] for e in entries if e['role'] in ('push button', 'button', 'combo box', 'check box', 'slider', 'toggle button')
               and e['showing'] and not e['name']]
    named = [e['name'] for e in entries if e['role'] in ('push button', 'button', 'combo box') and e['showing'] and e['name']]
    row('Q1', 'the televisions are listed on the Throw page beside Cast devices, each with the kind word "Television (DLNA)", its maker and model, '
        'and a Throw button named for it', (True, True, True), (listed, kind, 'Throw to Software TV' in named), start, pics['Q1'] or '')
    row('Q14', 'every button and choice the page shows has an accessible name (what a screen reader speaks)', (0, True),
        (len(unnamed), len(named) >= 8), start, json.dumps({'unnamed roles': unnamed, 'named': named[:40]}))
    errors = [devices()[ID[key]]['planError'] for key in ('chosen-mode', 'chosen-codec', 'sink-mpeg2')]
    row('Q15', 'the list shows the cause for all three unavailable televisions before a Throw',
        [True]*3, [bool(msg) and page.has(msg) for msg in errors], start, json.dumps(errors))
    # Q2: the Throw, from the page
    start = now()
    pressed = page.press('Throw to Software TV')
    thrown = wait_for(lambda: status(RENDERER_ID).get('state') == 'throwing', 40, 1)
    shown = page.wait_text('Throwing to Software TV.', 15)
    pics['Q2'] = page.capture('Q2-throwing')
    row('Q2', 'Throw pressed on the page (its accessible action): the daemon throws to the set, and the page says so', (True, True, True),
        (pressed, bool(thrown), shown), start, pics['Q2'] or '')
    # Q3: the running warning of a 3D format the encoder cannot mark, on the page
    start = now()
    screen = f'Virtual-{RENDERER_ID}'
    wait_for(lambda: screen in screens(), 10)
    set_stereo(screen, 1)
    warned = page.wait_text('cannot write the 3D mark for the format of the screen for Software TV: side by side, left eye first.', 20)
    row('Q16', 'the warning names the two eyes and offers Display Settings on the row', (True, True),
        (page.has('Both eyes appear in one 2D picture'), 'Display Settings…' in page.texts()), start)
    pics['Q3'] = page.capture('Q3-warning')
    set_stereo(screen, 0)
    gone = wait_for(lambda: not page.has('cannot write the 3D mark for the format of the screen for Software TV: side by side, left eye first.'), 20, 1)
    row('Q3', 'side by side set on a Throw whose encoder (libopenh264) cannot mark it: the page shows the running warning at once, and it goes '
        'when the screen is set back to 2D', (True, True), (warned, bool(gone)), start, pics['Q3'] or '')
    # Q4: Stop, from the page
    start = now()
    pressed = page.press('Stop Throwing to Software TV')
    stopped = wait_for(lambda: status(RENDERER_ID).get('state') == 'stopped', 20, 1)
    ended = page.wait_text('The Throw to Software TV has ended.', 15)
    pics['Q4'] = page.capture('Q4-ended')
    row('Q4', 'Stop Throwing pressed on the page: the Throw ends, and the page shows the sentence of its end', (True, True, True),
        (pressed, bool(stopped), ended), start, pics['Q4'] or '')
    # Q5: paused on the television
    start = now()
    page.press('Throw to Fixture pausing')
    wait_for(lambda: status(ID['pausing']).get('state') == 'throwing', 40, 1)
    ctl('pause-pausing')
    paused = page.wait_text('Paused on the television.', 20)
    pics['Q5'] = page.capture('Q5-paused')
    ctl('resume-pausing')
    again = wait_for(lambda: not page.has('Paused on the television.'), 20, 1)
    page.press('Stop Throwing to Fixture pausing')
    wait_for(lambda: status(ID['pausing']).get('state') == 'stopped', 20, 1)
    row('Q5', 'a television paused by its own remote: the page says "Paused on the television." while it is, and no longer once it plays',
        (True, True), (paused, bool(again)), start, pics['Q5'] or '')
    # Q6: a failed Throw's sentence
    start = now()
    k9 = ('The Throw to Fixture chosen-mode cannot start as chosen: 3840x2160@30 is not a mode Fixture chosen-mode takes in H.264. '
          'Choose another mode on its page.')
    # The row already explains the refusal and disables the invalid action.
    throw(ID['chosen-mode'], 10)
    failed = wait_for(lambda: status(ID['chosen-mode']).get('state') == 'failed', 30, 1)
    shown = page.wait_text(k9, 15)
    pics['Q6'] = page.capture('Q6-failed')
    row('Q6', "a Throw that cannot start: the page shows the daemon's whole sentence", (True, True), (bool(failed), shown), start, pics['Q6'] or '')
    # Q7: a television kept with another codec: the sentence and its way back
    start = now()
    page.device('Fixture chosen-codec')
    k10 = 'a television is thrown to in H.264 only, not in HEVC'
    shown = page.wait_text(k10, 15)
    pics['Q7'] = page.capture('Q7-device-codec')
    row('Q18', 'the explanation names the button that clears the codec', True, page.has('select Use H.264'), start)
    pressed = page.press('Use H.264')
    cleared = wait_for(lambda: not devices().get(ID['chosen-codec'], {}).get('planError') and
                       devices().get(ID['chosen-codec'], {}).get('choiceCodec') == '', 15, 1)
    gone = wait_for(lambda: not page.has(k10), 15, 1)
    pics['Q7b'] = page.capture('Q7b-codec-cleared')
    row('Q7', 'the page of a television kept with HEVC: no codec to choose, the sentence that it takes H.264 only, and "Use H.264", which '
        'clears the kept codec (the daemon\'s choice is empty after it)', (True, True, True, True), (shown, pressed, bool(cleared), bool(gone)), start,
        f"{pics['Q7']} {pics['Q7b']}")
    # Q8: a sound only with another mode: the combinations and the default said
    start = now()
    page.device('Fixture two-profiles')
    split = page.wait_text('takes Dolby Digital (AC-3), 5.1 sound only with 1920x1080@25, 1280x720@50', 15)
    pics['Q8'] = page.capture('Q8-device-split')
    row('Q8', 'the page of a set that takes surround sound only with another mode: what it gets, and the sentence that says the default and '
        'the way to the other combination', (True,), (split,), start, pics['Q8'] or '')
    # Q9: a choice made with the keyboard, kept across a restart of the daemon
    start = now()
    reached = page.tab_to('Sound format:')
    for _ in range(4):
        if devices().get(ID['two-profiles'], {}).get('choiceSound') == 'ac3-5.1':
            break
        page.key(108)
        time.sleep(1.5)
    before = devices().get(ID['two-profiles'], {})
    restart_daemon()
    after = wait_for(lambda: devices().get(ID['two-profiles']), 60, 1) or {}
    time.sleep(3)
    row('Q17', 'the explanation follows the saved sound and belongs to a television', (True, False, False),
        (page.has('With your settings, Fixture two-profiles gets 1920x1080@25 with Dolby Digital'),
         page.has('Automatic takes the largest'), page.has('receiver behind it')), start)
    pics['Q9'] = page.capture('Q9-choice-kept')
    row('Q9', 'Dolby Digital chosen on the page with the keyboard (Tab to "Sound format:", then Down): kept for the set; after the daemon is '
        'stopped and started again the choice is still the set\'s, and Automatic mode follows it to the entry that holds it (1920x1080@25)',
        (True, 'ac3-5.1', 'ac3-5.1', '1920x1080@25', 'ac3-5.1'), (reached, before.get('choiceSound'), after.get('choiceSound'), after.get('mode'),
                                                                after.get('soundId')), start, pics['Q9'] or '')
    dbus_call('SetSound', ID['two-profiles'], '')
    # Q10: a set that said nothing of its formats
    start = now()
    page.device('Fixture cast-model')
    said = page.wait_text('Fixture cast-model said nothing about its formats, so it gets 1920x1080@30 with stereo AAC sound.', 15)
    pics['Q10'] = page.capture('Q10-device-notsaid')
    row('Q10', 'the page of a set that said nothing about its formats: what it gets, said', (True,), (said,), start, pics['Q10'] or '')
    # Q12: a Throw started with the keyboard alone
    start = now()
    page.back()
    reached = page.tab_to('Throw to Fixture renderer-eu')
    page.key(57)
    thrown = wait_for(lambda: status(ID['renderer-eu']).get('state') == 'throwing', 40, 1)
    page.press('Stop Throwing to Fixture renderer-eu')
    wait_for(lambda: status(ID['renderer-eu']).get('state') == 'stopped', 20, 1)
    row('Q12', 'the page by keyboard: Tab reaches a television\'s Throw button and Space starts the Throw', (True, True), (reached, bool(thrown)),
        start)
    # Q11: more televisions announced than are listed
    start = now()
    page.back()
    ctl('flood')
    more = page.wait_text('More televisions were announced on the network than are listed here.', 60)
    pics['Q11'] = page.capture('Q11-more')
    row('Q11', 'more televisions announced than are listed: the page says so', (True,), (more,), start, pics['Q11'] or '')
    page.close()


def nosearch_rows():
    """Q13 (ROWSET nosearch): the daemon cannot search for televisions (scripts/page/no-gupnp.c preloaded): the page says so."""
    page = Page()
    start = now()
    said = page.wait_text('This computer cannot search for televisions. The television discovery service could not start.', 30)
    row('Q19', 'no promise of discovery beside a failed search', False, page.has('appears here by itself'), start)
    pic = page.capture('Q13-cannot-search')
    row('Q13', 'the daemon cannot search for televisions: the page says so, with the reason', (True,), (said,), start, pic or '')
    page.close()


def verdict():
    if ROWSET in ('all', 'server'):
        peaks = held_bytes()
        row('A3', 'highest combined socket queue per Throw across the whole run, in bytes',
            True, bool(peaks) and max(peaks) <= 4194304, now(), json.dumps({'peak': max(peaks, default=0), 'totals': peaks}))
        log(f'peak queue {max(peaks, default=0)} bytes over {len(peaks)} Throws')
    passed = sum(1 for _, ok in results if ok)
    failed = [r for r, ok in results if not ok]
    log(f"VERDICT: {'PASS' if not failed else 'FAIL'} ({passed} of {len(results)} rows pass{'; failing: ' + ', '.join(failed) if failed else ''})")
    if ROWS in ('red', 'nomark'):
        log(f'RED RUN ({ROWS}): {len(failed)} of {len(results)} rows fail')
    return 0 if not failed else 1


if __name__ == '__main__':
    sys.exit(main())
