# AGENTS.md

Instructions for coding agents working on TI-99/4A demo programs in this repository.

## Project overview

This repo holds small **TI-99/4A demos** written in **TMS9900 assembly**, built with **[xdt99](https://endlos99.github.io/xdt99/)** (`xas99` cross-assembler). Every demo is a **cartridge program** with a standard GPL menu header, exported as a **`.bin`** file for emulators and flash carts (Classic99, FinalGROM, FlashROM 99, MAME, etc.).

Scope for now:

- **Assembly only** (`xas99`) — not GPL (`xga99`), TI BASIC (`xbas99`), or Extended BASIC loaders unless explicitly requested.
- **Demo-sized programs** — clear, self-contained examples rather than large applications.
- **Cartridge binaries** — each demo includes a cartridge header and builds to `<demo>.bin`.
- **Direct VDP access** — talk to the VDP through `>8C00` / `>8C02`; do not use E/A utilities or xdt99 `lib/` helpers unless explicitly requested.

### Existing demos

| Demo | Description |
|------|-------------|
| `demos/gfx1/` | Graphics I mode; top 4 rows red, remainder blue |
| `demos/gfx2/` | Graphics I mode; 8×6 red tile block at a configurable position |

Use these as templates for new VDP/Graphics I work.

## Toolchain

| Tool | Purpose | Location on this machine |
|------|---------|--------------------------|
| `xas99.py` | TMS9900 cross-assembler | `/home/benh/Applications/xdt99-3.6.5/xas99.py` |
| `xda99.py` | Disassembler (debugging) | `/home/benh/Applications/xdt99-3.6.5/xda99.py` |
| Python 3.8+ | xdt99 runtime | `python3` (3.14.5 installed) |
| MAME | TI-99/4A emulator | `mame` (`ti99_4a` system) |

External reference examples:

- `/home/benh/Applications/xdt99-3.6.5/examples/ascart_hdr.asm` — cartridge header pattern
- `/home/benh/Applications/xdt99-3.6.5/lib/vwtr.asm` — VDP register write reference

**Docs:** [xdt99 homepage](https://endlos99.github.io/xdt99/) · [manual](https://github.com/endlos99/xdt99/blob/master/doc/MANUAL.md)

## Repository layout

```
demos/
  gfx1/
    gfx1.asm
    gfx1.bin
    Makefile
  gfx2/
    gfx2.asm
    gfx2.bin
    Makefile
lib/                  # optional shared macros/includes (repo-local)
```

Each demo is self-contained under `demos/<name>/` with its own `Makefile`. Shared assembly can go in repo `lib/` (not the xdt99 install `lib/`).

## Build commands

### Primary: assemble cartridge binary

```bash
cd demos/<name>
make
```

Equivalent:

```bash
xas99.py -R -b -L <name>.lst -o <name>.bin <name>.asm
```

- `-R` — register syntax (`R0`…`R15`); branch to labels with `BL @label`.
- `-b` — raw cartridge binary (deliverable).
- `-L` — listing file (always review for address and byte values).

The source **must** include an explicit cartridge header at `>6000`. Do not rely on xas99's auto-header (`-c`); that produces `.rpk` for MAME only.

### Quick MAME smoke test (optional)

```bash
xas99.py -R -c -n "TITLE" <name>.asm
mame ti99_4a -cart <name>.rpk
```

The deliverable remains `<name>.bin`. Treat `.lst` and `.rpk` as local artifacts (see `.gitignore`).

## Cartridge header (required)

Follow `ascart_hdr.asm` / `demos/gfx1/gfx1.asm`:

```asm
       idt 'GFX1'

       aorg >6000
       data >aa01
       data 0,0
       data menu
       data 0,0,0,0
menu   data 0
       data main
       byte 10
       text 'GRAPHICS 1'
       even

main   limi 0
       lwpi wrksp
       ; ...
       end  main
```

Rules:

- **`AORG >6000`** and **`DATA >AA01`** are required.
- **`BYTE` length** must match the menu `TEXT` exactly.
- **`END <entry>`** is required — the header is not executable code.
- **`IDT`** name ≤6 characters.

## Direct VDP access

Cartridge demos have no E/A cartridge loaded. Use inline routines, not `REF VSBW` / `BLWP`.

### Critical: `MOVB` uses the high byte

On the TMS9900, `MOVB` transfers the **most significant byte** of a register. This applies to **all** VDP writes.

| Intent | Wrong | Correct |
|--------|-------|---------|
| Write VDP data byte `>20` | `LI R1,>20` | `LI R1,>2000` |
| Write color `>66` | `LI R2,>66` | `LI R2,>6600` |
| Write pattern `>FF` | `LI R1,>FF` | `LI R1,>FF00` |
| Char code 0 | `LI R3,0` | `LI R3,0` (MSB is 0 — OK) |
| Char code 32 | `LI R3,32` | `LI R3,>2000` |

Getting this wrong silently writes `>00` and is the most common bug in this project.

### VDP ports

```asm
vdpwd  equ  >8c00          ; write data
vdpwa  equ  >8c02          ; address / register latch
wrksp  equ  >8300          ; workspace pointer
```

### Write VDP register (`vwtr`)

Pack register number and value as `>0RVV`, then follow xdt99 `lib/vwtr.asm`:

```asm
       li   r0,>01c0        ; R1 = C0
       bl   @vwtr

vwtr   ori  r0,>8000
       swpb r0
       movb r0,@vdpwa
       swpb r0
       movb r0,@vdpwa
       rt
```

### Set VDP write address (`vwa`)

```asm
       li   r0,name         ; 14-bit VDP address
       bl   @vwa
       movb r1,@vdpwd       ; consecutive writes auto-increment

vwa    swpb r0
       movb r0,@vdpwa       ; low address byte
       swpb r0
       ori  r0,>4000        ; set write-mode bits (14–15)
       movb r0,@vdpwa       ; high address byte
       rt
```

`vwa` **corrupts `R0`** (sets write-mode bits). Keep a clean copy in another register (e.g. `R7`) when advancing row addresses. Do not use `@R0LB` / workspace byte tricks after arithmetic on `R0` — use the `SWPB` form above.

## Graphics I mode

Demos so far use this VDP register set:

| Reg | Value | Effect |
|-----|-------|--------|
| R0 | `00` | |
| R1 | `C0` | 16K, display on |
| R2 | `05` | Name table base `>1400` |
| R3 | `80` | Color table base `>2000` |
| R4 | `01` | Pattern table base `>0800` |
| R5 | `20` | Sprite attribute base `>1000` |
| R6 | `00` | Sprite pattern base `>0000` |
| R7 | `01` | Backdrop color |

Table bases derive from register values:

- Name table: `R2 << 10`
- Color table: `R3 << 6`
- Pattern table: `R4 << 11`

### Color table indexing (important)

In Graphics I, color is **not** per screen row. Each color-table byte covers one group of **8 character codes**:

```
color_index = character_code / 8
```

To show different colors on screen, use **different character codes** and set the matching color-table entries:

- Char 0 (codes 0–7) → color table byte 0
- Char 32 (codes 32–39) → color table byte 4

See `demos/gfx1/gfx1.asm` for row bands and `demos/gfx2/gfx2.asm` for a positioned rectangle.

### Patterns and name table

- Define solid 8×8 tiles in the pattern table (`>FF00` bytes, 8 per character).
- Char 0 pattern at `PAT`; char 32 pattern at `PAT + >100`.
- Name table offset for tile `(x, y)`: `y * 32 + x`.
- Fill the name table with `>2000` (char 32) first, then stamp red regions with char 0.

### Positioned rectangles (`gfx2` pattern)

```asm
origx  equ  1
origy  equ  1
width  equ  8
height equ  6
rowoff equ  origy*32+origx   ; OK in EQU, used with AI

       li   r7,name
       ai   r7,rowoff        ; start address — do NOT use LI R7,NAME+ROWOFF
       li   r4,height
rowlp  mov  r7,r0
       bl   @vwa
       li   r6,width
       li   r3,0             ; char 0
colp   movb r3,@vdpwd
       dec  r6
       jne  colp
       ai   r7,32            ; next row (R7 is clean; R0 was corrupted by vwa)
       dec  r4
       jne  rowlp
```

### Assembly expression pitfall

`LI R7,NAME+ORIGY*32+ORIGX` can assemble to the **wrong address** (xas99 warns: "non-standard evaluation"). Use separate instructions:

```asm
       li   r7,name
       ai   r7,rowoff
```

Always verify name-table addresses in the `.lst` file.

## Assembly conventions

### Syntax

Prefer **xas99 modern syntax** for new code. Use **strict/classic** only when porting existing source. With `-R`:

- Registers: `R0`…`R15`
- Branches to subroutines: `BL @VWA` (not `BL VWA`)

### Naming

- Directory / `IDT`: short uppercase, ≤6 chars (`GFX1`, `GFX2`).
- Labels: uppercase in existing demos; stay consistent within a file.
- One demo per directory; source and binary share the name.

## Verification checklist

1. **Assemble cleanly** — `make` exits 0.
2. **Listing: header** — `>AA01` at `>6000`, correct menu entry address.
3. **Listing: VDP bytes** — data/color/pattern writes show intended high bytes (e.g. `>FF`, `>66`, `>20`), not `>00`.
4. **Listing: name table** — stamp addresses match `name + y*32 + x`.
5. **Binary exists** — `<name>.bin` is non-empty.
6. **Smoke-test** — MAME `.rpk` or target emulator; demo appears in menu and looks correct.

## Agent workflow tips

- **Start from `demos/gfx1/` or `demos/gfx2/`** for VDP/Graphics I demos, not `ashello.asm` (disk/E/A workflow).
- **Copy `Makefile`** from an existing demo and adjust the target name.
- **Keep demos small** — one clear visual idea per demo.
- **Minimize scope** — don't refactor unrelated demos.
- **Commit `.bin`** with source when delivering a demo.
- **Consult the manual** for `SAVE`, `XORG`, banking, F18A opcodes, and macros when needed.

## References

- TMS9900 / TI-99 architecture: [TI Tech Pages](https://www.unige.ch/medecine/nouspikel/ti99/ti99.htm)
- TMS9918A VDP: [Nouspikel VDP page](https://www.unige.ch/medecine/nouspikel/ti99/tms9918a.htm)
- xdt99 install: `/home/benh/Applications/xdt99-3.6.5/`
- In-repo templates: `demos/gfx1/gfx1.asm`, `demos/gfx2/gfx2.asm`