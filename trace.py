import sys
from py65.devices.mpu6502 import MPU
from py65.disassembler import Disassembler
d=open(sys.argv[1],'rb').read()
# opcode lengths via py65 table
mpu=MPU();dis=Disassembler(mpu)
def oplen(op):
    name,mode=mpu.disassemble[op]
    return {'imp':1,'acc':1,'imm':2,'zpg':2,'zpx':2,'zpy':2,'inx':2,'iny':2,'rel':2,'abs':3,'abx':3,'aby':3,'ind':3,'zpi':2}.get(mode,1),name,mode
code=[set(),set()]
hot=[]
def trace(bank,pc):
    stack=[(bank,pc)]
    while stack:
        b,pc=stack.pop()
        while True:
            off=pc&0xfff
            if off in code[b]:break
            op=d[b*4096+off]
            l,name,mode=oplen(op)
            if name=='???':print('BAD op at bank',b,hex(pc));break
            for i in range(l):code[b].add((off+i)&0xfff)
            arg=d[b*4096+((off+1)&0xfff)]|(d[b*4096+((off+2)&0xfff)]<<8) if l==3 else d[b*4096+((off+1)&0xfff)]
            nb=b
            if l==3 and (arg&0x1000) and (arg&0xfff) in (0xff8,0xff9) and mode=='abs':
                nb=(arg&0xfff)-0xff8;hot.append((b,hex(pc),nb))
            if l==3 and not (arg&0x1000) and (arg&0xfff) in (0xff8,0xff9):
                nb=(arg&0xfff)-0xff8;hot.append((b,hex(pc),nb,'mirror'))
            npc=pc+l
            if name=='JMP' and mode=='abs': pc=arg;b=nb;continue
            if name=='JMP': print('indirect jmp',b,hex(pc),hex(arg));break
            if name=='JSR': stack.append((nb,arg))
            if mode=='rel':
                t=npc+(arg-256 if arg>127 else arg);stack.append((b,t))
            if name in ('RTS','RTI','BRK'):break
            pc=npc;b=nb
for b in range(2):
    v=d[b*4096+0xffc]|d[b*4096+0xffd]<<8
    trace(b,v)
print('hotspots',hot)
for b in range(2):print('bank',b,'code bytes',len(code[b]))
import pickle;pickle.dump(code,open('/home/claude/tools/code.pkl','wb'))
