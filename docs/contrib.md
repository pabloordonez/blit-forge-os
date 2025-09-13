# Contributing & Dev Environment

## Toolchain

- Zig 0.12+
- SDL2 development libraries
- miniaudio (vendored header later)
- VS Code or Cursor (recommended), with Zig extension and `zls`

## Windows Setup

1. Install Zig from <https://ziglang.org/download/>
2. Download SDL2 Dev package (MSVC) from <https://www.libsdl.org>
3. Add SDL2 include/lib paths to your build, and place `SDL2.dll` next to the exe
4. Build (once the Zig project is scaffolded):
    - `zig build run`

## Raspberry Pi (Pi 4/5)

1. Raspberry Pi OS Lite (64‑bit)
2. `sudo apt install libsdl2-2.0-0 libsdl2-dev alsa-utils`
3. Set env for KMSDRM/ALSA if needed:
    - `SDL_VIDEODRIVER=kmsdrm`
    - `SDL_AUDIODRIVER=alsa`
4. Deploy binary and run as a systemd service (service file to come)

## Building for Pi from Linux

- Install cross‑tools: `aarch64-linux-gnu-gcc` (for SDL2 linkage)
- Use Zig target: `-Dtarget=aarch64-linux-gnu`

## Repo Conventions

- Keep modules small; write docstrings for public functions
- Update docs on architecture/PRD changes
- Record progress in `docs/tracking.md`

## Running

- Windows: run natively in a window or fullscreen
- Pi: fullscreen KMSDRM; no X/Wayland required
