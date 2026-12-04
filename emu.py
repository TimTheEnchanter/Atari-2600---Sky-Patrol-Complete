"""Tiny headless VCS harness (CPU + RIOT + F8 + TIA write log) for RAM/behaviour probing."""
import sys
from py65.devices.mpu6502 import MPU
rom=open(sys.argv[1],'rb').read()
class Mem:
    def __init__(s):
        s.bank=1;s.ram=[0]*128;s.swcha=0xFF;s.swchb=0x0B;s.timer=0;s.tdiv=1;s.cyc=0;s.tia={};s.inpt4=0x80
        s.rd=set();s.wr=set();s.audv0=[];s.frames=0;s.vsync_on=False
    def hs(s,a):
        if a&0x1000 and (a&0xfff) in(0xff8,0xff9): s.bank=(a&0xfff)-0xff8
    def __getitem__(s,a):
        if isinstance(a,slice): return [s[i] for i in range(*a.indices(0x10000))]
        a&=0x1fff
        if a&0x1000:
            s.hs(a);return rom[s.bank*4096+(a&0xfff)]
        if a&0x80 and not a&0x200:
            s.rd.add(0x80|a&0x7f);return s.ram[a&0x7f]
        if a&0x280==0x280:
            r=a&0x297
            if r==0x280:return s.swcha
            if r==0x282:return s.swchb
            if r&0x284==0x284:
                if r&1: return 0x80 if s.timer<0 else 0
                return max(s.timer,0)//s.tdiv&0xff if s.timer>=0 else 0xff
            return 0
        if a<0x80 and (a&0xf)==0xc: return s.inpt4
        return 0
    def __setitem__(s,a,v):
        if isinstance(a,slice):
            for i,x in zip(range(*a.indices(0x10000)),v): s[i]=x
            return
        a&=0x1fff
        if a&0x1000: s.hs(a);return
        if a&0x80 and not a&0x200: s.wr.add(0x80|a&0x7f);s.ram[a&0x7f]=v;return
        if a&0x280==0x280:
            r=a&0x297
            if r in(0x294,0x295,0x296,0x297):
                s.tdiv={0x294:1,0x295:8,0x296:64,0x297:1024}[r];s.timer=v*s.tdiv
            return
        if a<0x80:
            r=a&0x3f
            if r==0:
                if v&2: s.vsync_on=True
                elif s.vsync_on: s.vsync_on=False;s.frames+=1
            if r==0x19: s.audv0.append((s.frames,v))
            s.tia[r]=v
            if r==2: s.wsync=True
m=Mem();cpu=MPU(memory=m)
cpu.pc=rom[0x1ffc]|rom[0x1ffd]<<8
def run_frames(n,swcha=0xFF,fire=0x80):
    m.swcha=swcha;m.inpt4=fire;target=m.frames+n;steps=0
    while m.frames<target and steps<3_000_000:
        c0=cpu.processorCycles;cpu.step();dc=cpu.processorCycles-c0
        if getattr(m,'wsync',False): m.wsync=False;dc+= (76-(cpu.processorCycles%76))%76
        m.timer-=dc;steps+=1
    return steps
if __name__=='__main__':
    print('boot',run_frames(30))
    m.rd=set();m.wr=set()
    m.swchb=0x0A;run_frames(3);m.swchb=0x0B  # press reset
    run_frames(30)
    print('AUDV0 idle',set(v for f,v in m.audv0[-20:]))
    m.audv0=[];run_frames(30,fire=0x00);print('AUDV0 fire',set(v for f,v in m.audv0))
    m.audv0=[];run_frames(30,swcha=0xEF);print('AUDV0 up',set(v for f,v in m.audv0))
    run_frames(600,swcha=0xEF); run_frames(1200,swcha=0x7F)
    print('frames',m.frames,'bank',m.bank)
    used=sorted(m.rd|m.wr)
    print('RAM never touched:',' '.join('%02X'%a for a in range(0x80,0x100) if a not in used))
    print('RAM dump',bytes(m.ram).hex(' '))
