"""Minimal two-pass assembler for the DASM subset this project emits. asm.py in.asm out.bin"""
import sys,re
from py65.devices.mpu6502 import MPU
mpu=MPU();OPS={}
for op,(n,m) in enumerate(mpu.disassemble):
    if n!='???': OPS.setdefault((n,m),op)
L={'imp':1,'acc':1,'imm':2,'zpg':2,'zpx':2,'zpy':2,'inx':2,'iny':2,'rel':2,'abs':3,'abx':3,'aby':3,'ind':3}
import os
def load(path):
    res=[]
    for line in open(path).read().splitlines():
        m=re.match(r'^\s+include\s+"([^"]+)"',line,re.I)
        if m: res+=load(os.path.join(os.path.dirname(path),m.group(1)))
        else: res.append(line)
    return res
src=load(sys.argv[1])
PC=[0]
def num(t,sym):
    t=t.strip()
    import re as _re
    parts=_re.split(r'(?<=[\w$*])\s*([+-])\s*(?=[\w$*%<>])',t)
    if len(parts)>1:
        v=num1(parts[0],sym)
        for i in range(1,len(parts),2):
            w=num1(parts[i+1],sym)
            if v is None or w is None: return None
            v=v+w if parts[i]=='+' else v-w
        return v
    return num1(t,sym)
def num1(t,sym):
    t=t.strip()
    if t=='*': return PC[0]
    m=re.fullmatch(r'([<>]?)(.+?)([+-]\d+)?',t)
    pre,base,add=m.groups()
    if base.startswith('$'):v=int(base[1:],16)
    elif base.startswith('%'):v=int(base[1:],2)
    elif base.isdigit():v=int(base)
    else: v=sym.get(base)
    if v is None: return None
    if add: v+=int(add)
    if pre=='<':v&=0xff
    if pre=='>':v=(v>>8)&0xff
    return v
def run(sym,final):
    out=bytearray(b'\xff'*0x10000);org=0;pc=0;maxo=0
    for ln,raw in enumerate(src):
        line=raw.split(';')[0].rstrip()
        if not line.strip(): continue
        m=re.match(r'^(\w+)\s*=\s*(.+)$',line)
        if m: sym[m.group(1)]=num(m.group(2),sym);continue
        if not line[0].isspace():
            parts=line.split(None,1);sym[parts[0]]=pc
            if len(parts)==1:continue
            line=' '+parts[1]
        t=line.strip().split(None,1);mn=t[0].upper();arg=t[1].strip() if len(t)>1 else ''
        if mn in('PROCESSOR','SEG','ECHO'):continue
        if mn=='ORG': org=num(arg,sym);continue
        if mn=='RORG': pc=num(arg,sym);continue
        if mn in('.BYTE','BYTE','DC.B'):
            for x in arg.split(','):
                v=num(x,sym);out[org]=(v or 0)&0xff;org+=1;pc+=1
            maxo=max(maxo,org);continue
        if mn in('.WORD','WORD','DC.W'):
            for x in arg.split(','):
                v=num(x,sym) or 0;out[org]=v&0xff;out[org+1]=v>>8;org+=2;pc+=2
            maxo=max(maxo,org);continue
        if mn=='ALIGN':
            n=num(arg,sym) or 256;pad=(-pc)%n
            for k in range(pad): out[org+k]=0xFF
            org+=pad;pc+=pad;maxo=max(maxo,org);continue
        if mn=='ALIGN256':
            pad=(-pc)%256
            for k in range(pad): out[org+k]=0xFF
            org+=pad;pc+=pad;maxo=max(maxo,org);continue
        if mn in('DS','DS.B'):
            a2=arg.split(',');PC[0]=pc;n=num(a2[0],sym) or 0;f=num(a2[1],sym) if len(a2)>1 else 0
            for k in range(n): out[org+k]=f&0xff
            org+=n;pc+=n;maxo=max(maxo,org);continue
        PC[0]=pc
        # instruction
        a=arg.replace(' ','')
        if a=='' : mode='imp' if (mn,'imp') in OPS else 'acc';v=None
        elif a.upper()=='A': mode='acc';v=None
        elif a.startswith('#'): mode='imm';v=num(a[1:],sym)
        elif re.fullmatch(r'\(.+,X\)',a,re.I): mode='inx';v=num(a[1:-3],sym)
        elif re.fullmatch(r'\(.+\),Y',a,re.I): mode='iny';v=num(a[1:-3],sym)
        elif a.startswith('('): mode='ind';v=num(a[1:-1],sym)
        else:
            idx=''
            if a.upper().endswith(',X'):idx='x';a=a[:-2]
            elif a.upper().endswith(',Y'):idx='y';a=a[:-2]
            v=num(a,sym)
            if (mn,'rel') in OPS: mode='rel'
            else:
                zp = v is not None and v<0x100
                mode={'':('zpg','abs'),'x':('zpx','abx'),'y':('zpy','aby')}[idx]
                mode=mode[0] if zp and (mn,mode[0]) in OPS else mode[1]
        op=OPS.get((mn,mode))
        if op is None: raise SystemExit('line %d: bad %s %s (%s)'%(ln+1,mn,arg,mode))
        l=L[mode];out[org]=op
        if mode=='rel':
            if v is not None:
                d=v-(pc+2)
                if final and not -128<=d<=127: raise SystemExit('line %d: branch range'%(ln+1))
                out[org+1]=d&0xff
        elif l==2: out[org+1]=(v or 0)&0xff
        elif l==3: out[org+1]=(v or 0)&0xff;out[org+2]=((v or 0)>>8)&0xff
        org+=l;pc+=l;maxo=max(maxo,org)
    return out[:maxo]
sym={}
run(sym,False);run(sym,False);b=run(sym,True)
open(sys.argv[2],'wb').write(b);print(sys.argv[2],len(b),'bytes')
import json
open(sys.argv[2]+'.sym','w').write(json.dumps({k:v for k,v in sym.items() if isinstance(v,int)}))  # SYMFILE
