# AGENTS.md

Instructions for coding agents working on TI-99/4A demo programs in this repository.

## Project overview

This repo holds small **TI-99/4A demos** written in **TMS9900 assembly**, built with **[xdt99](https://endlos99.github.io/xdt99/)** (`xas99` cross-assembler). Every demo is a **cartridge program** with a standard GPL menu header, exported as a **`.bin`** file for emulators and flash carts (Classic99, FinalGROM, FlashROM 99, MAME, etc.).

Scope for now:

- **Assembly only** (`xas99`) — not GPL (`xga99`), TI BASIC (`xbas99`), or Extended BASIC loaders unless explicitly requested.
- **Demo-sized programs** — clear, self-contained examples rather than large applications.
- **Cartridge binaries** — each demo includes a cartridge header and builds to `<demo>.bin`.

## Toolchain

| Tool | Purpose | Location on this machine |
|------|---------|--------------------------|
| `xas99.py` | TMS9900 cross-assembler | `/home/benh/Applications/xdt99-3.6.5/xas99.py` |
| `xdm99.py` | Disk image / TI file manager | `/home/benh/Applications/xdt99-3.6.5/xdm99.py` |
| `xda99.py` | Disassembler (debugging) | `/home/benh/Applications/xdt99-3.6.5/xda99.py` |
| Python 3.8+ | xdt99 runtime | `python3` (3.14.5 installed) |
| MAME | TI-99/4A emulator | `mame` (`ti99_4a` system) |

xdt99 utility routines live in `/home/benh/Applications/xdt99-3.6.5/lib/` (VDP helpers, memory copy, etc.). Cartridge reference examples:

- `/home/benh/Applications/xdt99-3.6.5/examples/ascart_hdr.asm` — **cartridge with explicit header** (use this pattern)
- `/home/benh/Applications/xdt99-3.6.5/examples/ascart.asm` — cartridge without header (xas99 adds one for `-c` only; do not use for our `.bin` workflow)

**Docs:** [xdt99 homepage](https://endlos99.github.io/xdt99/) · [manual](https://github.com/endlos99/xdt99/blob/master/doc/MANUAL.md)

## Repository layout

Organize demos under `demos/<name>/`:

```
demos/
  hello/
    hello.asm       # source (header + program)
    hello.bin       # build output (cartridge binary)
    Makefile        # optional; per-demo build recipe
    README.md       # what it does, how to run (human-facing)
lib/
  cart_header.mac   # optional shared header macro (repo-local)
```

Each demo should be buildable from its own directory. Shared assembly macros or includes go in `lib/` at the repo root (distinct from the xdt99 install `lib/`).

## Build commands

### Primary: assemble cartridge binary

Every demo builds to a `.bin` with `-b`:

```bash
xas99.py -R -b -L hello.lst -o hello.bin hello.asm
```

- `-R` — register syntax (`R0`…`R15`).
- `-b` — raw cartridge binary (no E/A loader metadata).
- `-L` — listing file (verify header layout and addresses).
- `-o` — output filename; default is `<source>.bin`.

The source **must** include an explicit cartridge header at `>6000` (see below). Do not rely on xas99's auto-header (`-c`); that path produces `.rpk` for MAME, not our `.bin` deliverable.

### Optional flags

```bash
xas99.py -R -b -M -L hello.lst -o hello.bin hello.asm   # minimize output size
xas99.py -R -b -B -L hello.lst -o hello.bin hello.asm   # joined binary, >2000 aligned
```

Use a `SAVE` directive when the program has non-contiguous `AORG` segments and you want to control the output range:

```asm
       save >6000,>7000
       aorg >6000
       ; header and code ...
```

### Quick MAME smoke test (optional)

To test in MAME without a `.bin` loader, xas99 can wrap the same source in an `.rpk`:

```bash
xas99.py -R -c -n "HELLO" hello.asm
mame ti99_4a -cart hello.rpk
```

This is for development only. The **deliverable** remains `hello.bin`.

## Cartridge header (required)

Every demo source file must begin with a GPL-style menu header at address `>6000`, following the `ascart_hdr.asm` pattern:

```asm
       idt 'HELLO'

       aorg >6000

       data >aa01          ; cartridge identifier
       data 0,0
       data menu
       data 0,0,0,0
menu   data 0              ; 0 = no further menu entries
       data main           ; entry point label
       byte 11             ; title length (must match text below)
       text 'HELLO WORLD'  ; title shown on the TI menu screen

       ; --- program code below ---
vdpwd  equ  >8c00
vdpwa  equ  >8c02
wrksp  equ  >8300
       ; ...

main   limi 0
       lwpi wrksp
       ; ...
       end  main           ; required: first word at entry may not be executable
```

Header rules:

- **`AORG >6000`** — header always starts at `>6000`.
- **`DATA >AA01`** — standard executable-cartridge marker.
- **Menu title** — `BYTE` length must match the `TEXT` string exactly. Keep titles short; they appear on the TI title screen.
- **`END <entry>`** — required when the first word at the entry address is not an executable instruction (always true with this header layout). Use the label passed in the menu `DATA` (e.g. `main`).
- **Program name** — `IDT` name ≤6 characters; menu `TEXT` can be longer (up to the byte count you declare).

After the header, place code and data contiguously unless using `SAVE` to control output.

## Running demos

### MAME (via `.rpk` dev build)

```bash
xas99.py -R -c -n "HELLO" hello.asm
mame ti99_4a -cart hello.rpk
```

Select the program number shown on the TI menu screen.

### Classic99 / FinalGROM / flash carts

Copy `hello.bin` to the emulator or device per its documentation. Cartridge binaries with a proper `>6000` header appear in the TI menu like commercial carts.

## Assembly conventions

### Syntax

Prefer **xas99 modern syntax** (lowercase labels, relaxed whitespace, local labels, macros, `.ifdef`). Use **strict/classic syntax** only when porting existing source verbatim.

Study `ascart_hdr.asm` for the canonical cartridge demo pattern.

### Self-contained cartridge code

Cartridge demos **do not** use Editor/Assembler cartridge utilities (`REF VSBW`, `BLWP @VMBW`, etc.) — there is no E/A cart loaded. Instead:

- Access VDP directly via `>8C00` (VDPWD) and `>8C02` (VDPWA), as in `ascart_hdr.asm`, or
- `COPY` the `BL`-callable helpers from xdt99 `lib/` (`vsbw.asm`, `vmbw.asm`, `memcpy.asm`, …) and call them with `BL`.

Do not mix `BLWP @VSBW` with `BL @vsbw` calling conventions in the same program.

### Addresses and expressions

- Hex addresses use `>` prefix: `equ >8300`, `li r0,>ff00`.
- In shell commands, quote `>`-prefixed values: `-a ">6000"`.
- Standard workspace equates: `>8300` (WS), `>8374` (KMODE), `>8375` (KCODE), `>837C` (GPLST).
- Cartridge ROM space: header at `>6000`; code follows immediately after the header.

### Naming

- `IDT` / directory name: short uppercase, ≤6 characters (`HELLO`, `DEMO1`).
- Labels: lowercase in new code.
- One demo per directory; assembly source and output share the demo name (`hello.asm` → `hello.bin`).

## Verification checklist

Before finishing a demo, agents should:

1. **Assemble cleanly** — `xas99.py -R -b` exits 0 with no errors.
2. **Header present** — listing shows `>AA01` at `>6000`, menu pointer, and entry address.
3. **Binary produced** — `hello.bin` exists and is non-empty.
4. **Inspect the listing** — entry point, equates, and VDP access look correct.
5. **Smoke-test** — run via `xas99.py -c` + MAME, or the target emulator, and confirm the demo appears in the menu and runs.

There is no automated test suite yet; assembly + listing review is the primary quality gate.

## Agent workflow tips

- **Read before writing** — start from `ascart_hdr.asm`, not `ashello.asm` (disk/E/A workflow).
- **Keep demos small** — prefer one clear effect (text, color, sound, sprite) per demo.
- **Minimize scope** — only add files the demo needs; don't refactor unrelated demos.
- **`.bin` is the deliverable** — every demo must build to `<name>.bin`. Treat `.lst` and `.rpk` as local build artifacts.
- **Always include the cartridge header** — never submit bare program code without the `>6000` header block.
- **Consult the manual** for `SAVE`, `XORG`, banking, F18A opcodes, and macros when demos grow beyond hello-world size.

## References

- TMS9900 / TI-99 architecture: [TI Tech Pages](https://www.unige.ch/medecine/nouspikel/ti99/ti99.htm)
- xdt99 install: `/home/benh/Applications/xdt99-3.6.5/`
- Cartridge hello example: `/home/benh/Applications/xdt99-3.6.5/examples/ascart_hdr.asm`