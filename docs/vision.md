# Vision

BlitForge OS boots into a focused, retro‑inspired creation environment where constraints amplify creativity. It replaces the heavy desktop with a full‑screen editor that hosts code, pixels, and sound — everything needed to build and play.

## Principles

- Boot into creativity: no window manager or desktop required on target devices.
- Retro constraints: low‑res graphics, palette workflows, simple audio, deterministic performance.
- Safety without GC: explicit memory, predictable execution, and portable builds.
- One codebase, many targets: Windows for development, Raspberry Pi 4/5 for deployment, Linux VMs for parity.
- Everything visible: software compositor and simple IMGUI — no hidden magic.

## Experience Goals

- Editor renders at 1280×720 (or 1024×768/800×600 fallback) with a clean in‑app window system.
- One‑click run: compile and run the current cartridge in a VM window with hot reload.
- Tight iteration loop: sprite and music editors update running games live.
- 60 FPS at retro resolutions for effects like plasma, fire, and scrollers.
- Low‑latency audio with a simple but expressive tracker.

## Out of Scope (for v1)

- 3D graphics, modern GPU shaders, network play, scripting GC.
- Desktop environments (X/Wayland) on target Pi builds.
