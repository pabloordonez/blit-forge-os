# AGENTS.md

These are conventions and guardrails for agents (and contributors) working in BlitForge OS.

Scope: the entire repository unless a subfolder has its own `AGENTS.md`.

## Code Style & Structure

- Language: Zig (0.12+), with explicit allocators; no hidden allocations in hot paths.
- Modules: keep files small and focused; prefer `src/<area>/<file>.zig`.
- Names: prefix shared/internal modules with `bf_` (e.g., `bf_vm`, `bf_ui`).
- Safety: debug builds with assertions and bounds checks; release‑fast for runtime.
- Memory: global arena for long‑lived data; per‑frame scratch arenas for temps; no GC.

## VM & ABI

- VM is register‑based: 16 x 32‑bit GPRs, 16:16 fixed‑point helpers.
- Bytecode encoding is compact; prefer pre‑decoded instruction structs at load.
- Expose IO via memory‑mapped regions (FB, palette, input state) and syscalls for services (time, audio, window bind, file IO).
- Keep instruction set minimal; add superinstructions only for measured hotspots.

## Rendering

- Editor backbuffer: `RGBA8888` at 1280×720.
- Game surfaces: 8‑bit pal; convert via LUT to RGBA before compositing.
- Scaling: nearest neighbor, integer‑first.

## Audio

- Use `miniaudio` for capture/playback; software mixer at 48kHz 16‑bit.
- VM pushes notes/events; mixer renders on callback thread.

## Input

- SDL2 events initially; map to focused window; later evdev on Pi if needed.

## Docs & Tasks

- Keep docs current when changing architecture or requirements.
- Use `docs/tracking.md` to record decisions and progress.
- When adding features, propose acceptance criteria and update `docs/roadmap.md`.

## Do Not

- Do not introduce a GC.
- Do not depend on X/Wayland for Pi targets (use KMSDRM or direct DRM).
- Do not expand scope beyond retro constraints without discussion.
