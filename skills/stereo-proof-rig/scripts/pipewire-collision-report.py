#!/usr/bin/env python3
"""pipewire-collision-report.py ROW...: trap 35's mechanism read from the PipeWire daemon's own log (pipewire.log at
2,pw.link:4,mod.client-node:4). For each allocation of a link ("allocating N buffers"), the output node's param results
emitted before the link handed the buffers to its input ("using N buffers ... on input port"), the pongs of that node
after the allocation, whether a param result's seq equals one of those pongs' seqs (a collision), whether the input got
the buffers before the node's first pong (early), and "invalid memory type" lines. One JSON line per row."""
import json, re, sys

def node_of(line):
    m = re.search(r'\] (0x[0-9a-f]+): ', line)
    return m.group(1) if m else None

for row in sys.argv[1:]:
    lines = open(f'{row}/pipewire.log', errors='replace').read().splitlines()
    allocs, i = [], 0
    while i < len(lines):
        if 'do_allocation()' in lines[i] and re.search(r'allocating \d+ buffers', lines[i]):
            start = i
            out_node = None
            params, pongs, early, invalid, used = [], [], None, 0, None
            j = i + 1
            while j < len(lines) and j < i + 400:
                l = lines[j]
                if out_node is None and 'impl_node_sync()' in l:
                    out_node = node_of(l)
                m = re.search(r'impl_node_enum_params\(\)\] (0x[0-9a-f]+): (\d+) param', l) or \
                    re.search(r'node_port_enum_params\(\)\] (0x[0-9a-f]+): seq:(\d+)', l)
                if m and (out_node is None or m.group(1) == out_node):
                    params.append(int(m.group(2)))
                m = re.search(r'client_node_resource_pong\(\)\] (0x[0-9a-f]+): got pong, emit result (\d+)', l)
                if m and m.group(1) == out_node:
                    pongs.append(int(m.group(2)))
                if 'on input port' in l and used is None:
                    used = j
                    early = len(pongs) == 0
                if 'invalid memory type' in l:
                    invalid += 1
                if j > start + 1 and 'do_allocation()' in l and 'allocating' in l:
                    break
                if used is not None and len(pongs) >= 3:
                    break
                j += 1
            params = sorted(set(params)); pongs = sorted(set(pongs))
            allocs.append({'line': start + 1, 'time': lines[start][4:19], 'paramSeqs': params, 'pongSeqs': pongs,
                           'collision': sorted(set(params) & set(pongs)), 'inputBeforePong': early, 'invalidMemory': invalid})
            i = j
        else:
            i += 1
    total_invalid = sum(1 for l in lines if 'invalid memory type' in l)
    print(json.dumps({'row': row.rstrip('/').split('/')[-1], 'allocations': len(allocs), 'collisions': sum(1 for a in allocs if a['collision']),
                      'early': sum(1 for a in allocs if a['inputBeforePong']), 'invalidMemoryLines': total_invalid, 'detail': allocs}))
