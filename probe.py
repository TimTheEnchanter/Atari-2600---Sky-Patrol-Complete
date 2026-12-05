"""Reusable harness: run a ROM (F8/F6) with scripted input and per-frame callbacks."""
import sys
sys.path.insert(0,'/home/claude/tools')
src=open('/home/claude/tools/compare.py').read().replace("if __name__=='__main__':","if False:")
exec(src)
from py65.devices.mpu6502 import MPU
class Game:
    def __init__(s,path,kind):
        rom=open(path,'rb').read();s.m=Mem(rom,kind);s.m.light=True
        s.cpu=MPU(memory=s.m);s.m.cpu=s.cpu
        s.cpu.pc=rom[(s.m.nb-1)*4096+0xffc]|rom[(s.m.nb-1)*4096+0xffd]<<8
        s.waits=[];s.minsp=0xFF
    def R(s,a): return s.m.ram[a-0x80]
    def W(s,a,v): s.m.ram[a-0x80]=v
    def frames(s,n,swcha=0xFF,swchb=None,fire=0x80,each=None):
        m=s.m;cpu=s.cpu;m.swcha=swcha;m.inpt4=fire
        if swchb is not None:m.swchb=swchb
        for _ in range(n):
            t=m.frames+1
            while m.frames<t:
                pc=cpu.pc
                if pc in(0x1485,0x14A3,0x14BF,0x14D3,0x14EB,0x1502,0x3219):
                    if not s.waits or s.waits[-1][0]!=(m.frames,pc): s.waits.append(((m.frames,pc),m.timer))
                c0=cpu.processorCycles;cpu.step();dc=cpu.processorCycles-c0
                if cpu.sp<s.minsp: s.minsp=cpu.sp
                if m.wsync: m.wsync=False;e=(76-(cpu.processorCycles%76))%76;cpu.processorCycles+=e;dc+=e
                m.timer-=dc
            if each: 
                if each(s)=='stop': return
    def start(s,diffA=True):
        b=0x4B if diffA else 0x0B
        s.frames(20,swchb=b);s.frames(3,swchb=b&~1);s.frames(5,swchb=b)
        def _f(g):
            if g.R(0xF1)==0: return 'stop'
        s.frames(400,each=_f)      # M6: wait out the course intro card
    def slack(s): return min(t for _,t in s.waits) if s.waits else None
