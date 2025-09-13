# PRD — BlitForge OS v0.1

## Objective

Deliver a boot‑to‑editor environment for retro game creation that runs natively on Windows and on Raspberry Pi 4/5, with a custom bytecode VM capable of 60 FPS pixel demos at 320×240 and low‑latency audio.

## Users

- Solo hobbyists and small teams seeking retro constraints and fast iteration.

## Non‑Goals (v0.1)

- 3D, modern shaders, networking, GC‑based scripting, package manager.

## Requirements

- Editor UI
  - Fullscreen SDL2 app at 1280×720 (fallback 800×600)
  - In‑app window manager (Backplane): create/move/focus/close windows
  - Panels: Project, VM Preview, Console; resizable split views
  - Text rendering with bitmap font; basic IMGUI controls
- VM & Graphics
  - Register‑based VM (16 regs) with ~20 core ops
  - 8‑bit pal game surface (320×240) mapped to a VM window
  - 60 FPS plasma/fire demo in bytecode; hot reload of bytecode file
- Editors
  - ScriptBook: open/save, basic editing, token coloring, run/stop cartridge
  - PixelBench: 8‑bit sprite sheet editing (brush, fill, palette edit)
  - ByteSound (stub): tracker UI scaffold, beep notes via mixer
- Audio
  - miniaudio backend; software mixer (48kHz, 16‑bit)
  - VM → mixer events (notes, tempo) via shared state
- Platform
  - Windows: native build/run
  - Raspberry Pi: OS Lite + systemd service to auto‑start app; KMSDRM video

## Performance Targets

- Editor compositing at 1280×720 ≤ 4 ms/frame on Pi 4/5
- VM pixel fill for 320×240 plasma ≤ 8 ms/frame on Pi 4/5
- End‑to‑end frame budget ≤ 16.6 ms (60 FPS)
- Audio latency ≤ 25 ms total

## Telemetry/Debug

- FPS counter, VM instruction/sec, frame time breakdown
- Logging overlay; toggleable dev HUD

## Deliverables

- Executable (`blitforge`) for Windows
- Pi aarch64 binary and service file
- Example cartridge: plasma + fire demo (bytecode and source)
- Documentation: setup, usage, architecture

## Acceptance Criteria

- Runs smoothly at 60 FPS on Windows at 1280×720
- Runs at 60 FPS on Pi 4/5 with KMSDRM
- ScriptBook edits and runs a cartridge; PixelBench updates reflect in VM preview
- Audio beeps/notes audible without glitches
