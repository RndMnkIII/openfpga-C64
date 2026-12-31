# SPDX-License-Identifier: GPL-3.0-or-later
# Minimal interpreter for the Chip32 opcodes used by loader.asm (encodings from chip32.vm.arch). Not the real VM.
# From openfpga-System32.   test_loader.py <loader.bin>
import struct, sys
code = open(sys.argv[1],'rb').read()
def run(files, start=2, regs=None):
    m = bytearray(8192); m[:len(code)] = code
    r=list(regs or [0]*16); pc=start; z=c=0; stack=[]; log=''; core=None; loads=[]; fh=None; pos=0; host=[]
    w=lambda a:m[a]|m[a+1]<<8
    for step in range(200000):
        op=w(pc); pc+=2; hi=op>>8; a=(op>>4)&15; b=op&15
        if op>=0x6000:
            nib=op>>12; addr=(op&0x0fff)<<1
            cond={6:True,7:not z,8:z,9:not c,10:c,11:True,12:not z,13:z,14:not c,15:c}[nib]
            if cond:
                if nib>=11: stack.append(pc)
                pc=addr
        elif 0x08<=hi<=0x0f or 0x18<=hi<=0x1f:
            reg=b
            if hi<0x10: imm=w(pc); pc+=2
            else: imm=w(pc)|w(pc+2)<<16; pc+=4
            f=hi&7
            v=[imm, r[reg]&imm, r[reg]|imm, r[reg]^imm, r[reg]+imm, r[reg]-imm, r[reg]-imm, r[reg]&imm][f]
            c=int(v<0 or v>0xffffffff); v&=0xffffffff; z=int(v==0)
            if f<6: r[reg]=v
        elif 0x28<=hi<=0x2f:
            d,s=b,a; f=hi&7
            v=[r[s], r[d]&r[s], r[d]|r[s], r[d]^r[s], r[d]+r[s], r[d]-r[s], r[d]-r[s], r[d]&r[s]][f]
            c=int(v<0 or v>0xffffffff); v&=0xffffffff; z=int(v==0)
            if f<6: r[d]=v
        elif hi==0x25: r[b]>>=a+1; z=int(r[b]==0)
        elif hi==0x32: r[b]=m[r[a]]; z=int(r[b]==0)
        elif hi==0x06:
            ad=w(pc); pc+=2; r[b]=struct.unpack_from('<I',m,ad)[0]
        elif hi==0x40:
            p=r[b]; e=m.index(0,p); log+=m[p:e].decode()
        elif hi==0x41: log+='%02x'%(r[b]&255)
        elif hi==0x42:
            if b==0 and a==0: pc=stack.pop()
        elif hi==0x46: return dict(exit=b,log=log,core=core,loads=loads,host=host,regs=r)
        elif hi==0x53:
            s=r[b]; z=int(s in files)
            assert fh is None
            assert core is not None or (regs and regs[13]), 'LOADF before CORE'
            loads.append(s) if z else None
        elif hi==0x56:
            d,s=b,a; z=int(r[d] in files)
            if z: assert fh is None; fh=files[r[d]]; pos=0; r[s]=len(fh)
        elif hi==0x57: fh=None
        elif hi==0x59:
            d,s=b,a; n=r[s]; z=int(pos+n<=len(fh))
            if z: m[r[d]:r[d]+n]=fh[pos:pos+n]; pos+=n
        elif hi==0x5b: core=r[b]
        elif hi==0x5c: host.append(r[b])
        elif hi==0x5d: z=int(r[b] in files)
        else: raise Exception('op %04x at %x'%(op,pc-2))
    raise Exception('loop')
def expect(cfg):
    if cfg is None or not cfg & 0x20: return 0
    snac, video = cfg & 0x1f, cfg >> 10 & 15
    pads = 1 if snac in (0x10, 0x11, 0x12, 0x13, 0x15) else 0
    return 2 * (1 if video in (3, 4) else 2 if 5 <= video <= 9 else 0) + pads

configs = [None] + [snac | en << 5 | assign << 6 | video << 10 | flags << 14
                    for snac in range(32) for en in (0, 1) for assign in (0, 3)
                    for video in range(16) for flags in (0, 3)]
for cfg in configs:
    files = {} if cfg is None else {10: struct.pack('<I', cfg)}
    res = run(files)
    assert res['exit'] == 0 and res['core'] == expect(cfg) and res['host'] == [0x4002], (cfg, res)
    assert res['loads'] == ([] if cfg is None else [10]), (cfg, res)
# every file slot in use is announced to the core, after analogizer.bin
for used in ([2], [0, 1, 2, 4, 5]):
    res = run({10: struct.pack('<I', 0x2d), **{n: b'' for n in used}})
    assert res['loads'] == [10] + used and res['host'] == [0x4002], (used, res)
    res = run({n: b'' for n in used})
    assert res['loads'] == used and res['core'] == 0, (used, res)
res = run({10: b'\x01\x02'})            # short file
assert res['exit'] == 0 and res['core'] == 0, res
# the user picks a file: the program runs again with the registers kept
boot = run({10: struct.pack('<I', 0x2d)})
for slot in (0, 1, 2, 4, 5):
    regs = list(boot['regs']); regs[0] = slot
    res = run({10: b'', slot: b''}, regs=regs)
    assert res['exit'] == 0 and res['core'] is None and res['loads'] == [slot] and res['host'] == [0x4002], (slot, res)
print('OK', len(configs) + 10, 'runs')
