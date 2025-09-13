# Tracking

## Status Log

- [ ] M1: Compositor & UI Skeleton — Not started
- [ ] M2: VM + Plasma Demo — Not started
- [ ] M3: Editors — Not started
- [ ] M4: Pi Deploy & Tuning — Not started
- [ ] M5: Buildroot Image — Not started

## Decisions Log

- Language: Zig
- VM: register‑based, 16 regs, 16:16 fixed
- Editor base res: 1280×720 (800×600 fallback)
- Game surface: 320×240, 8‑bit palette
- Backend: SDL2 (Win32/KMSDRM), miniaudio

## Checklists

### M1 Checklist

- [ ] SDL2 window + renderer/texture
- [ ] Backbuffer RGBA8888 at 1280×720
- [ ] IMGUI primitives (button, label, slider)
- [ ] Text rendering with bitmap font
- [ ] Window creation/move/close

### M2 Checklist

- [ ] Bytecode format and loader
- [ ] Interpreter switch + pre‑decode
- [ ] 8‑bit framebuffer + palette LUT
- [ ] Plasma demo bytecode
- [ ] Hot reload on file change

### M3 Checklist

- [ ] ScriptBook editing + syntax coloring
- [ ] PixelBench tools (brush/fill/select)
- [ ] Sprite sheet save/load
- [ ] Mixer events from VM
- [ ] Tracker grid UI scaffold

### M4 Checklist

- [ ] Pi OS Lite service
- [ ] KMSDRM env + audio config
- [ ] Performance profiling on Pi
- [ ] Input smoothing/debounce

### M5 Checklist

- [ ] Buildroot defconfig
- [ ] Image boots into app as init
