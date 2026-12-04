"""Run two ROMs (F8 original, F6 port) on the same input script; compare TIA writes per frame."""
import sys
from py65.devices.mpu6502 import MPU
class Mem:
    def __init__(s,rom,kind):
        s.rom=rom;s.kind=kind;s.nb=len(rom)//4096;s.bank=s.nb-1
        s.ram=[0]*128;s.swcha=0xFF;s.swchb=0x4B;s.timer=0;s.tdiv=1;s.inpt4=0x80
        s.frames=0;s.vs=False;s.log=[];s.light=False;s.h=[];s.disp=False;s.base=0;s.acc=0;s.cpu=None;s.vbcyc=None;s.wsync=False
    def hs(s,a):
        if not a&0x1000: return
        o=a&0xfff
        if s.kind=='F8' and o in(0xff8,0xff9): s.bank=o-0xff8
        if s.kind=='F6' and 0xff6<=o<=0xff9: s.bank=o-0xff6
    def __getitem__(s,a):
        if isinstance(a,slice): return [s[i] for i in range(*a.indices(0x10000))]
        a&=0x1fff
        if a&0x1000: s.hs(a);return s.rom[s.bank*4096+(a&0xfff)]
        if a&0x80 and not a&0x200: return s.ram[a&0x7f]
        if a&0x280==0x280:
            r=a&0x297
            if r==0x280:return s.swcha
            if r==0x282:return s.swchb
            if r&0x284==0x284:
                if r&1: return 0x80 if s.timer<0 else 0
                return (s.timer//s.tdiv)&0xff if s.timer>=0 else 0xff
            return 0
        if a<0x80 and (a&0xf)==0xc: return s.inpt4
        return 0
    def __setitem__(s,a,v):
        if isinstance(a,slice):
            for i,x in zip(range(*a.indices(0x10000)),v): s[i]=x
            return
        a&=0x1fff
        if a&0x1000: s.hs(a);return
        if a&0x80 and not a&0x200: s.ram[a&0x7f]=v;return
        if a&0x280==0x280:
            r=a&0x297
            if r in(0x294,0x295,0x296,0x297):
                s.tdiv={0x294:1,0x295:8,0x296:64,0x297:1024}[r];s.timer=v*s.tdiv
            return
        if a<0x80:
            r=a&0x3f;c=s.cpu.processorCycles
            if r==0:
                if v&2: s.vs=True
                elif s.vs: s.vs=False;s.frames+=1
            if r==1 and not v&2: s.vbcyc=c
            if r==2: s.wsync=True
            if s.light:
                if r==1:
                    s.disp=not(v&2)
                    if s.disp: s.base=c
                    else: s.h.append(s.acc);s.acc=0
                elif s.disp: s.acc=hash((s.acc,r,v,c-s.base))
            else: s.log.append((s.frames,r,v,None if s.vbcyc is None else c-s.vbcyc))
def run(path,kind,script,light=False):
    rom=open(path,'rb').read();m=Mem(rom,kind);m.light=light;cpu=MPU(memory=m);m.cpu=cpu
    cpu.pc=rom[(m.nb-1)*4096+0xffc]|rom[(m.nb-1)*4096+0xffd]<<8
    slack=[];waits={}
    for (n,swcha,swchb) in script:
        m.swcha=swcha;m.swchb=swchb;target=m.frames+n
        while m.frames<target:
            pc=cpu.pc
            if pc in (0x1485,0x14A3,0x14BF,0x14D3,0x14EB,0x1502,0x3219) and (m.frames,pc) not in waits:
                waits[(m.frames,pc)]=m.timer
            c0=cpu.processorCycles;cpu.step();dc=cpu.processorCycles-c0
            if m.wsync: m.wsync=False;e=(76-(cpu.processorCycles%76))%76;cpu.processorCycles+=e;dc+=e
            m.timer-=dc
    return m,waits
if __name__=='__main__':
    A,B=sys.argv[1],sys.argv[2]
    U,D,L,R,N=0xEF,0xDF,0xBF,0x7F,0xFF
    script=[(20,N,0x4B),(3,N,0x4A),(5,N,0x4B),(3,N,0x49),(5,N,0x4B),(3,N,0x4A),(10,N,0x4B),
            (200,U,0x4B),(60,R,0x4B),(150,N,0x4B),(60,L,0x4B),(150,D,0x4B),(250,U,0x0B),(100,N,0x0B)]
    ma,wa=run(A,'F8',script);mb,wb=run(B,'F6',script)
    print('frames',ma.frames,mb.frames)
    from collections import defaultdict
    fa=defaultdict(list);fb=defaultdict(list)
    for f,r,v,c in ma.log: fa[f].append((r,v))
    for f,r,v,c in mb.log: fb[f].append((r,v))
    bad=[f for f in fa if fa[f]!=fb.get(f)]
    print('frames with different TIA write sequence:',len(bad),bad[:10])
    # kernel timing: writes after VBLANK off, cycle offsets
    ka=[(f,r,v,c) for f,r,v,c in ma.log if c is not None and c>=0]
    kb=[(f,r,v,c) for f,r,v,c in mb.log if c is not None and c>=0]
    print('post-VBLANK writes identical incl. cycle timing:',ka==kb, len(ka))
    print('RAM identical at end:',ma.ram==mb.ram)
    ma_s=min(wa.values());mb_s=min(wb.values())
    print('min timer cycles left at wait loops  orig: %d  port: %d'%(ma_s,mb_s))
    print('score',bytes(mb.ram[0x3E:0x41]).hex(),'screen',mb.ram[0x2F],'alt',mb.ram[0x43])

def kernel_writes(m):
    out=[];on=False;base=0
    for f,r,v,c in m.log:
        if r==1:
            on = not (v&2)
            if on: base=c
            continue
        if on: out.append((f,r,v,c-base))
    return out
