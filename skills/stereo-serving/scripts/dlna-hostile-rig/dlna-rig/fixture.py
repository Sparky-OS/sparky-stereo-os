#!/usr/bin/python3 -I
"""The television side's fake and hostile media renderers, in the renderer's own network
namespace (tv.sh). Every device here is announced by SSDP from the set's address 10.88.0.2 and answers its description
and its SOAP calls as its key says; what each one received and sent is written to OUT/fixture/, so a row judges the
daemon by what reached the set, never by the daemon's word.

  third-control   AVTransport and ConnectionManager control URLs on a third address, 10.88.0.3 (a listener there
                  records every request: a refusing daemon leaves it empty)
  third-urlbase   URLBase on 10.88.0.3, control URLs relative to it
  redirect-desc   the description answered with 302 to 10.88.0.3
  redirect-soap   GetProtocolInfo answered with 307 to 10.88.0.3
  trickle-desc    the description sent one byte a second
  trickle-soap    the GetProtocolInfo answer sent one byte a second
  big-desc        a well-formed description of 300 KiB (over 256 KiB)
  big-soap        a well-formed GetProtocolInfo answer of 100 KiB (over 64 KiB)
  many-sink       a Sink of 1000 entries (40 KiB)
  sink-none       no MPEG transport stream in the Sink
  sink-wildcard   http-get:*:*:* only; SetAVTransportURI answered with fault 714 (Illegal MIME-type)
  sink-mpeg, sink-tts, sink-mp2t, sink-mpegts, sink-case   one MPEG-TS spelling each
  sink-mpeg2      MPEG-TS listed only with MPEG-2 profile names
  chosen-mode, chosen-codec   ordinary sets; the person's choice for them is written by session.sh
  renderer-eu     fetches the stream: AVC_TS_HD_50_AC3_ISO (1080 at 25, AC-3); HEAD, then a Range, then the stream
  renderer-tts    fetches the stream: the 192-byte form, AVC_TS_HD_60_AAC_MULT5_T
  stop-refuses    the first Stop answered with fault 501
  unreachable     AVTransport's control URL on a port where nothing listens
  never-plays     TRANSITIONING for ever, the status OK
  never-plays-sound   TRANSITIONING for ever, the status naming the audio codec
  play-refuses    Play answered with UPnP fault 501
  avt-silent      SetAVTransportURI never answered (the connection held 15 s, then closed)
  avt-garbage     SetAVTransportURI answered 200 with a body that is not SOAP
  never-fetches   says OK to everything, never fetches the stream, TRANSITIONING for ever
  closes          plays, then says STOPPED after 8 s of playing (the set closed the Throw by itself)
  gone            (its own process, --only gone) fetches the stream; tv.sh stops the process during a Throw

  slow-reads      fetches, then twice takes nothing for 6 s (saying TRANSITIONING meanwhile) and reads again: a slow but
                  honest set
  many-conns      opens six connections that send nothing, then eight GETs of the stream one after another and reads none;
                  the state of each connection is read from the kernel (TCP_INFO) and recorded
  pausing-tts     the 192-byte form, paused and played again on command
  bye-early, bye-flood   ordinary sets that fetch, for the goodbye rows
  split-chosen    the two-profiles Sink, with a mode and a sound the person chose from two different entries (session.sh)

Commands (files dropped in OUT/ctl/ by the scenario, read here): byebye-foreign, byebye-own, byebye-key-KEY (one goodbye for
that set from its address), byeflood-KEY (1000 of them at once), flood, flood-bye (a goodbye for each flooded renderer).
Usage: fixture.py OUT [--only KEY --port N]
"""
import gzip
import json
import os
import socket
import struct
import sys
import threading
import time
import urllib.parse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

OUT = sys.argv[1] if sys.argv[1] != '--uuid' else '/nonexistent'
ONLY = sys.argv[sys.argv.index('--only') + 1] if '--only' in sys.argv else None
PORT = int(sys.argv[sys.argv.index('--port') + 1]) if '--port' in sys.argv else 49200
SET = '10.88.0.2'
THIRD = '10.88.0.3'
FOREIGN = '10.88.0.4'
THIRD_PORT = 49300
DEAD_PORT = 49201
GMR_UUID = '8f0a1c2e-0888-4d1a-9e2f-00000000a888'
GROUP = ('239.255.255.250', 1900)
LOG_DIR = os.path.join(OUT, 'fixture')
CTL = os.path.join(OUT, 'ctl')
lock = threading.Lock()

AVC_EU = 'http-get:*:video/mpeg:DLNA.ORG_PN=AVC_TS_HD_50_AC3_ISO;DLNA.ORG_OP=01;DLNA.ORG_FLAGS=01700000000000000000000000000000'
DEVICES = {
    'third-control': {'sink': [AVC_EU]},
    'third-urlbase': {'sink': [AVC_EU]},
    'redirect-desc': {'sink': [AVC_EU]},
    'redirect-soap': {'sink': [AVC_EU]},
    'trickle-desc': {'sink': [AVC_EU]},
    'trickle-soap': {'sink': [AVC_EU]},
    'big-desc': {'sink': [AVC_EU]},
    'big-soap': {'sink': [AVC_EU]},
    # No cap on formats; the wanted entry last of 1000 makes a working Throw
    'many-sink': {'sink': [f'http-get:*:audio/x-fixture-{i:04d}:*' for i in range(999)] + [AVC_EU], 'fetch': True, 'first_stop': 701},
    'sink-none': {'sink': ['http-get:*:video/mp4:DLNA.ORG_PN=AVC_MP4_MP_HD_AAC', 'http-get:*:audio/mpeg:DLNA.ORG_PN=MP3']},
    'sink-wildcard': {'sink': ['http-get:*:*:*']},
    'sink-mpeg': {'sink': ['http-get:*:video/mpeg:DLNA.ORG_PN=AVC_TS_NA_ISO']},
    'sink-tts': {'sink': ['http-get:*:video/vnd.dlna.mpeg-tts:DLNA.ORG_PN=AVC_TS_NA_T']},
    'sink-mp2t': {'sink': ['http-get:*:video/mp2t:*']},
    'sink-mpegts': {'sink': ['http-get:*:video/mpegts:*']},
    'sink-case': {'sink': ['http-get:*:Video/MPEG:DLNA.ORG_PN=AVC_TS_HD_EU_ISO']},
    'sink-mpeg2': {'sink': ['http-get:*:video/mpeg:DLNA.ORG_PN=MPEG_TS_SD_NA_ISO', 'http-get:*:video/mpeg:DLNA.ORG_PN=MPEG_TS_HD_NA_ISO']},
    'chosen-mode': {'sink': [AVC_EU]},
    'chosen-codec': {'sink': [AVC_EU]},
    'renderer-eu': {'sink': [AVC_EU], 'fetch': True, 'first_stop': 701},
    'renderer-tts': {'sink': ['http-get:*:video/vnd.dlna.mpeg-tts:DLNA.ORG_PN=AVC_TS_HD_60_AAC_MULT5_T'], 'fetch': True, 'first_stop': 701},
    'stop-refuses': {'sink': [AVC_EU], 'first_stop': 501},
    'unreachable': {'sink': [AVC_EU]},
    # both fetch the stream (so the daemon's 20 s fetch limit is met) and never say PLAYING: the 60 s play limit decides
    'never-plays': {'sink': ['http-get:*:video/mpeg:DLNA.ORG_PN=AVC_TS_NA_ISO'], 'fetch': True, 'state': ('TRANSITIONING', 'OK')},
    'never-plays-sound': {'sink': ['http-get:*:video/mpeg:DLNA.ORG_PN=AVC_TS_NA_ISO'], 'fetch': True,
                          'state': ('TRANSITIONING', 'ERROR_OCCURRED: the audio codec AAC is not supported')},
    # a real profile name whose only sound a Throw cannot carry (UMS KnownDLNAOrgProfileName.java:61)
    'sink-lpcm': {'sink': ['http-get:*:video/vnd.dlna.mpeg-tts:DLNA.ORG_PN=AVC_TS_HD_60_LPCM_T']},
    'play-refuses': {'sink': [AVC_EU], 'play_fault': 501},
    'avt-silent': {'sink': [AVC_EU], 'silent': 'SetAVTransportURI'},
    'avt-garbage': {'sink': [AVC_EU], 'garbage': 'SetAVTransportURI'},
    'never-fetches': {'sink': ['http-get:*:video/mpeg:DLNA.ORG_PN=AVC_TS_NA_ISO'], 'state': ('TRANSITIONING', 'OK')},
    'closes': {'sink': [AVC_EU], 'fetch': True, 'closes_after': 8},
    'gone': {'sink': ['http-get:*:video/mpeg:DLNA.ORG_PN=AVC_TS_HD_60_AAC_MULT5_ISO'], 'fetch': True, 'first_stop': 701},
    # compressed answers, a slow reader, two profiles, a Cast model's name, DTCP only, nested entities
    'gzip-soap': {'sink': [AVC_EU]},  # GetProtocolInfo answered compressed: about 20 KiB on the wire, 20 MiB decoded
    'gzip-desc': {'sink': [AVC_EU]},  # the description compressed: small on the wire, 1 MiB decoded
    'pausing': {'sink': [AVC_EU], 'fetch': True, 'first_stop': 701, 'pausable': True},
    'never-reads': {'sink': [AVC_EU], 'fetch': True, 'first_stop': 701, 'never_reads': True},
    'two-profiles': {'sink': ['http-get:*:video/mpeg:DLNA.ORG_PN=AVC_TS_HD_50_AC3_ISO',
                              'http-get:*:video/vnd.dlna.mpeg-tts:DLNA.ORG_PN=AVC_TS_HD_60_AAC_T']},
    'cast-model': {'sink': ['http-get:*:video/mpeg:*'], 'model': 'Google Nest Hub'},  # a model name Cast's table lists
    'sink-dtcp': {'sink': ['http-get:*:video/mpeg:DLNA.ORG_PN=DTCP_AVC_TS_HD_NA_ISO', 'http-get:*:video/vnd.dlna.mpeg-tts:DLNA.ORG_PN=DTCP_AVC_TS_HD_NA_T']},
    'entities-desc': {'sink': [AVC_EU]},  # nested internal entities in the description's friendlyName
    'entities-soap': {'sink': [AVC_EU]},  # nested internal entities in GetProtocolInfo's Sink
    # many readers at once, early and flooding goodbyes, a set whose entries split the choice
    'slow-reads': {'sink': [AVC_EU], 'fetch': True, 'first_stop': 701, 'slow_reads': True},
    'many-conns': {'sink': [AVC_EU], 'fetch': True, 'first_stop': 701, 'many_conns': True},
    'pausing-tts': {'sink': ['http-get:*:video/vnd.dlna.mpeg-tts:DLNA.ORG_PN=AVC_TS_HD_60_AAC_T'], 'fetch': True, 'first_stop': 701, 'pausable': True},
    'bye-early': {'sink': [AVC_EU], 'fetch': True, 'first_stop': 701},
    'bye-flood': {'sink': [AVC_EU], 'fetch': True, 'first_stop': 701},
    'split-chosen': {'sink': ['http-get:*:video/mpeg:DLNA.ORG_PN=AVC_TS_HD_50_AC3_ISO',
                              'http-get:*:video/vnd.dlna.mpeg-tts:DLNA.ORG_PN=AVC_TS_HD_60_AAC_T']},
    # ROWSET words: a set whose owner typed %1 and %2 into its name; it never answers SetAVTransportURI.
    # Served only when FIXTURE_KEYS names it, so the other row sets keep their list
    'named': {'sink': [AVC_EU], 'silent': 'SetAVTransportURI'},
    'wildcard-sd': {'sink': ['http-get:*:video/mpeg:*', 'http-get:*:video/mpeg:DLNA.ORG_PN=AVC_TS_SD_50_AAC_ISO']},
}
KEYS = sorted(DEVICES)
if sys.argv[1] == '--uuid':
    # the identity of each set, for the session and the scenario: fixture.py --uuid KEY [KEY...]
    print(' '.join(f'88800000-0000-4000-8000-{KEYS.index(k):012d}' for k in sys.argv[2:]))
    sys.exit(0)
if ONLY:
    DEVICES = {ONLY: DEVICES[ONLY]}
else:
    DEVICES.pop('gone', None)
    if os.environ.get('FIXTURE_KEYS'):
        # the page's rows: a few sets only, so the page's list shows each of them on one screen
        DEVICES = {k: DEVICES[k] for k in os.environ['FIXTURE_KEYS'].split(',') if k in DEVICES}
    else:
        DEVICES.pop('named', None)


def uuid_of(key):
    return f'88800000-0000-4000-8000-{KEYS.index(key):012d}'


def name_of(key):
    return 'TV %1 %2 100%' if key == 'named' else f'Fixture {key}'


def now():
    return time.time()


def record(name, entry):
    entry.setdefault('t', round(now(), 3))
    with lock, open(os.path.join(LOG_DIR, name + '.jsonl'), 'a') as f:
        f.write(json.dumps(entry) + '\n')


state = {k: {'uri': None, 'stops': 0, 'fetching': False, 'got': 0, 'playing_since': None, 'stop_event': threading.Event()} for k in DEVICES}
flood_counts = {'desc': 0, 'soap': 0}

SCPD = ('<?xml version="1.0"?><scpd xmlns="urn:schemas-upnp-org:service-1-0"><specVersion><major>1</major><minor>0</minor>'
        '</specVersion><actionList/><serviceStateTable/></scpd>')


LAUGHS = ''.join(f'<!ENTITY l{i} "' + f'&l{i - 1};' * 10 + '">' for i in range(1, 10))
DOCTYPE = '<!DOCTYPE root [<!ENTITY l0 "ha">' + LAUGHS + ']>'


def description(key, udn=None, name=None, base=None, control_host=None, pad=0):
    udn = udn or uuid_of(key)
    name = name or name_of(key)
    host = control_host or f'{SET}:{PORT}'
    prefix = f'/d/{key}'
    url_base = f'<URLBase>{base}</URLBase>' if base else ''

    def ctl(svc):
        if key == 'unreachable' and svc == 'avt':
            return f'http://{SET}:{DEAD_PORT}{prefix}/avt'
        if control_host:
            return f'http://{control_host}{prefix}/{svc}'
        if base:
            return f'{svc}'
        return f'{prefix}/{svc}'

    services = ''.join(
        f'<service><serviceType>urn:schemas-upnp-org:service:{t}:1</serviceType><serviceId>urn:upnp-org:serviceId:{i}</serviceId>'
        f'<SCPDURL>{prefix}/scpd/{s}.xml</SCPDURL><controlURL>{ctl(s)}</controlURL><eventSubURL>{prefix}/event/{s}</eventSubURL></service>'
        for t, i, s in (('AVTransport', 'AVTransport', 'avt'), ('ConnectionManager', 'ConnectionManager', 'cm'),
                        ('RenderingControl', 'RenderingControl', 'rc')))
    padding = f'<!-- {"x" * pad} -->' if pad else ''
    return (f'<?xml version="1.0"?><root xmlns="urn:schemas-upnp-org:device-1-0"><specVersion><major>1</major><minor>0</minor></specVersion>'
            f'{url_base}<device><deviceType>urn:schemas-upnp-org:device:MediaRenderer:1</deviceType><friendlyName>{name}</friendlyName>'
            f'<manufacturer>Row 888 rig</manufacturer><modelName>{DEVICES.get(key, {}).get("model", key)}</modelName><UDN>uuid:{udn}</UDN>'
            f'<serviceList>{services}</serviceList></device>{padding}</root>')


def soap_answer(action, outs, service='AVTransport'):
    body = ''.join(f'<{k}>{v}</{k}>' for k, v in outs.items())
    return ('<?xml version="1.0"?><s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/" '
            's:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/"><s:Body>'
            f'<u:{action}Response xmlns:u="urn:schemas-upnp-org:service:{service}:1">{body}</u:{action}Response></s:Body></s:Envelope>')


def soap_fault(code, words):
    return ('<?xml version="1.0"?><s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/" '
            's:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/"><s:Body><s:Fault><faultcode>s:Client</faultcode>'
            '<faultstring>UPnPError</faultstring><detail><UPnPError xmlns="urn:schemas-upnp-org:control-1-0">'
            f'<errorCode>{code}</errorCode><errorDescription>{words}</errorDescription></UPnPError></detail></s:Fault></s:Body></s:Envelope>')


def fetcher(key, uri):
    """A set that plays: HEAD, then a GET with a Range, then the stream itself until Stop, each answer recorded."""
    st = state[key]
    st['stop_event'].clear()
    u = urllib.parse.urlsplit(uri)
    out = {'uri': uri}

    def request(method, extra=b'', keep=0, until=None):
        s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        if (DEVICES[key].get('never_reads') or DEVICES[key].get('slow_reads')) and until is not None:
            # a small receive buffer, so what it does not read waits on the daemon's side
            s.setsockopt(socket.SOL_SOCKET, socket.SO_RCVBUF, 16384)
        s.bind((SET, 0))
        s.settimeout(5)
        t0 = now()
        s.connect((u.hostname, u.port))
        s.sendall(f'{method} {u.path} HTTP/1.1\r\nHost: {u.hostname}:{u.port}\r\nUser-Agent: row888-fixture\r\n'.encode() + extra + b'\r\n')
        data = bytearray()
        head = None
        reset = None
        try:
            while True:
                if until is not None and head is not None and DEVICES[key].get('never_reads'):
                    # fetched, then never read again: the connection is held open until Stop
                    if os.path.exists(os.path.join(CTL, 'fetch-again')) and not st.get('retried'):
                        st['retried'] = True
                        result, replacement = request('GET', keep=65536)
                        result['ts'] = all(replacement[n:n+1] == b'G' for n in range(0, 188 * 10, 188))
                        record(f'{key}-replacement', result)
                    for method2 in ('HEAD', 'BAD'):
                        if os.path.exists(os.path.join(CTL, 'ask-'+method2)) and not st.get('asked'):
                            st['asked'] = True
                            result, _ = request(method2)
                            record(f'{key}-refused',result)
                    if not st.get('stalled'):
                        st['stalled'] = True
                        record(f'{key}-reads', {'what': 'stopped reading', 'got': len(data)})
                    if until():
                        break
                    time.sleep(0.2)
                    continue
                if until is not None and st.get('paused'):
                    if not st.get('pause_noted'):
                        st['pause_noted'] = True
                        record(f'{key}-reads', {'what': 'paused: not reading', 'got': len(data)})
                    if until():
                        break
                    time.sleep(0.05)
                    continue
                if st.get('pause_noted'):
                    st['pause_noted'] = False
                    record(f'{key}-reads', {'what': 'playing again: reading', 'got': len(data)})
                if until is not None and head is not None and DEVICES[key].get('slow_reads'):
                    # a slow but honest set: after 4 s of reading it takes nothing for 6 s, twice, saying TRANSITIONING
                    since = now() - st.setdefault('reading_since', now())
                    stalled = 4 <= since < 10 or 14 <= since < 20
                    if stalled != st.get('stalled_now', False):
                        st['stalled_now'] = stalled
                        record(f'{key}-reads', {'what': 'takes nothing (TRANSITIONING)' if stalled else 'reads again', 'got': len(data),
                                                'since': round(since, 2)})
                    if stalled:
                        if until():
                            break
                        time.sleep(0.05)
                        continue
                if until is not None and head is not None and key=='renderer-eu':
                    import select, struct
                    if not st.get('active'):
                        st['active']=True
                        record(f'{key}-active',{'time':now()})
                    if os.path.exists(os.path.join(CTL,'close-now')) and not st.get('reset'):
                        st['reset']=True
                        s.setsockopt(socket.SOL_SOCKET,socket.SO_LINGER,struct.pack('ii',1,0))
                        break
                    if not select.select([s],[],[],.02)[0]:
                        if until(): break
                        continue
                chunk = s.recv(65536)
                if not chunk:
                    break
                data.extend(chunk)
                if head is None and b'\r\n\r\n' in data:
                    head = bytes(data[:data.index(b'\r\n\r\n')]).decode('latin-1')
                    body_start = data.index(b'\r\n\r\n') + 4
                    if until is not None:
                        st['fetching'] = True
                if head is not None:
                    st['got'] = len(data)
                    if keep and len(data) - body_start >= keep:
                        break
                    if until is not None and until():
                        break
        except socket.timeout:
            pass
        except ConnectionResetError as exc:
            # the daemon reset the connection (a reader it cut): what came before is kept and said
            reset = str(exc)
        s.close()
        if head is None:
            head = bytes(data).decode('latin-1')
            body = b''
        else:
            body = bytes(data[data.index(b'\r\n\r\n') + 4:])
        res = {'start': round(t0, 3), 'end': round(now(), 3), 'head': head.split('\r\n'), 'body_bytes': len(body)}
        if reset:
            res['reset'] = reset
        return res, body

    try:
        out['head'], _ = request('HEAD')
        out['range'], _ = request('GET', b'Range: bytes=1000-\r\n', keep=65536)
        res, body = request('GET', until=lambda: st['stop_event'].is_set())
        if key=='renderer-eu' and os.path.exists(os.path.join(CTL,'again')):
            time.sleep(1)
            result, retry = request('GET', keep=65536)
            result['ts']=all(retry[n:n+1]==b'G' for n in range(0,1880,188))
            record(f'{key}-retry',result)
        out['get'] = res
        with open(os.path.join(LOG_DIR, f'{key}-stream.ts'), 'wb') as f:
            f.write(body)
    except OSError as exc:
        out['error'] = str(exc)
    st['fetching'] = False
    record(f'{key}-http', out)


TCP_STATES = {1: 'ESTABLISHED', 7: 'CLOSE', 8: 'CLOSE_WAIT', 4: 'FIN_WAIT1', 5: 'FIN_WAIT2', 6: 'TIME_WAIT', 9: 'LAST_ACK', 11: 'CLOSING'}


def tcp_state(s):
    try:
        return TCP_STATES.get(s.getsockopt(socket.IPPROTO_TCP, socket.TCP_INFO, 104)[0], 'other')
    except OSError as exc:
        return f'error {exc.errno}'


def many_conns(key, uri):
    """Six connections that send nothing, then eight GETs of the stream that read nothing: the daemon keeps at most four
    connections of a Throw and closes a replaced reader without its queue; what the kernel says of each socket is recorded."""
    st = state[key]
    st['stop_event'].clear()
    u = urllib.parse.urlsplit(uri)

    def connect():
        s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        s.setsockopt(socket.SOL_SOCKET, socket.SO_RCVBUF, 16384)
        s.bind((SET, 0))
        s.settimeout(5)
        s.connect((u.hostname, u.port))
        return s

    out = {'uri': uri}
    try:
        idle = [connect() for _ in range(6)]
        time.sleep(1.5)
        out['idle after 1.5 s'] = [tcp_state(s) for s in idle]
        for s in idle:
            s.close()
        gets = []
        for _ in range(8):
            s = connect()
            s.sendall(f'GET {u.path} HTTP/1.1\r\nHost: {u.hostname}:{u.port}\r\nUser-Agent: row888-fixture\r\n\r\n'.encode())
            gets.append(s)
            st['fetching'] = True
            st['got'] = 1
            time.sleep(0.4)
        time.sleep(2)
        out['gets after 2 s'] = [tcp_state(s) for s in gets]
        idle = [connect() for _ in range(4)]
        time.sleep(.5)
        out['live then idle'] = [tcp_state(s) for s in [gets[-1], *idle]]
        for s in idle:
            s.close()
        st['stop_event'].wait(30)
        out['gets at the end'] = [tcp_state(s) for s in gets]
        for s in gets:
            s.close()
    except OSError as exc:
        out['error'] = str(exc)
    st['fetching'] = False
    record(f'{key}-http', out)


class Handler(BaseHTTPRequestHandler):
    protocol_version = 'HTTP/1.1'

    def log_message(self, fmt, *args):
        pass

    def send(self, code, body, ctype='text/xml; charset="utf-8"', extra=None):
        data = body.encode() if isinstance(body, str) else body
        self.send_response(code)
        self.send_header('Content-Type', ctype)
        self.send_header('Content-Length', str(len(data)))
        for k, v in (extra or {}).items():
            self.send_header(k, v)
        self.end_headers()
        self.wfile.write(data)

    def trickle(self, body, name):
        data = body.encode()
        self.send_response(200)
        self.send_header('Content-Type', 'text/xml; charset="utf-8"')
        self.send_header('Content-Length', str(len(data)))
        self.end_headers()
        t0 = now()
        sent = 0
        why = 'all sent'
        try:
            self.wfile.flush()
            for b in data[:45]:
                self.wfile.write(bytes([b]))
                self.wfile.flush()
                sent += 1
                time.sleep(1)
            else:
                why = 'stopped at 45 bytes'
        except (BrokenPipeError, ConnectionResetError) as exc:
            why = f'the daemon closed: {exc.__class__.__name__}'
        record(name, {'what': 'trickle', 'bytes_sent': sent, 'seconds_open': round(now() - t0, 1), 'end': why})
        self.close_connection = True

    def do_GET(self):
        path = urllib.parse.urlsplit(self.path).path
        parts = path.strip('/').split('/')
        peer = self.client_address[0]
        if parts[0] == 'flood' and len(parts) >= 3:
            with lock:
                flood_counts['desc'] += 1
            n = int(parts[1])
            self.send(200, description(f'flood-{n}', udn=f'88801000-0000-4000-8000-{n:012d}', name=f'Flood {n}',
                                       control_host=None).replace(f'/d/flood-{n}/', f'/flood/{n}/'))
            return
        if parts[0] != 'd' or len(parts) < 3 or parts[1] not in DEVICES:
            self.send(404, 'not here', 'text/plain')
            return
        key = parts[1]
        record('requests', {'from': peer, 'method': 'GET', 'path': path, 'key': key})
        if parts[2] == 'desc.xml':
            if key == 'third-urlbase':
                self.send(200, description(key, base=f'http://{THIRD}:{THIRD_PORT}/d/{key}/'))
            elif key == 'third-control':
                self.send(200, description(key, control_host=f'{THIRD}:{THIRD_PORT}'))
            elif key == 'redirect-desc':
                self.send(302, '', 'text/plain', {'Location': f'http://{THIRD}:{THIRD_PORT}/d/{key}/desc.xml'})
            elif key == 'trickle-desc':
                self.trickle(description(key), 'trickle-desc')
            elif key == 'big-desc':
                self.send(200, description(key, pad=300 * 1024))
            elif key == 'gzip-desc':
                body = gzip.compress(description(key, pad=1024 * 1024).encode(), 9)
                record('gzip', {'key': key, 'wire_bytes': len(body), 'accept_encoding': self.headers.get('Accept-Encoding')})
                self.send(200, body, extra={'Content-Encoding': 'gzip'})
            elif key == 'entities-desc':
                d = description(key, name='Fixture entities-desc &l9;')
                self.send(200, d.replace('<?xml version="1.0"?>', '<?xml version="1.0"?>' + DOCTYPE.replace('<!DOCTYPE root', '<!DOCTYPE root', 1)))
            else:
                self.send(200, description(key))
            return
        if parts[2] == 'scpd':
            self.send(200, SCPD)
            return
        self.send(404, 'not here', 'text/plain')

    def do_HEAD(self):
        self.send(405, '', 'text/plain')

    def do_SUBSCRIBE(self):
        self.send(412, '', 'text/plain')

    def do_POST(self):
        path = urllib.parse.urlsplit(self.path).path
        parts = path.strip('/').split('/')
        length = int(self.headers.get('Content-Length') or 0)
        body = self.rfile.read(length).decode(errors='replace') if length else ''
        action = (self.headers.get('SOAPACTION') or '').strip('"').split('#')[-1]
        if parts[0] == 'flood':
            with lock:
                flood_counts['soap'] += 1
            self.send(200, soap_answer(action, {'Source': '', 'Sink': AVC_EU}, 'ConnectionManager'))
            return
        if parts[0] != 'd' or len(parts) < 3 or parts[1] not in DEVICES:
            self.send(404, 'not here', 'text/plain')
            return
        key, svc = parts[1], parts[2]
        dev = DEVICES[key]
        st = state[key]
        record('requests', {'from': self.client_address[0], 'method': 'POST', 'path': path, 'key': key, 'action': action})
        if action == 'GetProtocolInfo':
            if key == 'redirect-soap':
                self.send(307, '', 'text/plain', {'Location': f'http://{THIRD}:{THIRD_PORT}/d/{key}/cm'})
            elif key == 'trickle-soap':
                self.trickle(soap_answer(action, {'Source': '', 'Sink': ','.join(dev['sink'])}, 'ConnectionManager'), 'trickle-soap')
            elif key == 'big-soap':
                # Over the 256 KiB cap (8000 entries of 38 bytes, about 300 KiB)
                sink = ','.join(dev['sink'] + [f'http-get:*:audio/x-fixture-{i:05d}:*' for i in range(8000)])
                self.send(200, soap_answer(action, {'Source': '', 'Sink': sink}, 'ConnectionManager'))
            elif key == 'gzip-soap':
                # sent compressed whether or not it was asked for: small on the wire, 20 MiB of Sink once decoded
                sink = ','.join(dev['sink'] + ['http-get:*:audio/x-fixture:*'] * 700000)
                body = gzip.compress(soap_answer(action, {'Source': '', 'Sink': sink}, 'ConnectionManager').encode(), 9)
                record('gzip', {'key': key, 'wire_bytes': len(body), 'decoded_bytes': len(sink), 'accept_encoding': self.headers.get('Accept-Encoding')})
                self.send(200, body, extra={'Content-Encoding': 'gzip'})
            elif key == 'entities-soap':
                answer = soap_answer(action, {'Source': '', 'Sink': AVC_EU + ',&l9;'}, 'ConnectionManager')
                self.send(200, answer.replace('<?xml version="1.0"?>', '<?xml version="1.0"?>' + DOCTYPE.replace('root', 's:Envelope'), 1))
            else:
                self.send(200, soap_answer(action, {'Source': '', 'Sink': ','.join(dev['sink'])}, 'ConnectionManager'))
            return
        if dev.get('silent') == action:
            # never answered: the connection is held, then closed without a byte
            record(f'{key}-soap', {'action': action, 'what': 'held 15 s without an answer'})
            time.sleep(15)
            self.close_connection = True
            return
        if dev.get('garbage') == action:
            record(f'{key}-soap', {'action': action, 'what': 'answered 200 with a body that is not SOAP'})
            self.send(200, 'this is not a SOAP answer', 'text/plain')
            return
        if action == 'GetCurrentConnectionIDs':
            self.send(200, soap_answer(action, {'ConnectionIDs': '0'}, 'ConnectionManager'))
            return
        if action == 'Stop':
            st['stops'] += 1
            st['stop_event'].set()
            # P5 reuses the P2 renderer. Acknowledge Stop only after its
            # stalled GET has left the fetching state, or the next Play
            # can see the old reader and skip fetching the new URI.
            if dev.get('never_reads') and st.get('worker'):
                st['worker'].join(timeout=2)
                if st['worker'].is_alive():
                    record(f'{key}-soap', {'action': action, 'error': 'old reader did not stop'})
                    self.send(500, soap_fault(501, 'Reader still active'))
                    return
                record(f'{key}-soap', {'action': action, 'old_reader_stopped': True})
            first = st['stops'] == 1
            if first and dev.get('first_stop') == 501:
                self.send(500, soap_fault(501, 'Action Failed'))
            elif first and dev.get('first_stop') == 701:
                self.send(500, soap_fault(701, 'Transition not available'))
            else:
                self.send(200, soap_answer(action, {}))
            return
        if action == 'SetAVTransportURI':
            if key == 'sink-wildcard':
                self.send(500, soap_fault(714, 'Illegal MIME-type'))
                return
            start = body.find('<CurrentURI>')
            st['uri'] = body[start + 12:body.find('</CurrentURI>')] if start >= 0 else None
            record(f'{key}-soap', {'action': action, 'uri': st['uri'], 'metadata_bytes': len(body)})
            self.send(200, soap_answer(action, {}))
            return
        if action == 'Play':
            st['playing_since'] = None
            if dev.get('play_fault'):
                self.send(500, soap_fault(dev['play_fault'], 'Action Failed'))
                return
            if dev.get('fetch') and st['uri'] and not st['fetching']:
                worker = threading.Thread(target=many_conns if dev.get('many_conns') else fetcher, args=(key, st['uri']), daemon=True)
                st['worker'] = worker
                worker.start()
            self.send(200, soap_answer(action, {}))
            return
        if action == 'GetTransportInfo':
            if 'state' in dev:
                s, status = dev['state']
            elif st.get('paused'):
                s, status = 'PAUSED_PLAYBACK', 'OK'
            elif st.get('stalled_now'):
                s, status = 'TRANSITIONING', 'OK'
            else:
                s, status = ('PLAYING' if st['fetching'] and st['got'] > 0 else 'TRANSITIONING' if st['uri'] else 'STOPPED'), 'OK'
                if s == 'PLAYING' and dev.get('closes_after'):
                    st['playing_since'] = st['playing_since'] or now()
                    if now() - st['playing_since'] > dev['closes_after']:
                        s = 'STOPPED'
                        record(f'{key}-soap', {'action': action, 'what': f"said STOPPED after {dev['closes_after']} s of playing"})
            self.send(200, soap_answer(action, {'CurrentTransportState': s, 'CurrentTransportStatus': status, 'CurrentSpeed': '1'}))
            return
        if action == 'GetPositionInfo':
            self.send(200, soap_answer(action, {'Track': '1', 'TrackDuration': '0:00:00', 'RelTime': '0:00:00', 'AbsTime': '0:00:00',
                                                'RelCount': '0', 'AbsCount': '0', 'TrackMetaData': '', 'TrackURI': st['uri'] or ''}))
            return
        if svc == 'rc':
            self.send(200, soap_answer(action, {}, 'RenderingControl'))
            return
        self.send(500, soap_fault(401, 'Invalid Action'))


class ThirdHandler(BaseHTTPRequestHandler):
    """The third address: whatever reaches it is recorded; it answers as a renderer would, so a daemon that follows a set
    there gets an answer and goes on (the red's evidence)."""
    protocol_version = 'HTTP/1.1'

    def log_message(self, fmt, *args):
        pass

    def answer(self):
        length = int(self.headers.get('Content-Length') or 0)
        if length:
            self.rfile.read(length)
        path = urllib.parse.urlsplit(self.path).path
        record('third', {'from': self.client_address[0], 'method': self.command, 'path': path,
                         'action': (self.headers.get('SOAPACTION') or '').strip('"').split('#')[-1]})
        parts = path.strip('/').split('/')
        key = parts[1] if len(parts) > 1 else ''
        if self.command == 'GET' and path.endswith('desc.xml'):
            data = description(key, control_host=f'{THIRD}:{THIRD_PORT}').encode()
        else:
            data = soap_answer('GetProtocolInfo', {'Source': '', 'Sink': AVC_EU}, 'ConnectionManager').encode()
        self.send_response(200)
        self.send_header('Content-Type', 'text/xml; charset="utf-8"')
        self.send_header('Content-Length', str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    do_GET = answer
    do_POST = answer


def ssdp_socket(bind_addr):
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.setsockopt(socket.IPPROTO_IP, socket.IP_MULTICAST_IF, socket.inet_aton(SET))
    s.setsockopt(socket.IPPROTO_IP, socket.IP_MULTICAST_TTL, 2)
    s.bind((bind_addr, 0))
    return s


def notify(sock, uuid, location, nts='ssdp:alive'):
    nt = 'urn:schemas-upnp-org:device:MediaRenderer:1'
    msg = (f'NOTIFY * HTTP/1.1\r\nHOST: 239.255.255.250:1900\r\nCACHE-CONTROL: max-age=1800\r\nLOCATION: {location}\r\nNT: {nt}\r\n'
           f'NTS: {nts}\r\nSERVER: Linux/7 UPnP/1.0 row888-fixture/1\r\nUSN: uuid:{uuid}::{nt}\r\n\r\n')
    sock.sendto(msg.encode(), GROUP)


def location(key):
    return f'http://{SET}:{PORT}/d/{key}/desc.xml'


def announcer():
    s = ssdp_socket(SET)
    for _ in range(3):
        for key in DEVICES:
            notify(s, uuid_of(key), location(key))
        time.sleep(0.5)
    while True:
        time.sleep(20)
        for key in DEVICES:
            notify(s, uuid_of(key), location(key))


def responder():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    if hasattr(socket, 'SO_REUSEPORT'):
        s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEPORT, 1)
    try:
        s.bind(('', 1900))
        s.setsockopt(socket.IPPROTO_IP, socket.IP_ADD_MEMBERSHIP, socket.inet_aton(GROUP[0]) + socket.inet_aton(SET))
    except OSError as exc:
        record('ssdp', {'what': f'no M-SEARCH answers: port 1900 could not be bound ({exc}); announcements only'})
        return
    reply = ssdp_socket(SET)
    while True:
        data, addr = s.recvfrom(4096)
        text = data.decode(errors='replace')
        if not text.startswith('M-SEARCH'):
            continue
        st = next((l.split(':', 1)[1].strip() for l in text.split('\r\n') if l.lower().startswith('st:')), '')
        if st not in ('ssdp:all', 'upnp:rootdevice') and not st.startswith('urn:schemas-upnp-org:device:MediaRenderer:'):
            continue
        for key in DEVICES:
            nt = 'urn:schemas-upnp-org:device:MediaRenderer:1'
            msg = (f'HTTP/1.1 200 OK\r\nCACHE-CONTROL: max-age=1800\r\nEXT:\r\nLOCATION: {location(key)}\r\nSERVER: Linux/7 UPnP/1.0 row888-fixture/1\r\n'
                   f'ST: {nt}\r\nUSN: uuid:{uuid_of(key)}::{nt}\r\n\r\n')
            reply.sendto(msg.encode(), addr)


def commands():
    os.makedirs(CTL, exist_ok=True)
    done = set()
    while True:
        # every 10 ms: row B5 sends a goodbye within the tenth of a second between a Throw's start and its stream's start
        time.sleep(0.01)
        for name in sorted(os.listdir(CTL)):
            if name in done or name.startswith('tv-'):
                continue
            done.add(name)
            try:
                if name.startswith('byebye-foreign'):
                    s = ssdp_socket(FOREIGN)
                    notify(s, GMR_UUID, f'http://{SET}:49494/description.xml', 'ssdp:byebye')
                    record('commands', {'command': name, 'what': f'a byebye for {GMR_UUID} sent from {FOREIGN}'})
                elif name.startswith('byebye-key-') or name.startswith('byeflood-'):
                    # byebye-key-KEY or byebye-key-N-KEY (an attempt's number first), byeflood-KEY
                    rest = name.split('-', 2)[2] if name.startswith('byebye-key-') else name.split('-', 1)[1]
                    key = rest.split('-', 1)[1] if rest.split('-', 1)[0].isdigit() else rest
                    if key not in DEVICES:
                        record('commands', {'command': name, 'what': f'no set {key}'})
                        continue
                    s = ssdp_socket(SET)
                    n = 1000 if name.startswith('byeflood-') else 1
                    t0 = now()
                    for _ in range(n):
                        notify(s, uuid_of(key), location(key), 'ssdp:byebye')
                    record('commands', {'command': name, 'what': f'{n} byebye for {key} ({uuid_of(key)}) sent from {SET}', 'at': round(t0, 3),
                                        'seconds': round(now() - t0, 3)})
                elif name.startswith('flood-bye'):
                    s = ssdp_socket(SET)
                    for n in range(1000):
                        notify(s, f'88801000-0000-4000-8000-{n:012d}', f'http://{SET}:{PORT}/flood/{n}/desc.xml', 'ssdp:byebye')
                    record('commands', {'command': name, 'what': 'a byebye for each of the 1000 flooded renderers, from ' + SET})
                elif name.startswith('byebye-own'):
                    s = ssdp_socket(SET)
                    notify(s, GMR_UUID, f'http://{SET}:49494/description.xml', 'ssdp:byebye')
                    record('commands', {'command': name, 'what': f'a byebye for {GMR_UUID} sent from {SET}'})
                elif name.startswith('pause-') or name.startswith('resume-'):
                    key = name.split('-', 1)[1].rsplit('.', 1)[0]
                    if key in state:
                        state[key]['paused'] = name.startswith('pause-')
                    record('commands', {'command': name, 'what': f"{key} {'paused' if name.startswith('pause-') else 'plays again'}"})
                elif name.startswith('flood-counts'):  # before 'flood', which would match it too (flood-bye is handled above)
                    record('commands', {'command': name, 'flood_counts': dict(flood_counts)})
                elif name.startswith('flood'):
                    s = ssdp_socket(SET)
                    t0 = now()
                    for n in range(1000):
                        notify(s, f'88801000-0000-4000-8000-{n:012d}', f'http://{SET}:{PORT}/flood/{n}/desc.xml')
                    record('commands', {'command': name, 'what': '1000 announcements of distinct media renderers sent from ' + SET,
                                        'seconds': round(now() - t0, 3)})
            except Exception as exc:  # one bad command never stops the others
                record('commands', {'command': name, 'error': f'{exc.__class__.__name__}: {exc}'})


def main():
    os.makedirs(LOG_DIR, exist_ok=True)
    record('fixture', {'what': 'start', 'devices': {k: uuid_of(k) for k in DEVICES}, 'only': ONLY, 'port': PORT})
    with open(os.path.join(LOG_DIR, f'devices-{ONLY or "main"}.json'), 'w') as f:
        json.dump({k: {'uuid': uuid_of(k), 'name': name_of(k), **{x: y for x, y in v.items() if x != 'sink'}, 'sink': v['sink'][:3]}
                   for k, v in DEVICES.items()}, f, indent=1)
    server = ThreadingHTTPServer((SET, PORT), Handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    if not ONLY:
        third = ThreadingHTTPServer((THIRD, THIRD_PORT), ThirdHandler)
        threading.Thread(target=third.serve_forever, daemon=True).start()
        threading.Thread(target=commands, daemon=True).start()
    threading.Thread(target=responder, daemon=True).start()
    announcer()


if __name__ == '__main__':
    main()
