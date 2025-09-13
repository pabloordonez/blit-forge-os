# BlitForge OS

Boot into creativity. Forge pixels, sound, and play.

BlitForge OS is a lean, retro‑inspired game creation environment that boots straight into its own editor UI on a minimal Linux base (and runs natively on Windows during development). It hosts a built‑in window manager and tools for code, sprites, and music, and executes games via a fast custom bytecode VM.

- Editor resolution: 1280×720 default (800×600 fallback)
- Game/VM surfaces: 320×240 8‑bit palette (scalable)
- Platform: Windows (dev), Raspberry Pi 4/5 (target), Linux VMs
- Core: Zig + SDL2 (KMSDRM/Win32) + miniaudio
- Scripting: Custom high‑level language → register‑based bytecode → VM

## Modules (Working Names)

- ScriptBook — code editor
- PixelBench / SpriteForge — sprite editor and animator
- ByteSound — music tracker and audio editor
- CartOgrapher — compiler from HL to bytecode
- ForgeAsm — assembler (.bfasm → .bfbc)
- Backplane — in‑app window manager/compositor
- ForgeCore — runtime and VM

## Quick Start (Windows / Dev)

1. Install Zig (0.12+)
2. Install SDL2 development libraries and ensure `SDL2.dll` is on `PATH` or next to the exe
3. Clone this repo and build (scaffolding to come):
    - zig build run

Raspberry Pi instructions and boot image notes live in `docs/contrib.md`.

## Documentation

- `docs/vision.md` — goals and experience principles
- `docs/architecture.md` — VM design, syscalls, window manager, audio, rendering
- `docs/prd.md` — product requirements and acceptance criteria
- `docs/roadmap.md` — milestones and deliverables
- `docs/tracking.md` — progress log and checklists
- `docs/naming.md` — naming and file types
- `docs/prompt-kit.md` — how to phrase tasks for the assistant
- `docs/contrib.md` — dev environment and build/run guides

## License

TBD (private during early development).

## Build (Windows)

- Ensure Zig 0.12+ is installed and on PATH
- Download SDL2 dev package (MSVC) and note include/lib paths, e.g.:
  - Include: `C:\SDL2\include`
  - Lib: `C:\SDL2\lib\x64`
- Place `SDL2.dll` next to the built exe (`zig-out\bin`) or on PATH

Build and run:

```shell
zig build -Dsdl2-include="C:\\SDL2\\include" -Dsdl2-lib="C:\\SDL2\\lib\\x64" run
```

If SDL2 is installed globally and discoverable, the `-D` paths are optional.

## Notes

- The app opens a resizable 1280x720 window, draws side panels, and shows a 320x240 paletted VM preview scaled 2x with a simple animated pattern.
- Press ESC or close the window to exit.

## Alternative: Environment variables

Instead of passing `-D` flags, set environment variables or use the provided VS Code task:

- `SDL2_INCLUDE_DIR` → e.g. `C:\SDL2\include`
- `SDL2_LIB_DIR` → e.g. `C:\SDL2\lib\x64`

Then simply run:

```shell
zig build run
```

Or use VS Code: Terminal → Run Task → "Build & Run (SDL2 via env)" and edit `.vscode/tasks.json` to point at your SDL2 install.

## SDL2 Environment Setup (Windows)

Run the helper script to set SDL2 paths as environment variables:

PowerShell (run as you):

```powershell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned -Force
./scripts/setup-sdl2-env.ps1 -Sdl2Root 'C:\SDL2' -Scope User -CopyDllToProject
```

- Scope can be `User` (default) or `Machine` (requires elevated PowerShell).
- The script sets `SDL2_INCLUDE_DIR` and `SDL2_LIB_DIR` and can copy `SDL2.dll` into `zig-out\bin` for runtime.
- Restart your terminal/VS Code to pick up the new environment variables.

Then build:

```shell
zig build run
```
