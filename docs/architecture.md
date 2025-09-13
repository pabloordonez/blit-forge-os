# Architecture

## Overview

- Core language/runtime: Zig
- Graphics/input: SDL2 (Win32, KMSDRM). Fullscreen, single backbuffer.
- Audio: miniaudio (48kHz, 16‑bit), software mixer.
- VM: register‑based bytecode interpreter (16 x 32‑bit GPR, 16:16 fixed‑point helpers).
- Editors: in‑app window manager (Backplane) with ScriptBook, PixelBench/SpriteForge, ByteSound.

## Display & Compositor

- Editor backbuffer: `RGBA8888`, base 1280×720, presented via SDL2.
- Game surfaces: 8‑bit pal framebuffers (e.g., 320×240); palette LUT → RGBA; scale with nearest.
- Windows: software layers (title bar, content, focus); Z‑order and tiling; keyboard/mouse routing.

## VM Design

- Registers: r0..r15 (r14=sp, r13=fp, r15=ip logical).
- Words: 32‑bit; fixed‑point 16:16 for math; look‑up trig tables.
- Segments per instance: code (RO), data (RO), stack, heap (arena), mapped IO (FB, palette, input).
- Dispatch: pre‑decoded instruction array; tight switch‑dispatch; optional instruction budget per frame.

### Instruction Encoding (32‑bit)

- RRR: `[8 op | 4 rd | 4 ra | 4 rb | 12 unused]`
- RI: `[8 op | 4 rd | 4 ra | 16 imm]`
- IMM32: op followed by 32‑bit immediate (for wide constants/addresses).

### Core Ops (initial)

- ALU: add, sub, mul, mulhi, shl, shr, sar, and, or, xor, not, min, max, abs
- Saturating: add.sat, sub.sat
- Fixed helpers: fmul16, fdiv16, fsin16, fcos16, frand16
- Move/const: mov, movi, lea, xchg, bswap, clz, ctz
- Loads/stores: ld/st byte/half/word (base+imm / base+reg)
- Control: j, bz, bnz, blt, bge, call, ret
- System/IO: sys `<id>`, yield

### Syscalls (draft)

1. time_ms() -> rD
2. input_mask(win) -> rD
3. create_window(w,h,flags) -> handle
4. bind_window(handle) -> maps FB & stride to registers
5. audio_submit(ptr, frames) or audio_event(ch, note, vol)
6. file_load(path_id, dst, max) -> size
7. log(ptr,len)
8. hot_reload()

### Memory‑Mapped IO

- FB: pointer/stride exposed via bind; VM writes pixels.
- Palette: 256×RGBA or RGB332→RGBA LUT in host; VM writes 256×RGB entries.
- Input state: bitmask per window; read‑only to VM.

## Audio

- Mixer: voices (PCM/wave/square/noise), ADSR, simple filters.
- Tracker: patterns/sequences; VM interacts via events and shared state.
- Callback thread: render into ring buffer; main thread pushes commands.

## Input

- SDL2 events → window focus → per‑window state.
- Gamepads optional later; start with keyboard/mouse.

## OS & Boot

- Windows: run natively with SDL2 (win32 backend).
- Raspberry Pi: Raspberry Pi OS Lite (service) → later Buildroot booting straight into app.
- KMSDRM on Pi, no X/Wayland. Env: `SDL_VIDEODRIVER=kmsdrm`, `SDL_AUDIODRIVER=alsa`.

## Files & Carts

- Source `.bf`, assembly `.bfasm`, bytecode `.bfbc`, cartridge `.bfcart` (chunked), sprites `.bfspr`, music `.bftune`, palette `.bfpal`.
