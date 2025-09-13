# Roadmap

## Milestone 1 — Compositor & UI Skeleton (Week 1)

- SDL2 fullscreen app at 1280×720
- Backplane: windows, focus, basic layout (panels)
- Text rendering (bitmap font), IMGUI primitives
- FPS overlay and input handling

Done when: windows render and move; FPS and input visible; scales to 1024×768.

## Milestone 2 — VM + Plasma Demo (Week 2)

- Register VM core with ~20 ops; pre‑decoded instrs
- 8‑bit pal framebuffer + palette; LUT conversion to RGBA
- Simple assembler and bytecode loader
- Plasma/fire demo in bytecode at 60 FPS

Done when: demo runs in a VM window, hot‑reloads on file change.

## Milestone 3 — Editors (Week 3–4)

- ScriptBook: open/save, token coloring, run/stop cartridge
- PixelBench: sprite sheet + palette tools (brush, fill, select)
- ByteSound: tracker scaffold; mixer events; test pattern playback

Done when: edit sprites/palette and see live updates in VM; compile/run from ScriptBook.

## Milestone 4 — Pi Deploy & Tuning (Week 5)

- Raspberry Pi OS Lite service to auto‑start app
- KMSDRM config; audio via ALSA/miniaudio
- Performance tuning & input smoothing

Done when: 60 FPS on Pi 4/5; stable audio; robust input.

## Milestone 5 — Buildroot Image (Stretch)

- Buildroot defconfig; boots into app as init
- Minimal packages: SDL2 KMSDRM, ALSA, miniaudio (vendored)

Done when: SD card image boots straight into BlitForge OS.
