#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""sweep.py ROWDIR...: for each slide made during the `freeze` scenario, the pause it lies nearest to and KWin's late turns in the second before it."""
import re,sys
for r in sys.argv[1:]:
    ev=[]
    for l in open(r+"/wlcount.log"):
        t=float(l.split()[0])%86400
        if "slide_manager@" in l and ".create(" in l: ev.append((t,"SLIDE"))
        elif "loop late" in l: ev.append((t,"late "+l.split()[3]))
    n=0; at={}
    for l in open(r+"/session.log"):
        m=re.match(r"(\d+):(\d+):([\d.]+) paused at ([\d.]+)",l)
        if m: at[int(m[1])*3600+int(m[2])*60+float(m[3])]=m[4]
    first=min(at)-2
    for t,w in ev:
        if w=="SLIDE" and t>first:
            p=min(at,key=lambda x:abs(x-t)); near=[x for x in ev if x[1].startswith("late") and 0<=t-x[0]<1]
            print(r.split("/")[-1],"slide %.3f"%t,"nearest pause end %+.3f s, FREEZE_AT %s;"%(t-p,at[p]),"late turns before:",["%s, %.0f ms before"%(x[1],(t-x[0])*1000) for x in near])
