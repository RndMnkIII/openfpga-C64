// SPDX-License-Identifier: GPL-3.0-or-later
// Chip32 loader for RndMnkIII.openfpga-C64_Analogizer: picks one of six bitstreams
// from analogizer.bin (data slot 10).
//
//   core id = video * 2 + pads
//   video: 0 RGBS/RGsB/YPbPr, 1 Y/C (types 3, 4), 2 VGA 31 kHz (types 5-9)
//   pads:  0 group A, 1 PSX and N64 (SNAC types 0x10-0x13 and 0x15)
// No file, or the Analogizer disabled (bit 5), boots core 0.
//
// With Chip32 the program does the whole load: CORE, then LOADF, then HOST.
// The core's data slots are deferload: LOADF only announces them to the core. Note: on
// Chip32, LD also updates Z, so nothing may sit between a flag-setting instruction
// and its conditional jump.

architecture chip32.vm
output "loader.bin", create

constant slot_ana  = 10
constant host_init = 0x4002
constant rambuf    = 0x1b00

jp error_handler            // 0x0000 error vector
                            // 0x0002 start vector
// Runs again when the user picks a file (R0 = its slot id), with the registers
// kept (r13 is 0 only on the first run). Then the FPGA must stay as it is: CORE
// would wipe the core.
cmp r13,#1
jp nz,boot
queryslot r0
jp nz,start
loadf r0                    // a deferload slot: only tells the core the new size
jp start
boot:
ld r13,#1
ld r12,#0                   // core id
ld r10,#0                   // 1: analogizer.bin was read
ld r3,#slot_ana
queryslot r3                // never open a missing file: it pops the browser
jp nz,load_core
open r3,r2                  // r2 = size
jp nz,load_core
ld r3,#rambuf
ld r4,#4
read r3,r4
jp nz,close_only
ld.l r11,(rambuf)           // little-endian configuration word
close
ld r10,#1

ld r1,r11
and r1,#0x20                // Analogizer enabled?
cmp r1,#0
jp z,load_core

ld r1,r11                   // pads
and r1,#0x1F
cmp r1,#0x15
jp z,pads_b
and r1,#0x1C                // 0x10-0x13
cmp r1,#0x10
jp nz,video
pads_b:
ld r12,#1

video:
ld r1,r11
lsr r1,#10
and r1,#0x0F
cmp r1,#3
jp z,yc
cmp r1,#4
jp z,yc
cmp r1,#5
jp z,vga
cmp r1,#6
jp z,vga
cmp r1,#7
jp z,vga
cmp r1,#8
jp z,vga
cmp r1,#9
jp z,vga
jp load_core
yc:
add r12,#2
jp load_core
vga:
add r12,#4
jp load_core

close_only:
close
load_core:
ld r1,#msg_core
printf r1
hex.b r12
ld r1,#msg_nl
printf r1
core r12                    // configure the FPGA first: LOADF writes into the running core
cmp r10,#1
jp nz,slots
ld r3,#slot_ana             // the core reads the same file at 0xF7000000
loadf r3

// Under Chip32 the core's table of slot sizes only lists what the program loads.
// LOADF on a deferload slot fills its entry; the core then reads the file itself.
slots:
ld r3,#0
queryslot r3
jp nz,slot_0
loadf r3
slot_0:
ld r3,#1
queryslot r3
jp nz,slot_1
loadf r3
slot_1:
ld r3,#2
queryslot r3
jp nz,slot_2
loadf r3
slot_2:
ld r3,#4
queryslot r3
jp nz,slot_3
loadf r3
slot_3:
ld r3,#5
queryslot r3
jp nz,slot_4
loadf r3
slot_4:
start:
ld r0,#host_init
host r0,r0
exit 0

error_handler:
ld r1,#msg_error
printf r1
exit 1

msg_core:
db "C64 core ",0
msg_nl:
db 10,0
msg_error:
db "Chip32 error",0
