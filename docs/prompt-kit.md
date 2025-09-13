# Prompt Kit

Use this template when asking the assistant to implement features. It helps produce focused patches and tests.

## Template

- Goal: `<concise feature outcome>`
- Context: `<files, modules, constraints>`
- Acceptance Criteria:
  - `<bullet 1>`
  - `<bullet 2>`
- Scope:
  - In scope: `<list>`
  - Out of scope: `<list>`
- Interfaces:
  - Public API changes: `<functions/types>`
  - File formats: `<extensions/structures>`
- Testing:
  - How to run: `<commands>`
  - What to verify: `<expected behaviors>`
- Performance:
  - Targets: `<latency/throughput/frame time>`
- Risks:
  - `<foreseeable issues>`

## Example (VM Plasma)

- Goal: VM renders a 320×240 plasma at 60 FPS in a VM window.
- Context: `src/vm/`, `src/gfx/`, SDL2 backbuffer at 1280×720.
- Acceptance Criteria:
  - Bytecode file loads and executes
  - 60 FPS plasma on Windows at 1280×720
  - Palette cycling visible; no frame hitching
- Scope:
  - In: VM ops (add, mul, fsin16), palette LUT, hot reload
  - Out: language compiler, Pi deploy
- Interfaces:
  - Bytecode header `BFBC\0` + version
  - Syscalls: `time_ms`, `bind_window`
- Testing:
  - `zig build run` and observe FPS > 60 on Windows
- Performance:
  - Interpreter ≤ 8 ms/frame for inner loop
- Risks:
  - LUT precision for fsin16; conversion bandwidth at 1280×720
