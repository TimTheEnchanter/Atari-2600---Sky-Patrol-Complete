"""Emit DASM source for Sky Patrol (F8 8K). Usage: disasm.py rom out.asm"""
import sys,pickle
sys.path.insert(0,'/home/claude/tools')
from symbols import RAM,RAMDOC,LAB,NOTE
from py65.devices.mpu6502 import MPU
rom=open(sys.argv[1],'rb').read()
code=pickle.load(open('/home/claude/tools/code.pkl','rb'))
mpu=MPU()
L={'imp':1,'acc':1,'imm':2,'zpg':2,'zpx':2,'zpy':2,'inx':2,'iny':2,'rel':2,'abs':3,'abx':3,'aby':3,'ind':3}
BASE=[0x1000,0x3000]
TIA_W={0:'VSYNC',1:'VBLANK',2:'WSYNC',3:'RSYNC',4:'NUSIZ0',5:'NUSIZ1',6:'COLUP0',7:'COLUP1',8:'COLUPF',9:'COLUBK',0xA:'CTRLPF',0xB:'REFP0',0xC:'REFP1',0xD:'PF0',0xE:'PF1',0xF:'PF2',0x10:'RESP0',0x11:'RESP1',0x12:'RESM0',0x13:'RESM1',0x14:'RESBL',0x15:'AUDC0',0x16:'AUDC1',0x17:'AUDF0',0x18:'AUDF1',0x19:'AUDV0',0x1A:'AUDV1',0x1B:'GRP0',0x1C:'GRP1',0x1D:'ENAM0',0x1E:'ENAM1',0x1F:'ENABL',0x20:'HMP0',0x21:'HMP1',0x22:'HMM0',0x23:'HMM1',0x24:'HMBL',0x25:'VDELP0',0x26:'VDELP1',0x27:'VDELBL',0x28:'RESMP0',0x29:'RESMP1',0x2A:'HMOVE',0x2B:'HMCLR',0x2C:'CXCLR'}
TIA_R={0:'CXM0P',1:'CXM1P',2:'CXP0FB',3:'CXP1FB',4:'CXM0FB',5:'CXM1FB',6:'CXBLPF',7:'CXPPMM',8:'INPT0',9:'INPT1',0xA:'INPT2',0xB:'INPT3',0xC:'INPT4',0xD:'INPT5'}
RIOT={0x280:'SWCHA',0x281:'SWACNT',0x282:'SWCHB',0x283:'SWBCNT',0x284:'INTIM',0x285:'TIMINT',0x294:'TIM1T',0x295:'TIM8T',0x296:'TIM64T',0x297:'T1024T'}
READS={'LDA','LDX','LDY','BIT','CMP','CPX','CPY','AND','ORA','EOR','ADC','SBC'}
# decode instructions
ins=[{},{}]
for b in range(2):
    off=0
    for off in sorted(code[b]):
        pass
    seen=set()
    for off in sorted(code[b]):
        if off in seen: continue
        op=rom[b*4096+off];name,mode=mpu.disassemble[op];l=L[mode]
        if off+l>4096: break
        for k in range(l): seen.add(off+k)
        ins[b][off]=(name,mode,l,bytes(rom[b*4096+off:b*4096+off+l]))
# labels
labels=[{},{}]
def lab(b,off,kind):
    a=BASE[b]+off
    labels[b].setdefault(off,LAB.get(a,('L' if kind=='c' else 'D')+'%d_%04X'%(b,a)))
for b in range(2):
    for off,(name,mode,l,by) in ins[b].items():
        if mode=='rel':
            t=(off+2+(by[1]-256 if by[1]>127 else by[1]))&0xfff;lab(b,t,'c')
        elif l==3:
            a=by[1]|by[2]<<8
            if (a&0xF000)==BASE[b] and (a&0xfff) not in (0xff8,0xff9):
                lab(b,a&0xfff,'c' if name in('JMP','JSR') else 'd')
# cross-bank JMP targets: label in other bank too
for b in range(2):
    for off,(name,mode,l,by) in ins[b].items():
        if l==3:
            a=by[1]|by[2]<<8
            ob=1-b
            if (a&0xF000)==BASE[ob]: lab(ob,a&0xfff,'c')
def lname(b,a):
    for bb in (b,1-b):
        if (a&0xF000)==BASE[bb] and (a&0xfff) in labels[bb]: return labels[bb][a&0xfff]
    return None
RAMBASES=sorted(RAM)
def ramname(z):
    if z in RAM: return RAM[z]
    best=max([r for r in RAMBASES if r<=z],default=None)
    if best is not None and z-best<=12 and RAM[best] in ('objType','cloudType','objX','cloudX','objY','scoredFlags','score','digitPtr','p0GfxPtr','p1GfxPtr','p0ColPtr','p1ColPtr'): return '%s+%d'%(RAM[best],z-best)
    if z+1 in RAM: return '%s-1'%RAM[z+1]
    return None
def operand(b,name,mode,by,off):
    if mode in('imp',):return ''
    if mode=='acc':return ''
    if mode=='imm':return '#$%02X'%by[1]
    if mode=='rel':
        t=(off+2+(by[1]-256 if by[1]>127 else by[1]))&0xfff;return labels[b][t]
    if L[mode]==2:
        z=by[1]
        nm=None
        if z<0x80:
            nm=(TIA_R if name in READS else TIA_W).get(z)
        if nm is None and z>=0x80: nm=ramname(z)
        s=nm if nm else '$%02X'%z
        return {'zpg':s,'zpx':s+',X','zpy':s+',Y','inx':'(%s,X)'%s,'iny':'(%s),Y'%s}[mode]
    a=by[1]|by[2]<<8
    s=lname(b,a) or RIOT.get(a) or '$%04X'%a
    if a<0x100: return None  # forced absolute zp: emit bytes
    return {'abs':s,'abx':s+',X','aby':s+',Y','ind':'(%s)'%s}[mode]
out=['; Sky Patrol (Imagic, 1982, Brad Stewart) - unreleased prototype',
     '; Auto-generated disassembly, F8 8K. Rebuilds byte-identical.',
     '\tprocessor 6502','']
out+=['%-8s= $%02X'%(v,k) for k,v in sorted(TIA_W.items())]
out+=['%-8s= $%04X'%(v,k) for k,v in sorted(RIOT.items())]
rd=sorted(TIA_R.items())
out+=['%-8s= $%02X'%(v,k) for k,v in rd]
out.append('')
out.append('; ---- RAM ----')
for k in sorted(RAM): out.append('%-12s= $%02X\t; %s'%(RAM[k],k,RAMDOC.get(k,'')))
out.append('; $EF-$FB: unused (11 bytes). Stack grows down from $FF.')
out.append('')
F6=len(sys.argv)>3 and sys.argv[3]=='f6'
if F6:
    out+=['','\tinclude "newbanks.asm"\t; F6 banks 0 and 1 (new code)']
for b in range(2):
    if F6:
        out+=['','; ======== F6 BANK %d  (original bank %d: %s) ========'%(b+2,b,['display kernel','game logic'][b]),'\tSEG bank%d'%(b+2),'\tORG $%04X'%((b+2)*0x1000),'\tRORG $%04X'%BASE[b]]
    else:
        out+=['','; ======== BANK %d ========'%b,'\tSEG bank%d'%b,'\tORG $%04X'%(b*0x1000),'\tRORG $%04X'%BASE[b]]
    off=0;dbuf=[]
    def flush():
        global dbuf
        for i in range(0,len(dbuf),16):
            out.append('\t.byte '+','.join('$%02X'%x for x in dbuf[i:i+16]))
        dbuf=[]
    while off<4096:
        if F6 and b==1 and off==0x8C0:
            flush();out+=['','\tinclude "bank3hooks.asm"\t; fills $38C0-$3FEF']; off=0xFF0
        if BASE[b]+off in NOTE:
            flush();out.append(';'+'-'*70)
            for ln in NOTE[BASE[b]+off].split('\n'): out.append('; '+ln)
        if off in labels[b]:
            flush();out.append(labels[b][off])
        if off in ins[b]:
            name,mode,l,by=ins[b][off]
            # don't straddle a label inside instruction
            if any((off+k) in labels[b] for k in range(1,l)):
                dbuf.append(rom[b*4096+off]);off+=1;continue
            opd=operand(b,name,mode,by,off)
            flush()
            if opd is None or name=='???':
                cm=name
                if len(by)==3 and by[2]==0 and by[1]>=0x80: cm+=' %s%s'%(ramname(by[1]) or '$%02X'%by[1],{'abx':',X','aby':',Y'}.get(mode,''))+' (abs)'
                elif len(by)==3 and by[2]==0: cm+=' $%02X%s (abs)'%(by[1],{'abx':',X','aby':',Y'}.get(mode,''))
                out.append('\t.byte '+','.join('$%02X'%x for x in by)+'\t; '+cm)
            else:
                out.append('\t%s %s'%(name,opd) if opd else '\t'+name)
            off+=l
        else:
            dbuf.append(rom[b*4096+off]);off+=1
    flush()
open(sys.argv[2],'w').write('\n'.join(out)+'\n')
print('labels',len(labels[0]),len(labels[1]))
