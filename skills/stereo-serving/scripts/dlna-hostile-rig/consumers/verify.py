# The checks of one run, from the client's pixels (one sample of its picture five times a second), the frame trace and the
# marks of times. A still desktop gives no accepted frame without a constant rate (KPipeWire's repeat timer then sends one
# repeat 100 ms after the last new picture), so the still minute is printed as measured and only the client's picture is
# judged: motion, stillness, motion again, and that the server lived.
import json,sys,statistics
from pathlib import Path
p=Path('/out')
case=sys.argv[1]
rgb=(p/'pixels').read_bytes()
colors=['r' if r>b+60 else 'b' if b>r+60 else '?' for r,b in zip(rgb[::3],rgb[2::3])]
def changes(seq):
    print('samples',len(seq),'red',seq.count('r'),'blue',seq.count('b'),'other',seq.count('?'))
    return sum({a,b}=={'r','b'} for a,b in zip(seq,seq[1:]))
checks=[]
def check(name,ok,detail=''):
    checks.append(ok)
    print('PASS' if ok else 'FAIL',name,detail)
if case=='spectacle':
    video=json.loads((p/'record.json').read_text())['streams'][0]
    print(video)
    check('recording 9.5 to 11.5 s long',9.5<=float(video['duration'])<=11.5,video['duration'])
    check('both colours alternate in the recording (more than 15 changes)',changes(colors)>15)
    events={k:float(v) for v,k in (line.split() for line in (p/'times').read_text().splitlines())}
    log=(p/'spectacle.log').read_text(errors='replace')
    print('encoders of the accepted frames:',sorted({l.split()[2] for l in log.splitlines() if l.startswith('FRAME ')}))
    check('Spectacle ended within 12 s of the stop','recorder_ended' in events,'still running, killed' if 'recorder_running' in events else '')
else:
    log=(p/'krdp.log').read_text(errors='replace')
    events={k:float(v) for v,k in (line.split() for line in (p/'times').read_text().splitlines())}
    frames=[float(l.split()[1]) for l in log.splitlines() if l.startswith('FRAME ')]
    print('frames',len(frames),'client samples',len(colors),'remakes',log.count('remaking the encoder'))
    if case in ('noremake','resize'):
        sizes=[l.split('kpipewire_record_logging: ',1)[1] for l in log.splitlines() if 'Source size changed' in l]
        for l in sizes: print('size line:',l)
        print('last accepted frame',frames[-1] if frames else 'none','end mark',events.get('end'))
        conv='processor' if 'converted on the processor' in log else 'card'
        print('conversion:',conv,'remakes:',log.count('remaking the encoder'))
        check('the encoder is h264_nvenc','h264_nvenc' in log)
        if case=='noremake':
            check('the picture is converted on the processor and the encoder is never remade',conv=='processor' and 'remaking the encoder' not in log)
        else:
            check('the stream changed size twice (turned and turned back)',len(sizes)==2,len(sizes))
        check('the client changes colour 8 times or more in its last 25 samples',changes(colors[-25:])>=8)
        check('the server accepted a frame in the last 2 s before the end mark',bool(frames) and frames[-1]>events['end']-2)
    elif case=='keeperfail':
        # what is told when the small NVENC session KPipeWire keeps open cannot be opened (fail-open.so refuses it)
        told=[l for l in log.splitlines() if 'is not used: the small NVENC session' in l]
        refused=[l for l in log.splitlines() if 'fails on purpose' in l]
        for l in refused+told: print('told:',l)
        codecs=sorted({l.split()[2] for l in log.splitlines() if l.startswith('FRAME ')})
        print('encoders of the accepted frames:',codecs)
        forced='Forcing encoder to "h264_nvenc"' in log
        lasting=any('every open' in l for l in refused)
        stopped=[l for l in log.splitlines() if 'No encoder could be created' in l or 'the picture stopped' in l]
        for l in stopped: print('told:',l)
        print('encoder:','forced' if forced else 'chosen by KPipeWire','refusal:','every open' if lasting else 'the first open only')
        check('the log says the NVENC encoder is not used and why',len(told)>=1 and len(told)==len(refused),f'{len(told)} of {len(refused)} refusals')
        if not forced:
            # KPipeWire's own order goes on to the next encoder, which carries the stream
            check('the small session was refused once',len(refused)==1,len(refused))
            check('no frame was encoded by NVENC',not any(c.endswith('_nvenc') for c in codecs),codecs)
        else:
            # a stream that forced NVENC does not start, and KPipeWire and KRdp say so
            check('the stream that forced NVENC did not start and that is said',any('No encoder could be created' in l for l in stopped))
            if lasting:
                check('no frame was accepted while every open of the small session failed',not frames,len(frames))
        if not lasting:
            check('the client changes colour 8 times or more in its last 25 samples',changes(colors[-25:])>=8)
            check('the server accepted a frame in the last 2 s before the end mark',bool(frames) and frames[-1]>events['end']-2)
    elif case=='two':
        # FRAME <time> <codec> <width> <height> <encoder>: the frames of each encoder (one stream may have two, its first
        # and its remade one)
        enc={}
        for l in log.splitlines():
            if l.startswith('FRAME '):
                f=l.split(); enc.setdefault(f[5] if len(f)>5 else '?',[]).append(float(f[1]))
        for k,v in enc.items(): print('encoder',k,'frames',len(v),'first',v[0],'last',v[-1])
        conv='processor' if 'converted on the processor' in log else 'card'
        remakes=log.count('remaking the encoder')
        print('conversion:',conv,'remakes:',remakes,'marks:',{k:round(v-events['client_b'],2) for k,v in events.items()})
        check('the encoder is h264_nvenc','h264_nvenc' in log)
        check('each stream remade its encoder once with the card\'s conversion, never with the processor\'s',remakes==(0 if conv=='processor' else 2),remakes)
        both=[k for k,v in enc.items() if any(events['end_a']-2<t<=events['end_a'] for t in v)]
        check('two encoders accepted frames in the 2 s before the first client left',len(both)>=2,len(both))
        check('the server accepted a frame in the last 2 s before the end mark (the second stream went on)',bool(frames) and frames[-1]>events['end']-2)
        check('the second client changes colour 8 times or more in its last 25 samples',changes(colors[-25:])>=8)
        if 'term' in events:
            term=(p/'term.txt').read_text().strip()
            print('after SIGTERM, both clients gone:',term,'(%.2f s)'%(events['term_ended']-events['term']) if 'term_ended' in events else '')
            check('the server ended within 10 s of SIGTERM','term_ended' in events,term)
    elif case=='remake':
        remake=[l for l in log.splitlines() if 'remaking the encoder' in l]
        print('remake line:',remake[0] if remake else 'none')
        print('last accepted frame',frames[-1] if frames else 'none','end mark',events.get('end'))
        check('the encoder is h264_nvenc and was remade exactly once','h264_nvenc' in log and log.count('remaking the encoder')==1)
        check('the client changes colour 8 times or more in its last 25 samples',changes(colors[-25:])>=8)
        check('the server accepted a frame in the last 2 s before the end mark',bool(frames) and frames[-1]>events['end']-2)
    else:
        a,b=events['still'],events['moving_again']
        steady=[t for t in frames if a+2<t<b-1]
        around=[t for t in frames if a-1<t<a+2]
        steps=[round(1000*(y-x),1) for x,y in zip(around,around[1:])]
        print('STILL accepted frames from still+2 s to moving_again-1 s:',len(steady),'over',round(b-1-(a+2),1),'s')
        print('STILL steps between accepted frames from still-1 s to still+2 s (ms):',steps)
        if len(steady)>1:
            print('STILL median step ms',statistics.median(1000*(y-x) for x,y in zip(steady,steady[1:])))
        check('at least 120 s from motion to the end',events['end']-events['moving']>=120,round(events['end']-events['moving'],1))
        check('motion: 110 or more colour changes in samples 10 to 275',changes(colors[10:275])>=110)
        check('still: no colour change in samples 310 to 570',changes(colors[310:570])==0)
        check('motion again: 5 or more changes in the last 20 samples',changes(colors[-20:])>=5)
print('VERDICT:','PASS' if all(checks) else 'FAIL',f'({sum(checks)} of {len(checks)} checks)')
sys.exit(0 if all(checks) else 1)
