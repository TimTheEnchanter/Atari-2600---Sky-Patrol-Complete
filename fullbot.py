"""Fly a whole course: cruise in the best layer, ride the low breeze for the last 2 screens, land.
usage: fullbot.py rom course(0-3) damage(0/1)"""
import sys
sys.argv,args=sys.argv[:1],sys.argv[1:]
exec(open('/home/claude/tools/probe.py').read())
rom,course,dmg=args[0],int(args[1]),int(args[2])
n=open(rom,'rb').read();b3=n[0x3000:0x4000];b0=n[0:0x1000]
cm=b3.find(bytes([0x10,0x00,0x60,0x10,0xB0,0x60]))-32
import json as _j
_sym=_j.load(open(rom+'.sym')) if __import__('os').path.exists(rom+'.sym') else {}
cw=_sym['CourseWinds']-0x3000
target=list(b3[cm+course*32:cm+course*32+27]).index(0x90)
def px(a):
    f=a>>4;f=f-16 if f>7 else f
    return (a&15)*15-f
g=Game(rom,'F6');g.start(diffA=False);g.frames(2)
g.W(0xEF,(g.R(0xEF)&0xE7)|(course<<3));g.W(0xB2,[100,125,200,225][course])
limit_ticks=None
import os
TR=os.environ.get('TRACE')
COMMIT=[False];st={'tears':0,'t0':g.m.frames}
def bot(s):
    R=s.R
    if not dmg: s.W(0xF2,0)
    if limit_ticks is None and R(0xF1)==0: pass
    y=R(0xA8+R(0xC2));alt=R(0xC3);h=y-0x40+alt;scr=R(0xAF)
    row=b3[cw+course*64+(R(0xB2)&0x30):][:11]
    gs=R(0xAE);t=R(0x84+gs)&0xF0
    st['tears']=max(st['tears'],R(0xF2)&3)
    if TR and s.m.frames%600==0: print(s.m.frames-st['t0'],'scr',scr,'h',h,'Y %02X alt %d'%(y,alt),'gnd %02X'%t,'commit',COMMIT[0],'landed',(R(0xEF)>>6)&1,'w %02X'%R(0xE2))
    if R(0xF1)&0x80: return 'stop'
    def v(L,sign):
        w=row[L];sp=w&7
        return (sp if not w&0x80 else -sp)*sign
    if scr==target and t==0x90:
        d=px(R(0x96+gs))-px(R(0x96+R(0xC2)))
        w=R(0xE2);right=not (w&0x80)
        if R(0xEF)&0x40 and COMMIT[0] and not R(0xF1)&0x80 and st.get('landf') is None: st['landf']=s.m.frames
        if st.get('landf') and s.m.frames-st['landf']>30: COMMIT[0]=False;st['landf']=None   # landed, missed: hop
        if R(0xEF)&0x40 and not COMMIT[0]: s.W(0xB4,0xC0);return
        if abs(d)<=8: COMMIT[0]=True
        if COMMIT[0] or (right and 0<d<=24) or ((not right) and -24<=d<0):
            s.W(0xB4,0x48);return
        sign=1 if d>0 else -1;span=range(1,3)
    else:
        if R(0xEF)&0x40 and COMMIT[0]: COMMIT[0]=False
        sign=1 if scr<target else -1
        span=range(1,3) if abs(scr-target)<=2 else range(9)
    L=max(span,key=lambda k:(v(k,sign),k))
    if v(L,sign)<=0 and abs(scr-target)<=2: L=0
    tgt=L*30
    s.W(0xB4,0xC0 if h<tgt-5 else (0x50 if h>tgt+5 else 0x80))
g.frames(40000,each=bot)
el=g.m.frames-st['t0'];timer_left=g.R(0xB2)
won=g.R(0xF1)&1 and g.R(0xF1)&0x80
print('course %d damage %s: %s after %d frames (%.1f min); limit %d ticks = %.1f min; max tears %d'%(
    course+1,'on ' if dmg else 'off',('WON' if won else 'endState %02X'%g.R(0xF1)),el,el/3600,
    [100,125,200,225][course],[100,125,200,225][course]*128/3600,st['tears']))
