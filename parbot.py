"""Autopilot: ride the fastest rightward wind layer, then land on the ground crew.
usage: parbot.py rom course(0-3) maxframes"""
import sys,time
sys.argv,args=sys.argv[:1],sys.argv[1:]
exec(open('/home/claude/tools/probe.py').read())
rom,course,maxf=args[0],int(args[1]),int(args[2])
n=open(rom,'rb').read();b3=n[0x3000:0x4000]
import json as _j
_sym=_j.load(open(rom+'.sym')) if __import__('os').path.exists(rom+'.sym') else {}
cw=_sym['CourseWinds']-0x3000
def px(a):
    f=a>>4;f=f-16 if f>7 else f
    return (a&15)*15-f
cm=b3.find(bytes([0x10,0x00,0x60,0x10,0xB0,0x60]))-32
target=list(b3[cm+course*32:cm+course*32+27]).index(0x90)
g=Game(rom,'F6');g.start(diffA=False);g.frames(5)
g.W(0xEF,(g.R(0xEF)&0xE7)|(course<<3));t0=g.m.frames
st={'mode':'cruise','log':[],'lastscr':1}
def bot(s):
    R=s.R;s.W(0xF2,0)                       # ignore damage: measure route time
    y=R(0xA8+R(0xC2));alt=R(0xC3);h=y-0x40+alt
    row=b3[cw+course*64+(R(0xF0)&0x30):][:11]
    scr=R(0xAF)
    if scr!=st['lastscr']: st['log'].append((s.m.frames-t0,scr));st['lastscr']=scr
    gs=R(0xAE);t=R(0x84+gs)&0xF0
    def v(L,sign):
        w=row[L];sp=w&7
        return (sp if not w&0x80 else -sp)*sign
    if scr==target and t==0x90:
        # right-blowing wind raises the pixel value; steer onto the crew
        d=px(R(0x96+gs))-px(R(0x96+R(0xC2)))
        if abs(d)<=6:
            s.W(0xB4,0x40 if (alt>0 or y>0x50) else 0x58)     # come straight down
        else:
            sign=1 if d>0 else -1
            ok=[L for L in range(3) if v(L,sign)>0]
            L=max(ok,key=lambda k:v(k,sign)) if ok else 0
            tgt=L*30
            s.W(0xB4,0xC0 if h<tgt-6 else (0x50 if h>tgt+6 else 0x80))
    else:
        sign=1 if scr<target else -1
        span=range(3) if scr>=target-2 else range(9)    # ride in low for the last screens
        best=max(span,key=lambda L:(v(L,sign),L))
        tgt=best*30
        s.W(0xB4,0xC0 if h<tgt-6 else (0x50 if h>tgt+6 else 0x80))
    if TRACE and s.m.frames%400==0: print(s.m.frames-t0,'scr',scr,'balloonX %02X Y %02X alt %d h %d lvlWind %02X heat %02X gnd %02X objX %s'%(R(0x96+R(0xC2)),y,alt,h,R(0xE2),R(0xB4),R(0x84+gs),' '.join('%02X'%R(0x96+i) for i in range(4))))
    if R(0xF1)&0x80: return 'stop'
import os
TRACE=os.environ.get('TRACE')
T=time.time()
g.frames(maxf,each=bot)
won=g.R(0xF1)
print('course %d (crew on %d): first at target f%s; endState %02X frames %d (%.1f min) ticks %d screens@frames %s | %ds'%(course+1,target,next((f for f,sc_ in st['log'] if sc_==target),None),won,g.m.frames-t0,(g.m.frames-t0)/3600,(g.m.frames-t0)//128,st['log'][-4:],time.time()-T))
