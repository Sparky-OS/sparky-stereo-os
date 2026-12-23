# The checks of one run, from the client's pixels (one sample of its picture five times a second), the frame trace and the
# marks of times. A still desktop gives no accepted frame without a constant rate (KPipeWire's repeat timer then sends one
# repeat 100 ms after the last new picture), so the still minute is printed as measured and only the client's picture is
# judged: motion, stillness, motion again, and that the server lived.
import json,os,sys,statistics
from pathlib import Path
p=Path(os.environ.get('VERIFY_DIR') or '/out')  # VERIFY_DIR: a kept run's evidence, judged again
case=sys.argv[1]
# the term and close kinds judge no picture and may end before one is sampled
rgb=(p/'pixels').read_bytes() if case not in ('term','close','gone','gonerec') else b''
colors=['r' if r>b+60 else 'b' if b>r+60 else '?' for r,b in zip(rgb[::3],rgb[2::3])]
def changes(seq):
    print('samples',len(seq),'red',seq.count('r'),'blue',seq.count('b'),'other',seq.count('?'))
    return sum({a,b}=={'r','b'} for a,b in zip(seq,seq[1:]))
checks=[]
def check(name,ok,detail=''):
    checks.append(ok)
    print('PASS' if ok else 'FAIL',name,detail)
def frame_encoders(log):
    # FFmpeg's name of the encoder that accepted each frame, from the trace's own lines: the log names NVENC in other
    # lines too ('Forcing encoder to "h264_nvenc"', the small session's), whichever encoder made the frames
    return sorted({l.split()[2] for l in log.splitlines() if l.startswith('FRAME ')})
def conversion_said(log):
    # what the log says about where NVENC's picture is converted, and no more: a log without KPipeWire's refusal does not
    # say that the card converted, since the processor converts while the card's conversion is prepared; and KPipeWire
    # writes that it is ready when the next frame comes, so a log without that line does not say when the preparation ended
    if 'converted on the processor' in log: return 'refused for the card, on the processor'
    if 'conversion for NVENC is ready' in log: return 'the card\'s was said ready'
    if 'is being prepared' in log: return 'on the processor, the card\'s never said ready'
    return 'not said in the log'
def ended_cleanly(who,log,normal=('exit 0',),within=None,since=None):
    # the program's own exit status, and no abort in its log: 134 is an abort, 139 a segmentation fault, and both also "end"
    how=(p/'term.txt').read_text().strip() if (p/'term.txt').exists() else 'exit status not recorded'
    check(who+' ended with its normal exit status',how in normal,how)
    crash=[l.strip() for l in log.splitlines() if any(w in l for w in ('free(): invalid','double free','corrupted ','malloc(): ','munmap_chunk','terminate called','stack smashing','Segmentation fault'))]
    check('no line of an abort in its log',not crash,crash[:2])
def times(log,events):
    # when the server's last accepted frame, the first client's leaving, the end of its stream and the server's end came,
    # in seconds after the server's first accepted frame
    f=[float(l.split()[1]) for l in log.splitlines() if l.startswith('FRAME ')]
    if not f: print('TIMES no frame'); return
    print('TIMES after the first accepted frame (s): last accepted frame %.2f'%(f[-1]-f[0]),
          *('%s %.2f'%(k,v-f[0]) for k,v in events.items() if k in ('end_a','server_gone','end','term')),'frames',len(f))
if case=='times':
    times((p/'krdp.log').read_text(errors='replace'),{k:float(v) for v,k in (line.split() for line in (p/'times').read_text().splitlines())})
    sys.exit(0)
if case=='close':
    log=(p/'spectacle.log').read_text(errors='replace')
    events={k:float(v) for v,k in (line.split() for line in (p/'times').read_text().splitlines())}
    print('encoder of the accepted frames:',frame_encoders(log))
    took=events.get('recorder_ended',events.get('recorder_running'))-events['close']
    print('the recording left behind:',(p/'record.json').read_text().split() if (p/'record.json').exists() else '',(p/'record.err').read_text().strip()[:200] if (p/'record.err').exists() else '')
    want=os.environ.get('ENCODER') or 'h264_nvenc'
    check('the frames were encoded by '+want,frame_encoders(log)==[want],frame_encoders(log))
    check('Spectacle ended when it was closed while recording','recorder_ended' in events,f"{(p/'term.txt').read_text().strip()}, {took:.2f} s after the close")
    # 0 is its own end, 143 the default end by SIGTERM
    ended_cleanly('Spectacle',log,('exit 143','exit 0') if os.environ.get('CLOSE')=='term' else ('exit 0',))
elif case=='spectacle':
    video=json.loads((p/'record.json').read_text())['streams'][0]
    print(video)
    length=float(os.environ.get('RECORD_S') or 10)
    # on a loaded machine Spectacle takes the stop later than the key was pressed: the file is as long as the recording was, never longer
    until=dict((k,float(v)) for v,k in (line.split() for line in (p/'times').read_text().splitlines()))
    longest=max(length+1.5,until.get('recorder_ended',until.get('finish',0))-until['first']+.5)
    check(f'recording {length-.5:g} to {longest:.1f} s long',length-.5<=float(video['duration'])<=longest,video['duration'])
    check(f'both colours alternate in the recording (more than {1.5*length:g} changes)',changes(colors)>1.5*length)
    events={k:float(v) for v,k in (line.split() for line in (p/'times').read_text().splitlines())}
    log=(p/'spectacle.log').read_text(errors='replace')
    want=os.environ.get('ENCODER') or 'libx264'
    check('every accepted frame was encoded by '+want,frame_encoders(log)==[want],frame_encoders(log))
    check('Spectacle ended within 12 s of the stop','recorder_ended' in events,'still running, killed' if 'recorder_running' in events else f"{events['recorder_ended']-events['finish']:.2f} s after the stop")
    ended_cleanly('Spectacle',log)
    print('conversion:',conversion_said(log))
elif case=='gonerec':
    log=(p/'spectacle.log').read_text(errors='replace')
    events={k:float(v) for v,k in (line.split() for line in (p/'times').read_text().splitlines())}
    kwin=(p/'kscreen.log').read_text() if (p/'kscreen.log').exists() else ''
    print('kscreen-doctor said:',kwin.strip()[:200])
    print('the file with no stop from the person:',(p/'record.json').read_text().split(),(p/'record.err').read_text().strip()[:200])
    check('the recording ended by itself when its screen went, and its file can be read','file_readable' in events and events['file_readable']<events.get('finish',9e18),
          f"{events['file_readable']-events['screen_off']:.2f} s after the screen went" if 'file_readable' in events else 'not in 15 s')
    streams=json.loads((p/'record.json').read_text() or '{}').get('streams') or [{}]
    taken=sum(l.startswith('FRAME ') for l in log.splitlines())
    check('every frame the encoder accepted is in the file',taken>0 and str(taken)==streams[0].get('nb_read_frames'),f"accepted {taken}, in the file {streams[0].get('nb_read_frames','none')}")
    # the edition's Spectacle ends 1 when its recording failed, with the sentence for the person on its error output
    check('Spectacle says why the recording ended','The stream closed because the target screen changed' in log)
    ended_cleanly('Spectacle',log,normal=('exit 1',))
elif case=='gone':
    log=(p/'krdp.log').read_text(errors='replace')
    events={k:float(v) for v,k in (line.split() for line in (p/'times').read_text().splitlines())}
    frames=[float(l.split()[1]) for l in log.splitlines() if l.startswith('FRAME ')]
    stops=[l for l in log.splitlines() if 'the picture stopped' in l]
    print('kscreen-doctor said:',((p/'kscreen.log').read_text() if (p/'kscreen.log').exists() else '').strip()[:200])
    for l in stops: print('told:',l[:240])
    print('last accepted frame %.2f s after the screen went'%(frames[-1]-events['screen_off']) if frames else 'no frame')
    check('the server was told that its stream ended',any("compositor's stream has ended" in l for l in stops),len(stops))
    check('it was told once for each stream it made',len(stops)<=2,len(stops))
    ended_cleanly('the server',log)
else:
    log=(p/'krdp.log').read_text(errors='replace')
    events={k:float(v) for v,k in (line.split() for line in (p/'times').read_text().splitlines())}
    frames=[float(l.split()[1]) for l in log.splitlines() if l.startswith('FRAME ')]
    print('frames',len(frames),'client samples',len(colors),'remakes',log.count('remaking the encoder'))
    if case in ('noremake','resize'):
        sizes=[l.split('kpipewire_record_logging: ',1)[1] for l in log.splitlines() if 'Source size changed' in l]
        for l in sizes: print('size line:',l)
        print('last accepted frame',frames[-1] if frames else 'none','end mark',events.get('end'))
        refused='converted on the processor' in log
        print('conversion:',conversion_said(log),'remakes:',log.count('remaking the encoder'))
        check('every accepted frame was encoded by h264_nvenc',frame_encoders(log)==['h264_nvenc'],frame_encoders(log))
        if case=='noremake':
            check('the picture is converted on the processor and the encoder is never remade',refused and 'remaking the encoder' not in log)
        else:
            check('the stream changed size twice (turned and turned back)',len(sizes)==2,len(sizes))
        check('the client changes colour 8 times or more in its last 25 samples',changes(colors[-25:])>=8)
        check('the server accepted a frame in the last 2 s before the end mark',bool(frames) and frames[-1]>events['end']-2)
    elif case=='term':
        times(log,events)
        took=events.get('term_ended',events.get('term_running'))-events['term']
        print('conversion:',conversion_said(log),'remakes:',log.count('remaking the encoder'))
        check('every accepted frame was encoded by h264_nvenc',frame_encoders(log)==['h264_nvenc'],frame_encoders(log))
        check('the server ended when it was stopped with a client connected','term_ended' in events,f"{(p/'term.txt').read_text().strip()}, {took:.2f} s after SIGTERM")
        limit=float(os.environ.get('END_WITHIN') or 0)
        if limit: check(f'it was gone within {limit:g} s',took<=limit,f'{took:.2f}')
    elif case=='keeperfail':
        # what is told when the small NVENC session KPipeWire keeps open cannot be opened (fail-open.so refuses it)
        # or no session is free (HOLD=all), or no NVIDIA card is there (CARD=none)
        told=[l for l in log.splitlines() if 'is not used' in l and 'the small' in l and 'session' in l]
        # HOLD=leave-one: the small session takes the card's last one and the stream's own open is what the driver refuses
        lastone=os.environ.get('HOLD')=='leave-one'
        if lastone: told=[l for l in log.splitlines() if 'could not be opened for this stream' in l]
        refused=[l for l in log.splitlines() if 'fails on purpose' in l]
        held=[l for l in (p/'hold.log').read_text().splitlines()] if (p/'hold.log').exists() else []
        nocard=os.environ.get('CARD')=='none'
        codecs=frame_encoders(log)
        forced='Forcing encoder to "h264_nvenc"' in log
        stopped=[l for l in log.splitlines() if 'No encoder could be created' in l or 'the picture stopped' in l]
        for l in held+refused+told+stopped: print('told:',l)
        print('encoder:','forced' if forced else 'chosen by KPipeWire','encoders of the accepted frames:',codecs,'streams tried:',sum('No encoder could be created' in l for l in stopped))
        check('the refusal of NVENC is said once in the process, with its reason',len(told)==1,len(told))
        check('the small session was tried once in the process' if refused else 'the refusal is the driver\'s own',len(refused)<=1,len(refused))
        driver=[l for l in told if "NVIDIA's driver" in l]
        if lastone: check('the small session was opened and is not what was refused','A small h264_nvenc session is kept open' in log and not driver)
        elif nocard: check('nothing is said about NVIDIA\'s driver on a machine without its card',not driver,len(driver))
        else: check('the reason names what NVIDIA\'s driver does without it',len(driver)==len(told),len(driver))
        if forced:
            # a stream that forced NVENC does not start, and KPipeWire and KRdp say so
            check('the stream that forced NVENC did not start and that is said',any('No encoder could be created' in l for l in stopped) and not frames,len(frames))
        else:
            # KPipeWire's own order goes on to the next encoder, which carries the stream
            check('frames were accepted, none of them by NVENC',bool(codecs) and not any(c.endswith('_nvenc') for c in codecs),codecs)
            # a panel's pictures go by KRdp's headset channel, which FreeRDP's client does not have: only the encoder is read there
            if not os.environ.get('PANEL'): check('the client changes colour 8 times or more in its last 25 samples',changes(colors[-25:])>=8)
            if not os.environ.get('PANEL'): check('the server accepted a frame in the last 2 s before the end mark',bool(frames) and frames[-1]>events['end']-2)
            named=[l for l in log.splitlines() if 'Headset video: the encoder is' in l]
            if os.environ.get('PANEL'):
                for l in named: print('told:',l)
                check('KRdp\'s journal names the encoder that made the frames',bool(named) and all('the encoder is %s'%codecs[0] in l for l in named) and len(codecs)==1,codecs)
    elif case=='midway':
        named=[l for l in log.splitlines() if 'Headset video: the encoder is' in l]
        for l in named: print('told:',l)
        codecs=[]
        for l in log.splitlines():
            if l.startswith('FRAME ') and (not codecs or codecs[-1]!=l.split()[2]): codecs.append(l.split()[2])
        check('the filter failed on purpose, once',log.count('the video filter graph fails on purpose')==1)
        check('the frames were made by NVENC, then by libx264',codecs==['h264_nvenc','libx264'],codecs)
        check("KRdp's journal names both, in that order",[l.rsplit('the encoder is ',1)[1].split()[0].strip('.;,') for l in named]==codecs,len(named))
    elif case=='two':
        # FRAME <time> <codec> <width> <height> <encoder>: the frames of each encoder (one stream may have two, its first
        # and its remade one)
        enc={}
        for l in log.splitlines():
            if l.startswith('FRAME '):
                f=l.split(); enc.setdefault(f[5] if len(f)>5 else '?',[]).append(float(f[1]))
        for k,v in enc.items(): print('encoder',k,'frames',len(v),'first',v[0],'last',v[-1])
        refused='converted on the processor' in log
        remakes=log.count('remaking the encoder')
        print('conversion:',conversion_said(log),'remakes:',remakes,'marks:',{k:round(v-events['client_b'],2) for k,v in events.items()})
        times(log,events)
        check('every accepted frame was encoded by h264_nvenc',frame_encoders(log)==['h264_nvenc'],frame_encoders(log))
        check('each stream remade its encoder once with the card\'s conversion, never with the processor\'s',remakes==(0 if refused else 2),remakes)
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
        check('every accepted frame was encoded by h264_nvenc, and the encoder was remade exactly once',frame_encoders(log)==['h264_nvenc'] and log.count('remaking the encoder')==1,frame_encoders(log))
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
if case not in ('close','spectacle','gone','gonerec') and not os.environ.get('GDB'):
    ended_cleanly("KRdp's server",log)
print('VERDICT:','PASS' if all(checks) else 'FAIL',f'({sum(checks)} of {len(checks)} checks)')
sys.exit(0 if all(checks) else 1)
