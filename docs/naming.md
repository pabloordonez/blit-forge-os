# Naming

## Project

- Name: BlitForge OS
- Taglines: Boot Into Creativity; Forge Pixels, Sound, and Play; Cold Boot to Cartridges

## Modules & Apps

- ForgeCore — runtime and VM
- Backplane — in‑app window manager/compositor
- ScriptBook — code editor
- PixelBench — sprite/palette editor
- SpriteForge — animator
- ByteSound — tracker and audio tools
- CartOgrapher — compiler (HL → bytecode)
- ForgeAsm — assembler (.bfasm → .bfbc)
- CartTool — cart pack/unpack

## CLI/Binaries

- `blitforge` — launch editor/OS
- `cartographer` — compile `.bf` → `.bfbc`
- `forgeasm` — assemble `.bfasm`
- `carttool` — pack/unpack `.bfcart`

## File Types

- High‑level source: `.bf`
- Assembly: `.bfasm`
- Bytecode: `.bfbc`
- Cartridge: `.bfcart`
- Sprites/tiles: `.bfspr`
- Music/patterns: `.bftune`
- Palette: `.bfpal`

## Code Identifiers

- Zig module prefix: `bf_` (e.g., `bf_vm.zig`, `bf_ui.zig`)
- Syscalls/opcodes: `BF_SYS_*`, `BF_OP_*`
