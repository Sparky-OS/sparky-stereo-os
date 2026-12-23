#!/usr/bin/python3 -I
# Row 888: read back what a renderer received. From a tcpdump capture (Ethernet link type, as `tcpdump -i lo` writes):
# every TCP connection to the stream port, the request each one carried (method, path, DLNA headers, Range), the
# answer's headers, and the body of the longest answer written to a file. Then that body as MPEG-TS, parsed here
# (not by FFmpeg): PAT, PMT and stream types, the video's PES times (frame rate held), IDR pictures, and every H.264
# frame packing arrangement SEI (payload type 45, H.264 V16 D.1.26 syntax, D.2.26 semantics) with its fields.
# Continuation 2: each picture's arrival time is read from the capture (the time of the TCP segment that carried its first
# byte), so a switch's time can be put against the next key frame and its SEI (--switch-at T:to3d or T:to2d, T in Unix
# seconds); the frame steps are reported as measured (mean, shortest, longest), from the PTS and from the arrival times;
# the first sequence parameter set gives the raster (H.264 7.3.2.1.1, our own reader), and the first audio PES the
# sound (AC-3 bsi acmod and lfeon, ATSC A/52 5.4.2; AAC ADTS channel_configuration, ISO/IEC 13818-7 6.2.1).
# Usage: readback.py CAPTURE.pcap PORT OUT_DIR [--expect-sei TYPE:CONTENT | --expect-last-sei TYPE:CONTENT | --expect-no-sei]
#        [--fps N] [--min-seconds N] [--switch-at T:to3d|T:to2d] [--size WxH] [--sound ac3-6|aac-2] [--from T]
#        (--from T: only the pictures that arrived from Unix time T on are judged; needs a capture)
#        [--remakes THROWD_LOG [--encoder NAME] [--expect READY|REFUSED|PROCESSOR]]
#        readback.py --ts FILE.ts [same expectations]        (a transport stream file, no capture: no arrival times)
#        readback.py --pictures PICTURES.jsonl --remakes THROWD_LOG [--encoder NAME] [--expect WORD]        (the pace alone, judged again
#        from a kept run; transport-stream.json beside the pictures tells how many arrived before the judged part)
# --remakes: with NVENC, KPipeWire makes its encoder again once in a stream, when the card's conversion is ready ("The card's
# conversion is settled - remaking the encoder" in the daemon's log), and no picture leaves until the new one gives its first
# (67 to 405 ms measured, longer under load). That one step is reported by its name and may take up to 1 s; every other step
# stays under 250 ms, and a second remake in one stream, or one that names no encoder again within 2 s, is a fault.
# Of an NVENC stream it also says who converted its pictures, on a line of its own, apart from the rate, and that line says only
# what the log proves. READY: the conversion was ready before the stream's encoder was made, or the encoder that began on the
# processor was made again once it was; the card's and the processor's pictures are counted (a READY stream may be mostly the
# processor's: the share is on that line, and the card's rate below it is over the card's pictures alone). REFUSED, with the
# reason, and no count: a refusal can come after pictures the card made. THE PROCESSOR ASKED FOR. A row passes on the one of these
# three that it expects, --expect READY, REFUSED or PROCESSOR; without --expect it expects READY.
# These never pass, since such a stream says nothing about the card's path. NOT SETTLED: the stream ended before the conversion it
# waited for was ready. NOT REMADE: it was ready and the encoder was not made again. NO PICTURE: it was made again and none of its
# pictures arrived after the daemon named it. CANNOT BE TOLD: the log does not say, or its lines may be another stream's.
# Each stream is judged by its own lines, and a refusal in one does not colour the next. KPipeWire's lines name no stream, so the
# stream's own are those from its "Setting up stream" to the next "finished", and they cannot be told from another's when: another
# stream is open at its set-up or is set up before its end; a "finished" stands where no stream is open, or before the encoder of
# the open one was made ("finished without a stream" is another line and ends none); the log begins after a stream did; pictures
# go on for more than 1 s after the stream's "finished"; the daemon names the encoders of two devices in it; a line of the encoder
# up to its end is none of those KPipeWire writes (torn by another program's line, or new).
# Not seen: a line torn before the name of its category; an unseen stream that never finishes in the log and is the same device's.
# --encoder: the encoder the row asked for; the stream fails when the daemon's log names another one, with both names. A stream that
# names two encoders fails without it too, and one for which NVENC was forced or named has a verdict on the card.
# Without a capture there is no clock to put a step against the log, so --ts takes no --remakes.
# Prints one line per check and a verdict line; exits 0 only when every check passes.
import datetime
import json
import os
import re
import struct
import sys


def fail(msg):
    print(f"error: {msg}")
    sys.exit(2)


# ---------------------------------------------------------------- capture
def read_pcap(path):
    with open(path, 'rb') as f:
        data = f.read()
    if len(data) < 24:
        fail(f"{path}: too short for a pcap header")
    magic = data[:4]
    if magic == b'\xd4\xc3\xb2\xa1':
        endian, nano = '<', False
    elif magic == b'\xa1\xb2\xc3\xd4':
        endian, nano = '>', False
    elif magic == b'\x4d\x3c\xb2\xa1':
        endian, nano = '<', True
    elif magic == b'\xa1\xb2\x3c\x4d':
        endian, nano = '>', True
    else:
        fail(f"{path}: not a pcap file (magic {magic.hex()})")
    linktype = struct.unpack(endian + 'I', data[20:24])[0]
    if linktype != 1:
        fail(f"{path}: link type {linktype}, this reader takes Ethernet (1) only")
    off = 24
    packets = []
    while off + 16 <= len(data):
        sec, frac, incl, _orig = struct.unpack(endian + 'IIII', data[off:off + 16])
        off += 16
        frame = data[off:off + incl]
        off += incl
        packets.append((sec + frac / (1e9 if nano else 1e6), frame))
    return packets


def tcp_segments(packets):
    for t, frame in packets:
        if len(frame) < 14 or frame[12:14] != b'\x08\x00':
            continue
        ip = frame[14:]
        if len(ip) < 20 or ip[0] >> 4 != 4 or ip[9] != 6:
            continue
        ihl = (ip[0] & 15) * 4
        total = struct.unpack('>H', ip[2:4])[0]
        src = '.'.join(str(b) for b in ip[12:16])
        dst = '.'.join(str(b) for b in ip[16:20])
        tcp = ip[ihl:total]
        if len(tcp) < 20:
            continue
        sport, dport, seq = struct.unpack('>HHI', tcp[:8])
        doff = (tcp[12] >> 4) * 4
        flags = tcp[13]
        yield t, src, sport, dst, dport, seq, flags, tcp[doff:]


def reassemble(segments, port):
    # one entry per connection to PORT: the client's bytes and the server's bytes, each in sequence order
    conns = {}
    for t, src, sport, dst, dport, seq, flags, payload in segments:
        if dport == port:
            key, side = (dst, dport, src, sport), 'client'
        elif sport == port:
            key, side = (src, sport, dst, dport), 'server'
        else:
            continue
        c = conns.setdefault(key, {'first': t, 'last': t, 'client': {}, 'server': {}, 'syn': {}})
        c['last'] = t
        if flags & 0x02:  # SYN: the next byte is seq + 1
            c['syn'][side] = seq + 1
        if payload:
            if seq not in c[side]:
                c[side][seq] = payload
                c.setdefault(side + '_t', {})[seq] = t
    out = []
    for key, c in sorted(conns.items(), key=lambda kv: kv[1]['first']):
        streams = {}
        for side in ('client', 'server'):
            segs = c[side]
            if not segs:
                streams[side] = (b'', 0, [])
                continue
            start = c['syn'].get(side, min(segs))
            times = c.get(side + '_t', {})
            arrivals = []
            buf = bytearray()
            expected = start
            gaps = 0
            for seq in sorted(segs, key=lambda s: (s - start) & 0xffffffff):
                rel = (seq - start) & 0xffffffff
                have = len(buf)
                piece = segs[seq]
                if rel > have:
                    gaps += rel - have
                    buf.extend(b'\0' * (rel - have))
                    have = rel
                if rel + len(piece) > have:
                    arrivals.append((have, times.get(seq, c['first'])))
                    buf.extend(piece[have - rel:])
            streams[side] = (bytes(buf), gaps, arrivals)
        out.append({'server': f"{key[0]}:{key[1]}", 'client': f"{key[2]}:{key[3]}", 'first': c['first'], 'last': c['last'],
                    'request': streams['client'][0], 'response': streams['server'][0], 'gaps': streams['server'][1],
                    'arrivals': streams['server'][2]})
    return out


def split_http(raw):
    end = raw.find(b'\r\n\r\n')
    if end < 0:
        return raw.decode('latin-1', 'replace'), b''
    return raw[:end].decode('latin-1', 'replace'), raw[end + 4:]


# ---------------------------------------------------------------- transport stream
def ts_packets(body):
    size = None
    for candidate in (188, 192):
        lead = 4 if candidate == 192 else 0
        if len(body) >= candidate * 3 and all(body[lead + i * candidate] == 0x47 for i in range(3)):
            size = candidate
            break
    if size is None:
        return None, []
    lead = 4 if size == 192 else 0
    pkts = []
    for i in range(0, len(body) - size + 1, size):
        p = body[i + lead:i + lead + 188]
        if p[0] != 0x47:
            continue
        pkts.append((i, p))
    return size, pkts


def payload_of(p):
    afc = (p[3] >> 4) & 3
    off = 4
    if afc & 2:
        off += 1 + p[4]
    if not afc & 1 or off > 188:
        return b''
    return p[off:]


def parse_psi(section_bytes):
    # pointer field, then one section
    if not section_bytes:
        return None
    ptr = section_bytes[0]
    s = section_bytes[1 + ptr:]
    if len(s) < 3:
        return None
    length = ((s[1] & 0x0f) << 8) | s[2]
    return s[:3 + length]


class Bits:
    def __init__(self, data):
        self.d = data
        self.pos = 0

    def u(self, n):
        v = 0
        for _ in range(n):
            byte = self.d[self.pos >> 3]
            v = (v << 1) | ((byte >> (7 - (self.pos & 7))) & 1)
            self.pos += 1
        return v

    def ue(self):
        zeros = 0
        while self.u(1) == 0:
            zeros += 1
            if zeros > 31:
                raise ValueError('bad exp-Golomb code')
        return (1 << zeros) - 1 + (self.u(zeros) if zeros else 0)


def unescape(nal):
    out = bytearray()
    zeros = 0
    for b in nal:
        if zeros >= 2 and b == 3:
            zeros = 0
            continue
        out.append(b)
        zeros = zeros + 1 if b == 0 else 0
    return bytes(out)


def nals(es):
    i = 0
    starts = []
    n = len(es)
    while i + 3 <= n:
        if es[i] == 0 and es[i + 1] == 0 and es[i + 2] == 1:
            starts.append(i + 3)
            i += 3
        else:
            i += 1
    for k, s in enumerate(starts):
        e = starts[k + 1] - 3 if k + 1 < len(starts) else n
        while e > s and es[e - 1] == 0:
            e -= 1
        yield es[s:e]


def frame_packing_messages(sei_rbsp):
    # SEI messages (H.264 7.3.2.3.1): payload type and size coded with 0xFF runs
    msgs = []
    i = 0
    while i < len(sei_rbsp) and not (sei_rbsp[i] == 0x80 and i == len(sei_rbsp) - 1):
        ptype = 0
        while sei_rbsp[i] == 0xff:
            ptype += 255
            i += 1
        ptype += sei_rbsp[i]
        i += 1
        psize = 0
        while sei_rbsp[i] == 0xff:
            psize += 255
            i += 1
        psize += sei_rbsp[i]
        i += 1
        payload = sei_rbsp[i:i + psize]
        i += psize
        if ptype == 45:
            b = Bits(payload)
            m = {'frame_packing_arrangement_id': b.ue(), 'frame_packing_arrangement_cancel_flag': b.u(1)}
            if not m['frame_packing_arrangement_cancel_flag']:
                m['frame_packing_arrangement_type'] = b.u(7)
                m['quincunx_sampling_flag'] = b.u(1)
                m['content_interpretation_type'] = b.u(6)
                m['spatial_flipping_flag'] = b.u(1)
                m['frame0_flipped_flag'] = b.u(1)
                m['field_views_flag'] = b.u(1)
                m['current_frame_is_frame0_flag'] = b.u(1)
                m['frame0_self_contained_flag'] = b.u(1)
                m['frame1_self_contained_flag'] = b.u(1)
                if not m['quincunx_sampling_flag'] and m['frame_packing_arrangement_type'] != 5:
                    for name in ('frame0_grid_position_x', 'frame0_grid_position_y', 'frame1_grid_position_x', 'frame1_grid_position_y'):
                        m[name] = b.u(4)
                m['frame_packing_arrangement_reserved_byte'] = b.u(8)
                m['frame_packing_arrangement_repetition_period'] = b.ue()
            m['frame_packing_arrangement_extension_flag'] = b.u(1)
            msgs.append(m)
    return msgs


def arrival_function(arrivals, offset):
    """The capture time of the byte at OFFSET of the body (arrivals: the response's byte offset of each segment, its time)."""
    import bisect
    starts = [a[0] for a in arrivals]

    def at(body_offset):
        i = bisect.bisect_right(starts, offset + body_offset) - 1
        return arrivals[i][1] if i >= 0 else None
    return at


def se(b):
    v = b.ue()
    return (v + 1) // 2 if v & 1 else -(v // 2)


def sps_size(rbsp):
    """H.264 V16 7.3.2.1.1 seq_parameter_set_data, as far as the cropped frame size."""
    b = Bits(rbsp)
    profile = b.u(8)
    b.u(8)
    b.u(8)
    b.ue()
    chroma = 1
    if profile in (100, 110, 122, 244, 44, 83, 86, 118, 128, 138, 139, 134, 135):
        chroma = b.ue()
        if chroma == 3:
            b.u(1)
        b.ue()
        b.ue()
        b.u(1)
        if b.u(1):
            for i in range(8 if chroma != 3 else 12):
                if b.u(1):
                    last, nxt = 8, 8
                    for _ in range(16 if i < 6 else 64):
                        if nxt:
                            nxt = (last + se(b) + 256) % 256
                        last = nxt or last
    b.ue()
    poc = b.ue()
    if poc == 0:
        b.ue()
    elif poc == 1:
        b.u(1)
        se(b)
        se(b)
        for _ in range(b.ue()):
            se(b)
    b.ue()
    b.u(1)
    w_mbs = b.ue() + 1
    h_units = b.ue() + 1
    frame_mbs_only = b.u(1)
    if not frame_mbs_only:
        b.u(1)
    b.u(1)
    w, h = w_mbs * 16, h_units * 16 * (2 - frame_mbs_only)
    if b.u(1):
        cl, cr, ct, cb = b.ue(), b.ue(), b.ue(), b.ue()
        sub_w = 2 if chroma in (1, 2) else 1
        sub_h = (2 if chroma == 1 else 1) * (2 - frame_mbs_only)
        w -= sub_w * (cl + cr)
        h -= sub_h * (ct + cb)
    return {'profile_idc': profile, 'width': w, 'height': h, 'frame_mbs_only_flag': frame_mbs_only}


def audio_info(stream_type, es):
    """The first audio frame's channels: AC-3 (sync 0x0B77; A/52 5.4.2 acmod, lfeon) or AAC ADTS (0xFFF sync)."""
    if stream_type in (0x81, 0x06) or es[:2] == b'\x0b\x77':
        i = es.find(b'\x0b\x77')
        if i < 0 or len(es) < i + 8:
            return {'codec': 'unknown'}
        b = Bits(es[i + 5:i + 9])  # syncinfo is 5 bytes (syncword 16, crc1 16, fscod 2, frmsizecod 6): bsi starts at byte 5
        b.u(5)  # bsid
        b.u(3)  # bsmod
        acmod = b.u(3)
        if acmod & 1 and acmod != 1:
            b.u(2)
        if acmod & 4:
            b.u(2)
        if acmod == 2:
            b.u(2)
        lfe = b.u(1)
        channels = {0: 2, 1: 1, 2: 2, 3: 3, 4: 3, 5: 4, 6: 4, 7: 5}[acmod] + lfe
        return {'codec': 'ac3', 'acmod': acmod, 'lfeon': lfe, 'channels': channels}
    if stream_type == 0x0f:
        i = 0
        while i + 7 <= len(es) and not (es[i] == 0xff and es[i + 1] & 0xf0 == 0xf0):
            i += 1
        if i + 7 > len(es):
            return {'codec': 'aac'}
        cfg = ((es[i + 2] & 1) << 2) | (es[i + 3] >> 6)
        return {'codec': 'aac', 'channel_configuration': cfg, 'channels': {1: 1, 2: 2, 3: 3, 4: 4, 5: 5, 6: 6, 7: 8}.get(cfg)}
    return {'codec': f'stream_type 0x{stream_type:02x}'}


def read_ts(body, at=None, from_t=None):
    size, pkts = ts_packets(body)
    if size is None:
        return {'error': 'no MPEG-TS sync bytes at 188 or 192 byte spacing'}
    pmt_pid = None
    streams = {}
    pes = {}
    pes_t = {}
    for off, p in pkts:
        pid = ((p[1] & 0x1f) << 8) | p[2]
        pusi = bool(p[1] & 0x40)
        pl = payload_of(p)
        if pid == 0 and pusi and pmt_pid is None:
            s = parse_psi(pl)
            if s and s[0] == 0:
                for j in range(8, len(s) - 4, 4):
                    prog = (s[j] << 8) | s[j + 1]
                    if prog:
                        pmt_pid = ((s[j + 2] & 0x1f) << 8) | s[j + 3]
                        break
            continue
        if pid == pmt_pid and pusi and not streams:
            s = parse_psi(pl)
            if s and s[0] == 2:
                pinfo = ((s[10] & 0x0f) << 8) | s[11]
                j = 12 + pinfo
                while j + 5 <= len(s) - 4:
                    st = s[j]
                    epid = ((s[j + 1] & 0x1f) << 8) | s[j + 2]
                    eslen = ((s[j + 3] & 0x0f) << 8) | s[j + 4]
                    streams[epid] = st
                    j += 5 + eslen
            continue
        if pid in streams:
            if pusi:
                pes.setdefault(pid, []).append(bytearray(pl))
                pes_t.setdefault(pid, []).append(at(off) if at else None)
            elif pes.get(pid):
                pes[pid][-1].extend(pl)
    result = {'packet_size': size, 'packets': len(pkts), 'pmt_pid': pmt_pid,
              'streams': {str(pid): f"0x{st:02x}" for pid, st in streams.items()}}
    video = [pid for pid, st in streams.items() if st == 0x1b]
    result['audio_stream_types'] = sorted(f"0x{st:02x}" for pid, st in streams.items() if st != 0x1b)
    if not video:
        result['error'] = 'no H.264 stream (stream_type 0x1b) in the PMT'
        return result
    vpid = video[0]
    audio = [pid for pid, st in streams.items() if st != 0x1b]
    if audio and pes.get(audio[0]):
        unit = pes[audio[0]][0]
        if len(unit) >= 9:
            result['audio'] = audio_info(streams[audio[0]], bytes(unit[9 + unit[8]:]))
    units = []
    sps = None
    for unit, arrived in zip(pes.get(vpid, []), pes_t.get(vpid, [])):
        if len(unit) < 9 or unit[:3] != b'\0\0\1':
            continue
        flags = unit[7]
        hlen = unit[8]
        pts = None
        if flags & 0x80 and len(unit) >= 14:
            b = unit[9:14]
            pts = ((b[0] >> 1) & 7) << 30 | b[1] << 22 | (b[2] >> 1) << 15 | b[3] << 7 | b[4] >> 1
        es = bytes(unit[9 + hlen:])
        types = []
        fp = []
        for nal in nals(es):
            if not nal:
                continue
            t = nal[0] & 0x1f
            types.append(t)
            if t == 6:
                try:
                    fp.extend(frame_packing_messages(unescape(nal[1:])))
                except (IndexError, ValueError) as e:
                    fp.append({'parse_error': str(e)})
            if t == 7 and sps is None:
                try:
                    sps = sps_size(unescape(nal[1:]))
                except (IndexError, ValueError) as e:
                    sps = {'parse_error': str(e)}
        units.append({'pts': pts, 'idr': 5 in types, 'nal_types': types, 'frame_packing': fp, 't': arrived})
    result['sps'] = sps
    result['_first'] = next((u['t'] for u in units if u['t'] is not None), None)
    result['_earlier'] = []
    if from_t is not None:
        # judged from a moment on (--from): the pictures that arrived before it are counted apart
        result['pictures_before_from'] = sum(1 for u in units if u['t'] is not None and u['t'] < from_t)
        result['_earlier'] = [(u['t'], u['idr']) for u in units if u['t'] is not None and u['t'] < from_t]
        units = [u for u in units if u['t'] is None or u['t'] >= from_t]
    result['_units'] = units
    result['video_pid'] = vpid
    result['access_units'] = len(units)
    result['idr_units'] = sum(1 for u in units if u['idr'])
    pts = [u['pts'] for u in units if u['pts'] is not None]
    if len(pts) >= 2:
        deltas = [(b - a) & ((1 << 33) - 1) for a, b in zip(pts, pts[1:])]
        span = (pts[-1] - pts[0]) & ((1 << 33) - 1)
        result['pts_span_seconds'] = round(span / 90000, 3)
        result['frames_per_second'] = round((len(pts) - 1) / (span / 90000), 3) if span else None
        result['pts_delta_min_max_ticks'] = [min(deltas), max(deltas)]
        result['pts_step_ms'] = {'mean': round(span / 90 / (len(pts) - 1), 2), 'shortest': round(min(deltas) / 90, 2),
                                 'longest': round(max(deltas) / 90, 2)}
    ts = [u['t'] for u in units if u['t'] is not None]
    if len(ts) >= 2:
        steps = [b - a for a, b in zip(ts, ts[1:])]
        result['arrival_step_ms'] = {'mean': round((ts[-1] - ts[0]) * 1000 / (len(ts) - 1), 2), 'shortest': round(min(steps) * 1000, 2),
                                     'longest': round(max(steps) * 1000, 2)}
    result['units_with_frame_packing'] = sum(1 for u in units if u['frame_packing'])
    result['idr_units_with_frame_packing'] = sum(1 for u in units if u['idr'] and u['frame_packing'])
    seen = []
    for u in units:
        for m in u['frame_packing']:
            if m not in seen:
                seen.append(m)
    result['frame_packing_messages_distinct'] = seen
    # the order in which IDR pictures carried a mark or none: shows a 2D start and a later switch
    result['idr_marks_in_order'] = ''.join('M' if u['frame_packing'] else '-' for u in units if u['idr'])
    idrs = [u for u in units if u['idr']]
    result['last_idr_frame_packing'] = idrs[-1]['frame_packing'] if idrs else []
    return result


# ---------------------------------------------------------------- pace
REMAKE, REMADE = "The card's conversion is settled - remaking the encoder", ' is encoded by '
REMADE_WITHIN = 2.0  # seconds; the line that names the encoder came 92, 244 and 333 ms after the remake's in streams that were well


CATEGORY = 'kpipewire_record_logging: '
SETUP, PREPARING, READY, REFUSED = 'Setting up stream', "conversion for NVENC is being prepared", "conversion for NVENC is ready", "conversion for NVENC is refused"
PROCESSOR = 'The picture for NVENC is converted on the processor, not on the card:'
FINISHED = 'finished'  # the whole line: "finished without a stream" ends none
OPTIONS = 'Using encoding options'  # written when an encoder is made
FORCED, NO_ENCODER = 'Forcing encoder to', 'No encoder could be created'
NAMING = re.compile(r'org\.sparky\.throw: the picture for "(.*)" is encoded by "([^"]+)"')
ON_THE_WAY = 1.0  # seconds a picture may arrive after its stream finished; in 30 kept streams the last came 7 to 209 ms before it
# Every line KPipeWire writes under CATEGORY, whole (6.7.4-1+stereo3d27; words a library or a stream adds are .+). A line that is none
# of them was torn by another writer's, or is new: what it said cannot be told, so nothing is said of a stream it stands in or before.
KNOWN = re.compile('|'.join((
    r"The card's conversion for NVENC is (being prepared; the processor converts meanwhile|ready: prepared in \d+ ms, then \d+ ms|refused \(.+\))",
    r"The card's conversion is settled - remaking the encoder", re.escape(PROCESSOR) + ' .+', SETUP, 'finished( without a stream)?', OPTIONS + ': .+', FORCED + ' ".+"',
    r"A small \w+ session is kept open for this process's life, before its first stream's", r'\w+ is not used until this program is started again: .+\.',
    r'Waiting for frame queues to empty, still pending filter \d+ encode \d+', 'Source size changed from .+ to .+ - rebuilding encoder',
    'Video filter failed; switching this stream to software encoding', "The program's event loop is gone: ending the stream without it",
    "Failed to (remake the encoder once the card's conversion was settled|recreate encoder after size change|submit frame for filtering|create (the buffer filter|DRM frames context))",
    'Failed to (create (DRM device. Error|the audio (buffer|format|mix) filter:)|end audio input:|link audio .+:|set up the requested audio stream|submit audio frame for filtering:) .+',
    'Failed (creating|configuring) filter graph(: .+)?', 'Failed (initializing DRM frames context|receiving filtered (audio )?frame:|sending frame for encoding) .+',
    'Could not (allocate (audio|video) codec context|create (buffer output filter|filter graph)|set up the producing thread|write trailer)',
    'Could not (create audio buffer output filter:|deduce output format from file: using WebM.|open|retain DMA-BUF for encoding:) .+',
    'Error (encoding|occurred when|sending|while writing) .+: .+', '(Encode queue is full, discarding filtered|Filter queue is full, dropping) frame .+',
    r'(VAAPI|[\w-]+) codec not found', r'"?\w+_nvenc"? .+', NO_ENCODER, 'No shared CUDA device for the NVIDIA encoders: .+',
    'Hardware encoding is not supported on this device.', 'Requested size .+', "The compositor's stream has ended.*", 'While the stream was ending: .+', 'Unknown encoder type .+',
    'The recording format cannot store a stereo video layout: .+', 'Maxmimum pending frame count of .+', 'Changing color range after encoding has started is not supported',
    'Cannot start recording on a stream without a node ID', 'NVENC unavailable: .+', 'could not set stream up', 'failed to set up stream for .+', 'pts:.+')))
ENCODER = 'the encoder is the one asked for'
# what --expect names, and what happened in the stream, in the words of its check's line
EXPECT = {'READY': 'READY', 'REFUSED': 'REFUSED', 'PROCESSOR': 'THE PROCESSOR ASKED FOR'}
UNTOLD = 'CANNOT BE TOLD'
HAPPENED = {'READY': "the card's conversion settled and the encoder followed", 'REFUSED': "the card's conversion was refused and the processor converted",
            'THE PROCESSOR ASKED FOR': "the card's conversion was switched off and the processor converted", 'NOT SETTLED': "the card's conversion did not settle in this stream",
            'NOT REMADE': "the card's conversion settled and the encoder did not follow", 'NO PICTURE': "the card's conversion settled and no picture of its encoder arrived"}
COUNTED = 'READY', 'NOT SETTLED', 'NOT REMADE', 'NO PICTURE'  # the verdicts whose count of the card's pictures the log proves


class Stream:
    """what the daemon's log says of the one stream whose pictures arrived from first to last (Unix seconds).

    KPipeWire's lines name no stream, so the stream's own lines are those from its "Setting up stream" to the next "finished". At
    every encoder it makes for NVENC it says, in this order: the processor was asked for or has to do (PROCESSOR, with the reason),
    or the card's conversion is being prepared (PREPARING), or, where the card converts, nothing; then its OPTIONS. It says once in a
    process that the preparation is READY or REFUSED, when an encoder that is made, or one that waits for it, asks: a READY between a
    stream's set-up and its first OPTIONS is the answer to its own question. A stream that began with PREPARING gets the card only by
    a REMAKE. faults: [(the check that fails, why)] where the lines cannot be this one stream's alone; then no verdict stands on them."""

    def __init__(self, path, first, last):
        self.prepared = self.ready = self.refused = self.reason = self.remade = self.again = self.made = None
        self.early = self.nvenc = self.crossed = False
        self.names, self.faults = [], []
        before, lines = None, []  # before: how the process's preparation stood when this stream was set up
        with open(path, encoding='utf-8', errors='replace', newline='\n') as f:
            for line in f:
                stamp, _, words = line.strip().partition(' ')
                named = NAMING.fullmatch(words)
                ours = words.startswith(CATEGORY)
                if ours and KNOWN.fullmatch(words[len(CATEGORY):]):
                    words = words[len(CATEGORY):]
                    what = next((w for w in (READY, REFUSED, PREPARING, PROCESSOR, REMAKE, OPTIONS, FORCED) if w in words), words if words in (SETUP, FINISHED) else None)
                elif named:
                    what, words = REMADE, named.groups()
                elif CATEGORY.strip() in line or REMADE in line or words and CATEGORY.startswith(words):
                    what = UNTOLD
                else:
                    continue
                try:
                    at = datetime.datetime.fromisoformat(stamp.replace('Z', '+00:00'))
                except ValueError:
                    at = None
                if what and what != UNTOLD and (at is None or at.tzinfo is None):
                    fail(f'{path}: a line of the encoder without a time and its zone: {line.strip()[:120]}')
                lines.append((at.timestamp() if at else None, what, words))
        starts = [i for i, (at, what, _) in enumerate(lines) if what == SETUP and at <= first]
        if not starts:
            fail(f'{path}: no line "{SETUP}" before the first picture, so the stream\'s own lines cannot be told: the daemon needs '
                 'QT_LOGGING_RULES=kpipewire_record_logging.debug=true')
        begins = starts[-1]
        self.began = lines[begins][0]
        ends = next((i for i, (_, what, _) in enumerate(lines) if i > begins and what == FINISHED), len(lines))
        self.told_whole(lines, begins, ends, last)
        for at, what, words in lines[:begins]:
            if what == READY:
                before = ('READY', '')
            elif what == REFUSED:
                before = ('REFUSED', words.split(REFUSED, 1)[1].strip(' ()'))
            elif what == PREPARING:
                before = ('PREPARING', '')  # a process prepares once: this line after a settled one is a new process
        # A refusal does not take READY back, nor the stream's own preparation what stood before it: conversion() asks for the refusal
        # first, then for the stream's own lines, and only then for what stood before, so neither is read in their place.
        for at, what, words in lines[begins:ends]:
            if at is not None and at > last:
                break
            if what == REMADE:
                if self.remade is not None and self.again is None:
                    self.again = at  # the encoder made for the card is in use from here on
                self.names.append(words[1])
            elif what == OPTIONS:
                self.made = self.made or at
            elif what == FORCED:
                self.nvenc = self.nvenc or 'nvenc' in words
            elif what == PREPARING:
                self.prepared, self.ready = self.prepared or at, None
            elif what == READY:
                self.ready, self.early = at, self.made is None
            elif what == REFUSED:
                self.refused = words.split(REFUSED, 1)[1].strip(' ()')
            elif what == REMAKE:
                self.remade, self.crossed = self.remade or at, self.reason is not None
            elif what == PROCESSOR:
                self.reason = words.split(PROCESSOR, 1)[1].strip().strip('"')
        self.before = before
        self.nvenc = self.nvenc or any('nvenc' in n for n in self.names)

    def told_whole(self, lines, begins, ends, last):
        """fills faults: can the lines from begins to ends be this stream's alone?"""
        alone, whole = 'no other stream was open during this one', "the log tells the stream's lines from another's"
        nobody = "; KPipeWire's lines name no stream, so whose lines they are cannot be told"
        torn = next((words for _, what, words in lines[:ends] if what == UNTOLD), None)
        if torn is not None:
            self.faults.append((whole, f'a line of the encoder is torn, or this reader does not know it, so what it said cannot be told: "{torn[:120]}"'))
        opened = made = False
        running = 0  # streams open
        for i, (_, what, words) in enumerate(lines):
            if i == begins and running:
                self.faults.append((alone, 'another stream had not finished when this one was set up' + nobody))
            if what == SETUP:
                running, opened, made = running + 1, True, False
            elif not opened and what in (READY, REFUSED, PREPARING, PROCESSOR, REMAKE, OPTIONS, REMADE, FINISHED):
                self.faults.append((whole, 'the log begins after a stream did: the first line of the encoder is not one that sets a stream up' + nobody))
                opened = made = True
                running += what != FINISHED
            elif what == OPTIONS or words == NO_ENCODER:
                made = True
            elif what == FINISHED:
                if not running or not made and i <= ends:
                    self.faults.append((whole, ('a stream finished that this log never set up' if not running else 'a stream finished before its encoder was made, '
                                                'so the line may be that of one this log never set up') + nobody))
                running = max(0, running - 1)
        if any(what == SETUP for _, what, _ in lines[begins + 1:ends]):
            self.faults.append((alone, 'another stream was set up before this one finished' + nobody))
        if ends < len(lines) and last - lines[ends][0] > ON_THE_WAY:
            self.faults.append((whole, f'pictures went on for {last - lines[ends][0]:.1f} s after the line that finished the stream, so it was not this one\'s' + nobody))
        devices = list(dict.fromkeys(words[0] for _, what, words in lines[begins:ends] if what == REMADE))
        if len(devices) > 1:
            self.faults.append((whole, 'the daemon names the encoder of ' + ' and '.join(f'"{d}"' for d in devices) + nobody))

    def conversion(self, last, card):
        """(the verdict's word, its words). card: how many pictures of the remade encoder arrived"""
        took = '' if self.ready is None or self.prepared is None else f'ready after {self.ready - self.prepared:.1f} s'
        if self.faults:
            return UNTOLD, "the stream's own lines cannot be told"
        if not self.names:
            return UNTOLD, 'the daemon names no encoder'
        if len(set(self.names)) > 1:
            return UNTOLD, 'more than one encoder made the pictures'
        if 'nvenc' not in self.names[0]:
            return UNTOLD, f'the encoder asked for was NVENC and the one in use is "{self.names[0]}"'
        if self.reason is not None:
            if self.crossed:
                return UNTOLD, 'the processor was said to convert before the encoder was made again, and KPipeWire makes it again only when the card can: ' + self.reason
            asked = 'KPIPEWIRE_NVENC_CONVERSION' in self.reason
            return ('THE PROCESSOR ASKED FOR', self.reason) if asked else ('REFUSED', 'refused: ' + self.reason)
        if self.refused is not None:
            return 'REFUSED', 'refused: ' + self.refused
        if self.remade is not None and (self.prepared is None or self.ready is None):
            return UNTOLD, 'the encoder was made again, and the log does not say that the conversion this stream waited for was ready'
        if self.prepared is not None:
            if self.ready is None:
                return 'NOT SETTLED', f'not settled when the stream ended ({last - self.prepared:.0f} s after its preparation began)'
            if self.remade is None:
                return 'NOT REMADE', took + ', and the encoder that began on the processor was not made again'
            if not card:
                return 'NO PICTURE', took + ', and no key frame of the encoder made again arrived after the daemon named it'
            return 'READY', took
        if self.ready is not None:
            if self.early and self.made is not None:
                return 'READY', "ready when this stream's encoder asked, before it was made"
            return UNTOLD, (f'ready {self.ready - self.began:.2f} s after this stream was set up and not before its encoder was made, and it has '
                            'no line of its own that says how that encoder began')
        if self.before and self.before[0] == 'READY':
            return 'READY', 'ready before this stream, which has no line of its own: KPipeWire writes one only where the card does not convert'
        if self.before and self.before[0] == 'PREPARING':
            return UNTOLD, 'still being prepared when this stream was set up, and the stream has no line of its own that says how its encoder began'
        if self.before:
            return 'REFUSED', f'refused before this stream, which has no line of its own: {self.before[1]}'
        return UNTOLD, 'the log has no line about it'


def remakes(path, first, last):
    """[(start, end)] of the encoder's remakes that began in the stream (Unix seconds): from KPipeWire's line to the daemon's next
    line that names the encoder in use, or None where no such line follows"""
    lines = []
    with open(path, encoding='utf-8', errors='replace') as f:
        for line in f:
            stamp, _, words = line.partition(' ')
            if REMAKE in words or REMADE in words:
                try:
                    at = datetime.datetime.fromisoformat(stamp.replace('Z', '+00:00')).timestamp()
                except ValueError:
                    fail(f'{path}: a line of the remake without a time: {line.strip()[:120]}')
                lines.append((at, REMAKE in words))
    found = [(t, next((u for u, again in lines[i + 1:] if not again), None)) for i, (t, again) in enumerate(lines) if again]
    return [(a, b) for a, b in found if first <= a <= last]


def card_pictures(units, earlier, began):
    """(the pictures of units that the card converted, how many of the stream's it converted, how many the stream has, whether that is all that can be told).
    began: when the daemon named the encoder remade for the card; None: never. That encoder's first picture is a key frame, so its
    pictures count from the first one that arrived after that line; a key frame that came before it is the old encoder's.
    earlier: the stream's pictures before units: their times, or their number where a kept run has no more"""
    known = not isinstance(earlier, int)
    count = len(earlier) if known else earlier
    if began is None:
        return [], 0, count + len(units), False
    all_ = ([{'t': t, 'idr': k, 'pts': None} for t, k in earlier] if known else []) + units
    at = next((i for i, u in enumerate(all_) if u['t'] is not None and u['t'] >= began and u['idr']), len(all_))
    made = all_[at:]
    doubt = bool(count) and not known and bool(units) and began < units[0]['t']
    return [u for u in made if u['pts'] is not None], len(made), count + len(units), doubt


def rate(units):
    pts = [u['pts'] for u in units if u['pts'] is not None]
    span = (pts[-1] - pts[0]) & ((1 << 33) - 1) if len(pts) > 1 else 0
    return f'{(len(pts) - 1) / (span / 90000):.2f} a second over {len(pts)} pictures' if span else f'none: {len(pts)} picture(s)'


def pace(units, log, first=None, encoder=None, earlier=0, expect=None):
    """(name, holds, detail, line below it) of the checks of the steps between two pictures (PTS). log: the daemon's log, or None.
    first: when the stream's first picture arrived, where units begins later. encoder: the one the row asked for. earlier: see card_pictures.
    expect: the verdict on the card that the row is about; None: READY, where the daemon names an NVENC encoder"""
    steps = [(((b['pts'] - a['pts']) & ((1 << 33) - 1)) / 90, a, b) for a, b in zip(units, units[1:]) if a['pts'] is not None and b['pts'] is not None]
    if not steps:
        return [('there are steps between pictures', False, 'none')]
    out = []
    if log:
        timed = [u['t'] for u in units if u['t'] is not None]
        if not timed:
            return [('the pictures have times to put against the log', False, 'none')]
        first = first if first is not None else timed[0]
        stream = Stream(log, first, timed[-1])
        made = remakes(log, stream.began, timed[-1])
        out += [(name, False, why) for name, why in dict.fromkeys(stream.faults)]
        named = [n for i, n in enumerate(stream.names) if stream.names[i - 1:i] != [n]]
        if encoder:
            out.append((ENCODER, named == [encoder], f'asked for "{encoder}", the daemon names ' + (' and then '.join(f'"{n}"' for n in named) or 'none')))
        elif len(named) > 1:
            out.append(('one encoder made the stream', False, 'the daemon names ' + ' and then '.join(f'"{n}"' for n in named)))
        card = None
        if stream.nvenc:
            theirs, count, total, doubt = card_pictures(units, earlier, stream.again)
            card = stream.conversion(timed[-1], count)
            wanted = EXPECT[expect or 'READY']
            if card[0] == 'READY' and stream.prepared is None:
                theirs, count = units, total
            elif card[0] != 'READY':
                theirs, count = [], 0
            told = card[0] in COUNTED
            share = f"the card converted {'at least ' if doubt and count else ''}{count} of the stream's {total} pictures"
            if doubt and count:
                share += f'; whose the {total - count} before them are, the kept run does not say'
            elif 0 < count < total:
                share += f', the processor the {total - count} before the encoder was made again'
            lines = f"VERDICT of the card's conversion: {card[0]}: {share if told else card[1].removeprefix('refused: ')}"
            if count:
                lines += f"\nthe card's rate, over its own pictures alone: {rate(theirs)} (measured, not judged: see the README)"
            if card[0] == UNTOLD:
                out.append(("who converted the stream's pictures cannot be told, so no expectation is met", False, card[1], lines))
            else:
                out.append((f'{HAPPENED[card[0]]} (the row expects {wanted})', card[0] == wanted, card[1], lines))
        elif expect:
            out.append((f"the card's conversion is {EXPECT[expect]}, as the row expects", False, 'nothing can be said of it: the daemon names ' + (f'"{named[-1]}"' if named else 'no encoder')))
        # once settled in the stream it is remade; one that was not settled had no reason to be, and proves nothing by it
        judged = card and card[0] != UNTOLD
        holds = len(made) <= 1 and (not judged or card[0] != 'NOT SETTLED' and (len(made) == 1 or stream.prepared is None))
        out.append(('the encoder is remade at most once in the stream' + (', and once when the conversion settles in it' if judged else ''), holds, f'{len(made)} time(s)'))
        for start, end in made[:1]:
            # the window ends 100 ms after the encoder is named again, and at the latest REMADE_WITHIN after it began
            again = end is not None and end - start <= REMADE_WITHIN
            out.append((f'the stream names its encoder again within {REMADE_WITHIN:g} s of the remake', again,
                        'never' if end is None else f'{(end - start) * 1000:.0f} ms'))
            closes = min(end + 0.1 if again else start + REMADE_WITHIN, start + REMADE_WITHIN)
            at = [s for s in steps if s[0] >= 250 and s[2]['t'] is not None and start < s[2]['t'] <= closes]
            if at:
                step = max(at, key=lambda s: s[0])
                steps.remove(step)
                out.append((f"the encoder's one remake: {step[0]:.0f} ms, under 1000 ms", step[0] < 1000,
                            f"the step ends {(step[2]['t'] - start) * 1000:.0f} ms after the remake began"
                            + (f", {abs(step[2]['t'] - end) * 1000:.0f} ms {'after' if step[2]['t'] >= end else 'before'} the encoder was named again" if end is not None else '')))
            else:
                out.append(("the encoder's one remake made no step of 250 ms", True, ''))
    longest = max(s[0] for s in steps)
    out.append((f"the longest {'other ' if any('one remake: ' in o[0] for o in out) else ''}step between two pictures (PTS) is under 250 ms", longest < 250, f'{longest:.1f} ms'))
    return out


# ---------------------------------------------------------------- checks
def main():
    args = sys.argv[1:]
    expect_sei = None
    expect_no = False
    fps = None
    min_seconds = 10.0
    if '--min-seconds' in args:
        i = args.index('--min-seconds')
        min_seconds = float(args[i + 1])
        del args[i:i + 2]
    if '--expect-sei' in args:
        i = args.index('--expect-sei')
        t, c = args[i + 1].split(':')
        expect_sei = (int(t), int(c))
        del args[i:i + 2]
    expect_last = None
    if '--expect-last-sei' in args:
        i = args.index('--expect-last-sei')
        t, c = args[i + 1].split(':')
        expect_last = (int(t), int(c))
        del args[i:i + 2]
    if '--expect-no-sei' in args:
        expect_no = True
        args.remove('--expect-no-sei')
    if '--fps' in args:
        i = args.index('--fps')
        fps = float(args[i + 1])
        del args[i:i + 2]
    switch = None
    if '--switch-at' in args:
        i = args.index('--switch-at')
        s_at, s_to = args[i + 1].split(':')
        switch = (float(s_at), s_to)
        del args[i:i + 2]
    want_size = None
    if '--size' in args:
        i = args.index('--size')
        want_size = tuple(int(x) for x in args[i + 1].split('x'))
        del args[i:i + 2]
    from_t = None
    if '--from' in args:
        i = args.index('--from')
        from_t = float(args[i + 1])
        del args[i:i + 2]
    log = None
    if '--remakes' in args:
        i = args.index('--remakes')
        log = args[i + 1]
        del args[i:i + 2]
    encoder = None
    if '--encoder' in args:
        i = args.index('--encoder')
        encoder = args[i + 1]
        del args[i:i + 2]
        if not log:
            fail("--encoder needs --remakes: the encoder in use is named by the daemon's log")
    expect = None
    if '--expect' in args:
        i = args.index('--expect')
        expect = args[i + 1] if i + 1 < len(args) else ''
        del args[i:i + 2]
        if expect not in EXPECT:
            fail(f'--expect takes {", ".join(EXPECT)}, not "{expect}"')
        if not log:
            fail("--expect needs --remakes: what became of the card's conversion is told by the daemon's log")
    if log and fps is None and args[:1] != ['--pictures']:
        fail("--remakes needs --fps: without it the pace is not judged and the daemon's log is not read")
    want_sound = None
    if '--sound' in args:
        i = args.index('--sound')
        want_sound = args[i + 1]
        del args[i:i + 2]
    at = None
    checks = []

    def check(name, ok, detail='', below=''):
        checks.append(ok)
        print(f"{'PASS' if ok else 'FAIL'} {name}{': ' + detail if detail else ''}" + ('\n' + below if below else ''))

    if args and args[0] == '--pictures':
        if len(args) != 2 or not log:
            fail('usage: readback.py --pictures PICTURES.jsonl --remakes THROWD_LOG [--encoder NAME] [--expect READY|REFUSED|PROCESSOR]')
        with open(args[1], encoding='utf-8') as f:
            units = [json.loads(line) for line in f]
        print(f'input: {len(units)} pictures of {args[1]}, the log {log}')
        try:  # beside the pictures, where the run was kept whole: the ones that arrived before the judged part
            with open(os.path.join(os.path.dirname(args[1]), 'transport-stream.json'), encoding='utf-8') as f:
                kept = json.load(f)
            earlier = kept.get('earlier_pictures') or kept.get('pictures_before_from') or 0
        except OSError:
            earlier = 0
        first = earlier[0][0] if isinstance(earlier, list) and earlier else None
        for result in pace(units, log, first, encoder, earlier, expect):
            check(*result)
        print(f"VERDICT: {'PASS' if all(checks) else 'FAIL'} ({sum(checks)} of {len(checks)} checks)")
        sys.exit(0 if all(checks) else 1)
    if args and args[0] == '--ts':
        if log:
            fail('--remakes needs a capture: a transport stream file has no arrival times')
        with open(args[1], 'rb') as f:
            body = f.read()
        out_dir = None
        print(f"input: transport stream file {args[1]} ({len(body)} bytes)")
    else:
        if len(args) != 3:
            fail('usage: readback.py CAPTURE.pcap PORT OUT_DIR [--expect-sei T:C | --expect-no-sei] [--fps N] [--min-seconds N]')
        cap, port, out_dir = args[0], int(args[1]), args[2]
        os.makedirs(out_dir, exist_ok=True)
        conns = reassemble(tcp_segments(read_pcap(cap)), port)
        print(f"input: capture {cap}, {len(conns)} TCP connection(s) to port {port}")
        summary = []
        for c in conns:
            req_head, _ = split_http(c['request'])
            resp_head, resp_body = split_http(c['response'])
            summary.append({'client': c['client'], 'server': c['server'], 'seconds': round(c['last'] - c['first'], 3),
                            'request': req_head.split('\r\n'), 'response': resp_head.split('\r\n'), 'body_bytes': len(resp_body),
                            'missing_bytes': c['gaps']})
            print(f"  connection {c['client']} -> {c['server']}: {req_head.splitlines()[0] if req_head else '(no request)'}; "
                  f"{resp_head.splitlines()[0] if resp_head else '(no answer)'}; body {len(resp_body)} bytes over {c['last'] - c['first']:.1f} s")
        with open(os.path.join(out_dir, 'connections.json'), 'w') as f:
            json.dump(summary, f, indent=1)
        check('the renderer connected to the stream port', bool(conns), f"{len(conns)} connection(s)")
        if not conns:
            print('VERDICT: FAIL (nothing was fetched)')
            sys.exit(1)
        best = max(conns, key=lambda c: len(split_http(c['response'])[1]))
        head, body = split_http(best['response'])
        at = arrival_function(best['arrivals'], len(best['response']) - len(body))
        with open(os.path.join(out_dir, 'received.ts'), 'wb') as f:
            f.write(body)
        lines = head.split('\r\n')
        hdr = {l.split(':', 1)[0].strip().lower(): l.split(':', 1)[1].strip() for l in lines[1:] if ':' in l}
        check('the longest answer is 200 OK', lines[0].startswith('HTTP/1.1 200'), lines[0])
        check('it says transferMode.dlna.org: Streaming', hdr.get('transfermode.dlna.org') == 'Streaming', hdr.get('transfermode.dlna.org', 'absent'))
        check('it says the live flags DLNA.ORG_OP=00;DLNA.ORG_FLAGS=8d100000...', hdr.get('contentfeatures.dlna.org', '').startswith('DLNA.ORG_OP=00;DLNA.ORG_FLAGS=8d1'),
              hdr.get('contentfeatures.dlna.org', 'absent'))
        check('it has no Content-Length (a live stream has no end)', 'content-length' not in hdr)
        check('no bytes missing in the capture of that answer', best['gaps'] == 0, f"{best['gaps']} missing")
        print(f"body: {len(body)} bytes")
    r = read_ts(body, at, from_t)
    units = r.pop('_units', [])
    first = r.pop('_first', None)
    r['earlier_pictures'] = r.pop('_earlier', [])
    if out_dir:
        with open(os.path.join(out_dir, 'transport-stream.json'), 'w') as f:
            json.dump(r, f, indent=1)
        with open(os.path.join(out_dir, 'pictures.jsonl'), 'w') as f:
            for u in units:
                f.write(json.dumps({'t': u['t'], 'pts': u['pts'], 'idr': u['idr'], 'frame_packing': [
                    {k: m.get(k) for k in ('frame_packing_arrangement_type', 'content_interpretation_type', 'quincunx_sampling_flag',
                                           'frame_packing_arrangement_cancel_flag')} for m in u['frame_packing']]}) + '\n')
    print('transport stream: ' + json.dumps({k: v for k, v in r.items() if k not in ('frame_packing_messages_distinct', 'earlier_pictures')}))
    for m in r.get('frame_packing_messages_distinct', []):
        print('frame packing SEI: ' + json.dumps(m))
    check('the body is MPEG-TS', 'error' not in r or r.get('packet_size') is not None, r.get('error', f"{r.get('packet_size')}-byte packets"))
    check('the PMT names an H.264 stream (stream_type 0x1b)', 'video_pid' in r, json.dumps(r.get('streams')))
    if 'video_pid' in r:
        check('IDR pictures arrived', r['idr_units'] > 0, f"{r['idr_units']} of {r['access_units']} access units")
        span = r.get('pts_span_seconds') or 0
        check(f'the stream ran at least {min_seconds:g} s (PTS span)', span >= min_seconds, f"{span} s")
        print('frame steps from the PTS (ms): ' + json.dumps(r.get('pts_step_ms')) + '; from the arrival times (ms): '
              + json.dumps(r.get('arrival_step_ms')))
        if fps is not None:
            for result in pace(units, log, first, encoder, r['earlier_pictures'], expect):
                check(*result)
            # reported as measured (continuation 2, step 7)
            got = r.get('frames_per_second')
            print(f"frame rate asked: {fps:g} a second; the whole stream's measured mean {got} a second over {r.get('pts_span_seconds')} s")
            # continuation 3, settled 8: the stream runs at the rate it declares, within 5 % at both ends (35 to 41 for 30 is a fault)
            check(f'the rate asked, within 5 % at both ends: the mean (PTS) is from {0.95 * fps:g} to {1.05 * fps:g} a second',
                  got is not None and 0.95 * fps <= got <= 1.05 * fps, f"{got} a second; steps {json.dumps(r.get('pts_step_ms'))} ms")
        if want_size:
            s = r.get('sps') or {}
            check(f'the sequence parameter set says {want_size[0]}x{want_size[1]}', (s.get('width'), s.get('height')) == want_size, json.dumps(s))
        if want_sound:
            a = r.get('audio') or {}
            codec, _, ch = want_sound.partition('-')
            channels = 6 if ch == '5.1' else int(ch or 0)
            check(f'the sound is {want_sound} (stream type and the first frame\'s channels)', a.get('codec') == codec and a.get('channels') == channels,
                  json.dumps({'audio_stream_types': r.get('audio_stream_types'), 'audio': a}))
        if switch:
            t0, to = switch
            after = [u for u in units if u['t'] is not None and u['t'] >= t0]

            def marked(u):
                return any('frame_packing_arrangement_type' in m and m['frame_packing_arrangement_type'] != 6 for m in u['frame_packing'])
            first_idr = next((u for u in after if u['idr']), None)
            report = {'switch_at': t0, 'pictures_after': len(after)}
            if to == 'to3d':
                first_marked_idr = next((u for u in after if u['idr'] and marked(u)), None)
                before = [u for u in after if first_marked_idr and u['t'] < first_marked_idr['t']]
                later_idr_unmarked = [u for u in after if first_marked_idr and u['idr'] and u['t'] > first_marked_idr['t'] and not marked(u)]
                later_unmarked = [u for u in after if first_marked_idr and u['t'] > first_marked_idr['t'] and not marked(u)]
                report.update({'first_idr_after_s': round(first_idr['t'] - t0, 3) if first_idr else None,
                               'first_marked_idr_after_s': round(first_marked_idr['t'] - t0, 3) if first_marked_idr else None,
                               'pictures_between_switch_and_marked_idr': len(before),
                               'unmarked_idr_after_it': len(later_idr_unmarked), 'unmarked_pictures_after_it': len(later_unmarked)})
                print('switch to 3D against the stream: ' + json.dumps(report))
                check('a key frame carrying the mark arrived within 1 s of the switch', bool(first_marked_idr) and first_marked_idr['t'] - t0 <= 1.0,
                      json.dumps(report))
                check('no key frame after it is unmarked', bool(first_marked_idr) and not later_idr_unmarked, json.dumps(report))
            else:
                first_plain_idr = next((u for u in after if u['idr'] and not marked(u)), None)
                later_marked = [u for u in after if first_plain_idr and u['t'] >= first_plain_idr['t'] and marked(u)]
                report.update({'first_idr_after_s': round(first_idr['t'] - t0, 3) if first_idr else None,
                               'first_unmarked_idr_after_s': round(first_plain_idr['t'] - t0, 3) if first_plain_idr else None,
                               'marked_pictures_from_it_on': len(later_marked),
                               'type6_messages_from_it_on': sum(1 for u in after if first_plain_idr and u['t'] >= first_plain_idr['t']
                                                                for m in u['frame_packing'] if m.get('frame_packing_arrangement_type') == 6)})
                print('switch to 2D against the stream: ' + json.dumps(report))
                check('a key frame without a 3D mark arrived within 1 s of the switch', bool(first_plain_idr) and first_plain_idr['t'] - t0 <= 1.0,
                      json.dumps(report))
                check('no picture from that key frame on carries a 3D mark (types 0 to 5, 7)', bool(first_plain_idr) and not later_marked, json.dumps(report))
        if expect_sei:
            t, c = expect_sei
            msgs = [m for m in r['frame_packing_messages_distinct'] if 'frame_packing_arrangement_type' in m]
            ok = bool(msgs) and all(m['frame_packing_arrangement_type'] == t and m['content_interpretation_type'] == c for m in msgs)
            check(f'every frame packing SEI is type {t} with content_interpretation_type {c}', ok, json.dumps(msgs))
            check('the last IDR picture carries the mark', r['idr_marks_in_order'].endswith('M'), r['idr_marks_in_order'])
        if expect_last:
            t, c = expect_last
            last = [m for m in r.get('last_idr_frame_packing', []) if 'frame_packing_arrangement_type' in m]
            check(f'the last IDR picture carries type {t} with content_interpretation_type {c}',
                  bool(last) and all(m['frame_packing_arrangement_type'] == t and m['content_interpretation_type'] == c for m in last), json.dumps(last))
            msgs = [m for m in r['frame_packing_messages_distinct'] if 'frame_packing_arrangement_type' in m]
            check(f'every frame packing SEI is type {t}', bool(msgs) and all(m['frame_packing_arrangement_type'] == t for m in msgs), json.dumps(msgs))
        if expect_no:
            check('no frame packing SEI anywhere (2D)', r['units_with_frame_packing'] == 0, f"{r['units_with_frame_packing']} unit(s) with one")
    ok = all(checks)
    print(f"VERDICT: {'PASS' if ok else 'FAIL'} ({sum(checks)} of {len(checks)} checks)")
    sys.exit(0 if ok else 1)


if __name__ == '__main__':
    main()
