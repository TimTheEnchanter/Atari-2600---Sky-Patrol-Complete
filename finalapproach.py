"""Start a course 2 screens before the ground crew, ride the low wind in and land."""
import sys
sys.argv,args=sys.argv[:1],sys.argv[1:]
exec(open('/home/claude/tools/probe.py').read())
rom,course=args[0],int(args[1])
n=open(rom,'rb').read();b3=n[0x3000:0x4000]
cm=b3.find(bytes([0x10,0x00,0x60,0x10,0xB0,0x60]))-32
import json as _j
_sym=_j.load(open(rom+'.sym')) if __import__('os').path.exists(rom+'.sym') else {}
cw=_sym['CourseWinds']-0x3000
target=list(b3[cm+course*32:cm+course*32+27]).index(0x90)
def px(a):
    f=a>>4;f=f-16 if f>7 else f
    return (a&15)*15-f
g=Game(rom,'F6');g.start(diffA=False);g.frames(5)
g.W(0xEF,(g.R(0xEF)&0xE7)|(course<<3));g.W(0xAF,target-2)
t0=g.m.frames
def bot(s):
    R=s.R;s.W(0xF2,0)
    y=R(0xA8+R(0xC2));alt=R(0xC3);h=y-0x40+alt;scr=R(0xAF)
    row=b3[cw+course*64+(R(0xF0)&0x30):][:11]
    gs=R(0xAE);t=R(0x84+gs)&0xF0
    if R(0xEF)&0x40 and COMMIT[0] and not R(0xF1)&0x80: COMMIT[0]=False   # landed but missed: hop
    if scr==target and t==0x90:
        d=px(R(0x96+gs))-px(R(0x96+R(0xC2)))
        w=R(0xE2);right=not (w&0x80)
        if R(0xEF)&0x40 and not COMMIT[0]:      # sitting on the ground off target: take off
            s.W(0xB4,0xC0);return
        # start down early: the wind carries us onto the crew during the descent
        if abs(d)<=8: COMMIT[0]=True
        if COMMIT[0] or (right and 0<d<=24) or ((not right) and -24<=d<0):
            s.W(0xB4,0x48)
            if R(0xF1)&0x80: return 'stop'
            return
        sign=1 if d>0 else -1
    else: sign=1 if scr<target else -1
    def v(L):
        w=row[L];sp=w&7
        return (sp if not w&0x80 else -sp)*sign
    L=max(range(1,3),key=v) if max(v(1),v(2))>0 else 0
    tgt=L*30
    s.W(0xB4,0xC0 if h<tgt-4 else (0x50 if h>tgt+4 else 0x80))
    if R(0xF1)&0x80: return 'stop'
COMMIT=[False]
g.frames(12000,each=bot)
print('course %d final approach from screen %d: endState %02X after %d frames (%.1f s)'%(course+1,target-2,g.R(0xF1),g.m.frames-t0,(g.m.frames-t0)/60))
