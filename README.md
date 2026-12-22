# ghostty-chrome-decay

> *Your terminal isn't broken. It's just remembering things it shouldn't.*

A small collection of GPU shaders and themes for [Ghostty](https://ghostty.org): VHS rot, signal loss, channel-split static, monochrome CRT phosphors (green, amber, paper-white), and a vibrant color CRT with procedural ambient ASCII art that preserves your session colors. Stack them or run them solo. The glitch layer never touches the row you're typing on.

```
┌──────────────────────────────────────────────────┐
│ ▓▒░ chrome flakes off the bones of the grid  ░▒▓ │
│ ▓▒░       and the buffer remembers           ░▒▓ │
└──────────────────────────────────────────────────┘
```

![Amber CRT + chrome-decay demo](https://media4.giphy.com/media/v1.Y2lkPTc5MGI3NjExdzhrbDA1M2s3cHdmaXZsdnlwYjh3d2IyejlpZnp5YWtob3o4ZnhibiZlcD12MV9pbnRlcm5hbF9naWZfYnlfaWQmY3Q9Zw/xCPiptQ2CPc8q5nDu2/giphy.gif)

---

## What's in the box

| File                              | What it is                                                                 |
|-----------------------------------|----------------------------------------------------------------------------|
| `shaders/chrome-decay.glsl`       | The headline glitch layer — VHS slip, RGB split, dropouts, block tear.     |
| `shaders/crt-phosphor.glsl`       | P1 green phosphor CRT. Scanlines, bloom, curvature, ghost trail, flicker.  |
| `shaders/crt-phosphor-amber.glsl` | Same CRT, retuned for amber phosphor (P3-style monitors).                  |
| `shaders/crt-phosphor-paper.glsl` | Same CRT, cold paper-white phosphor for the "office terminal" look.        |
| `shaders/crt-phosphor-paper-negative.glsl` | Inverted paper: bright ivory background, dark text, warm CRT effects. |
| `shaders/crt-chroma-ascii.glsl`   | Vibrant color CRT (aperture grille) with procedural ambient ASCII backdrop — preserves all session colors. |
| `themes/chroma-ascii`             | Companion Ghostty color palette tuned for `crt-chroma-ascii.glsl`.         |

All shaders share the same shape: `mainImage(out fragColor, in fragCoord)`, ShaderToy-style, sampling `iChannel0` (the terminal framebuffer).

---

## chrome-decay — the glitch layer

A fragment shader painting VHS-era decay on top of the terminal framebuffer:

- **Horizontal slip lines** — bands of the buffer tear sideways during bursts.
- **RGB channel split** — chroma divorces from luma on each glitch pulse.
- **Block displacement** — random rows get yanked, like a tracking head losing the signal.
- **Dropouts** — black scanline gaps, briefly, on bursts.
- **Scanline jitter** — the grid breathes.
- **Phosphor tint** — luminance-preserving, tunable to match whichever CRT base you stack underneath.
- **Cursor-row sanctuary** — the line you're typing on (plus a configurable band above/below) stays untouched. You see clean text where you're working; everything else rots.

It runs only during bursts, not every frame, so the idle terminal looks calm. When the burst fires, the world flickers for ~150ms.

## crt-phosphor — the base CRT

Three variants, same shape, retuned palette per phosphor:

- **`crt-phosphor.glsl`** — P1 green, the classic Apple / VT100 / oscilloscope look.
- **`crt-phosphor-amber.glsl`** — P3-style amber, lower eye strain, '80s mainframe vibes.
- **`crt-phosphor-paper.glsl`** — cold blue-white, late-CRT "paper-white" monitors.
- **`crt-phosphor-paper-negative.glsl`** — inverted paper: warm ivory background, dark text. Like reading a printed page through a CRT lens.

Each one adds: barrel curvature, scanlines, bloom/glow, phosphor persistence (ghost trail), flicker, vignette, chromatic noise. All knobs live in a `TUNING` block at the top of the file.

## crt-chroma-ascii — vibrant color CRT + ambient ASCII

Unlike the monochrome `crt-phosphor*` shaders, **`crt-chroma-ascii.glsl`** preserves 100% of your terminal's ANSI and true-color session palette while amplifying it through a color CRT lens:

- **Full-color phosphor glow & persistence** — red, green, cyan, amber, and violet text each bloom and trail in their own hue rather than washing into monochrome.
- **Perceptual vibrancy** — gently enriches muted session colors without clipping highlights or tinting neutrals.
- **Aperture grille triad** — subtle Trinitron-style RGB subpixel stripes balanced so white stays white.
- **Procedural watercolor wash backdrop** — ported from `sondalab-ui`'s procedural watercolor engine (`bloom`, `canopy`, `tide`, `mist`): domain-warped wet-on-wet pigment pools, hollowing centers, intermittent capillary drying tide-lines, and subtle cold-press paper grain. Uses `sondalab-ui`'s `mineral` triad (`WASH_PALETTE = 3`, with `solaris`, `botanical`, and monochrome `silver-mist` built in), rotating smoothly across compositions and masked out around text and UI panels.
- **Companion palette (`themes/chroma-ascii`)** — an optional deep-obsidian Ghostty palette with luminous P22-inspired colors, or run the shader on top of your existing Ghostty theme.

---

## Quickstart

### 1. Get Ghostty

Ghostty is a fast, GPU-accelerated terminal emulator by Mitchell Hashimoto. Grab it:

- Official site: <https://ghostty.org>
- Downloads: <https://ghostty.org/download>
- Source: <https://github.com/ghostty-org/ghostty>

macOS users can also `brew install --cask ghostty`.

You need Ghostty **1.0 or newer** for the `custom-shader` config key.

### 2. Drop the shaders in

Clone this repo somewhere stable:

```sh
git clone https://github.com/marcellobarile/ghostty-chrome-decay.git ~/src/ghostty-chrome-decay
```

Or copy the shaders (and optional theme) into your Ghostty config dir:

```sh
mkdir -p ~/.config/ghostty/shaders ~/.config/ghostty/themes
cp shaders/*.glsl ~/.config/ghostty/shaders/
cp themes/* ~/.config/ghostty/themes/
```

### 3. Wire it into Ghostty

Edit `~/.config/ghostty/config`. For a ready-made starting point, copy [`config.example`](config.example) — it wires the auto-theme symlink plus the glitch layer with the power-saving settings (`custom-shader-animation = false`, one pass per effect). Or pick one of the recipes below.

All recipes show `custom-shader-animation = true` (Ghostty's default — fully animated, continuous redraws). For a battery-friendly setup that renders only when the terminal changes, see [Power & GPU](#power--gpu).

**Just the glitch, no CRT base:**

```
custom-shader = shaders/chrome-decay.glsl
custom-shader-animation = true
```

**Green CRT only (no glitch):**

```
custom-shader = shaders/crt-phosphor.glsl
custom-shader-animation = true
```

**Amber CRT + glitch (the headline combo):**

```
custom-shader = shaders/crt-phosphor-amber.glsl
custom-shader = shaders/chrome-decay.glsl
custom-shader-animation = true
```

**Paper-white CRT + glitch:**

```
custom-shader = shaders/crt-phosphor-paper.glsl
custom-shader = shaders/chrome-decay.glsl
custom-shader-animation = true
```

**Paper-negative CRT + glitch (bright background, dark text):**

```
custom-shader = shaders/crt-phosphor-paper-negative.glsl
custom-shader = shaders/chrome-decay.glsl
custom-shader-animation = true
```

**Chroma-ASCII (vibrant color CRT + ambient ASCII, preserves session colors):**

```
# Optional: use the companion palette (or keep your own theme)
theme = chroma-ascii
custom-shader = shaders/crt-chroma-ascii.glsl
custom-shader-animation = true
```

**Chroma-ASCII + glitch:**

```
theme = chroma-ascii
custom-shader = shaders/crt-chroma-ascii.glsl
custom-shader = shaders/chrome-decay.glsl
custom-shader-animation = true
```

Ghostty supports stacking — each `custom-shader` line is another pass, applied in order. Glitch goes **after** the CRT base so the tearing paints on top of the curvature and bloom.

Paths are relative to the Ghostty config directory (`~/.config/ghostty/`). Use an absolute path if you prefer keeping the shaders inside the cloned repo:

```
custom-shader = /Users/marcellobarile/src/ghostty-chrome-decay/shaders/chrome-decay.glsl
```

### 4. Reload

`Cmd+Shift+,` or `ctrl+shift+,`  reloads the config. If nothing changes, fully quit Ghostty (`Cmd+Q`) and reopen — shader caches can be sticky.

---

## Tuning

### chrome-decay.glsl

Open it and scroll to the `TUNING` block. Every dial is a `#define`:

| Constant            | What it controls                                         |
|---------------------|----------------------------------------------------------|
| `GLITCH_STRENGTH`   | Master multiplier. `0.0` = off, `1.0` = stock, `2.0` = unhinged. |
| `BURST_FREQ`        | Bursts per second (average). Lower = rarer.              |
| `BURST_DURATION`    | How long a burst decays, in seconds.                     |
| `SLIP_AMOUNT`       | Max horizontal slip in UV space.                         |
| `RGB_SPLIT_AMOUNT`  | Chroma divorce distance during bursts.                   |
| `BLOCK_CHANCE`      | Probability a band gets yanked during a burst.           |
| `DROPOUT_CHANCE`    | Probability of a black-line dropout.                     |
| `SCANLINE_STRENGTH` | Depth of the scanline dark stripes.                      |
| `NOISE_STRENGTH`    | Burst grain.                                             |
| `TINT`              | Phosphor color. `(1.0, 0.69, 0.0)` is amber. Try `(0.0, 1.0, 0.4)` for green, `(0.9, 0.95, 1.0)` for cold paper-white. **Match your CRT base.** |
| `TINT_MIX`          | `0.0` = no tint, `1.0` = full phosphor wash.             |
| `PROTECT_ROWS_ABOVE` / `PROTECT_ROWS_BELOW` | Rows around the cursor kept clean.       |
| `ROW_HEIGHT_PX`     | Approx pixel height of a terminal row. Match your font size. |

**Subtle:**

```glsl
#define GLITCH_STRENGTH   0.4
#define BURST_FREQ        0.1
#define RGB_SPLIT_AMOUNT  0.002
```

**Deranged:**

```glsl
#define GLITCH_STRENGTH   1.6
#define BURST_FREQ        0.8
#define BLOCK_CHANCE      0.15
#define DROPOUT_CHANCE    0.04
```

### crt-phosphor*.glsl

Same idea — `TUNING` block at the top:

| Constant            | What it controls                                                |
|---------------------|-----------------------------------------------------------------|
| `CURVATURE`         | Barrel distortion. `0.0` = flat panel, `0.02` = vintage CRT.    |
| `SCANLINE_STRENGTH` | Depth of horizontal scanlines.                                  |
| `SCANLINE_COUNT`    | Scanline density (multiplier on vertical resolution).           |
| `BLOOM_STRENGTH`    | Glow intensity around bright pixels.                            |
| `BLOOM_RADIUS`      | Glow spread in pixels.                                          |
| `GHOST_STRENGTH`    | Phosphor persistence (trailing ghost amount).                   |
| `GHOST_OFFSET`      | Horizontal direction of the trail.                              |
| `FLICKER_STRENGTH`  | AC-line flicker amount.                                         |
| `NOISE_STRENGTH`    | Chromatic noise grain.                                          |
| `VIGNETTE_STRENGTH` | Edge darkening.                                                 |
| `PHOSPHOR_TINT`     | The phosphor color itself. Each variant ships a sane default.   |
| `BRIGHTNESS`        | Output gain.                                                    |

To make your own custom phosphor color: duplicate `crt-phosphor.glsl`, change `PHOSPHOR_TINT`, and stack it like the others.

### crt-chroma-ascii.glsl

Shares the CRT knobs above, plus vibrancy and ambient ASCII controls in its `TUNING` block:

| Constant               | What it controls                                                    |
|------------------------|---------------------------------------------------------------------|
| `VIBRANCY`             | Perceptual saturation boost (`0.0` = untouched session colors).     |
| `TEXT_BRIGHTNESS`      | Extra brightness lift applied to bright text glyphs only.           |
| `RULE_BOOST`           | Solidifies dim 1px UI dividers and box-drawing borders.             |
| `APERTURE_STRENGTH`    | Balanced RGB aperture-grille triad intensity (`0.0` = off).         |
| `BLOOM_THRESHOLD`      | Luminance floor before per-color phosphor bloom engages.            |
| `BLOOM_SATURATION`     | Extra chroma saturation inside bloom halos.                         |
| `WASH_SCENE`           | `-1` rotates randomly through `0` bloom, `1` canopy, `2` tide, `3` mist; or pin one. |
| `WASH_PALETTE`         | `0` silver-mist (subtle white-ish), `1` solaris, `2` botanical, `3` mineral. |
| `WASH_STRENGTH`        | Visibility of the watercolor wash over the dark canvas (`0.0` = off). |
| `WASH_HOLD_SEC`        | Seconds each composition stays before smoothly crossfading.         |
| `WASH_FADE_SEC`        | Duration of the crossfade between watercolor compositions.          |
| `WASH_SPEED`           | Slow wet-flow drift speed (`0.0` = still watercolor print).         |
| `WASH_GRAIN`           | Whisper-subtle monochrome cold-press paper-tooth grain over washes. |
| `WASH_BG_THRESHOLD`    | Max RGB channel treated as empty background (keeps text protected). |

---

## How the cursor sanctuary works

`chrome-decay` scans the framebuffer vertically across three columns (left / middle / right) and finds the lowest row that contains text-colored pixels — the heuristic for the active line. A band of `PROTECT_ROWS_ABOVE + PROTECT_ROWS_BELOW` rows around it is fed through untouched, with a soft `PROTECT_RAMP_ROWS` fade at the edges so the transition doesn't look like a hard mask.

If the terminal is empty (cleared screen), it falls back to `FALLBACK_ACTIVE_Y` — the top of the screen — so an idle prompt stays clean too.

This is a heuristic, not magic. If you're running something that paints text on every row (e.g. `top`, `htop`), the sanctuary defaults to the topmost row. Tune `SCAN_LUM_THRESHOLD` if your theme has unusual contrast.

---

## Power & GPU

Custom shaders are full-screen passes: every `custom-shader` line runs over every pixel of the window, on every frame the renderer draws. Cost scales with window pixels × passes × frame rate, and two knobs decide what you pay:

**1. One pass per effect.** Stacking is additive — a 4K window redrawn 60 times a second through three passes is on the order of a gigapixel of shader work per second, even when the terminal is idle. Watch for silent double-loads: the auto-theme symlink (`crt-phosphor-active.glsl`) already *is* a CRT shader, so wiring it **and** keeping a static CRT line that points at the same file runs the heaviest pass twice per frame. If your terminal feels power-hungry, count your `custom-shader` lines before blaming any individual shader.

**2. `custom-shader-animation`.** With `true`, the focused window redraws on every vsync — roughly 60–120 draws per second — even when nothing is happening, because flicker, grain, backdrop drift, and glitch bursts are time-based. With `false`, Ghostty renders only when terminal content changes: idle GPU drops to ~nothing, and the static look (scanlines, bloom, vignette, tint, backdrop) is fully preserved on every redraw. The trade-off is ambient motion — flicker, grain, watercolor drift, and glitch bursts freeze while idle and resume on the next keystroke or output. One rare side effect: if a glitch burst fires on the last frame before a long idle stretch, that frame can sit frozen mid-burst until you type again.

For a terminal that spends most of its life idle, `false` is the right default. Flip it back to `true` when you want the screen to breathe and can pay for it in battery.

---

## Troubleshooting

**Nothing happens after reload.**
Path likely unresolved. Switch to an absolute path. `~` is not always expanded inside Ghostty's config parser.

**Screen is normal but I expect chaos.**
Drop in a smoke-test shader to confirm the slot is live:

```glsl
void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    fragColor = vec4(sin(iTime)*0.5+0.5, 0.0, 0.0, 1.0);
}
```

Screen pulses red? Shader pipeline works — your tuning is just under the perception threshold. Screen is unchanged? Path or config key is wrong.

**Compile errors are silent.**
On macOS, tail the system log while reloading:

```sh
log stream --predicate 'process == "ghostty"' --level debug
```

Look for shader compile diagnostics.

**Multiple `custom-shader` lines.**
Ghostty supports stacking shaders — each line adds another pass. Glitch belongs **after** the CRT base. Order matters.

---

## Auto-theme: day/night phosphor switching

`scripts/auto-theme.sh` reads the current hour and points a symlink (`shaders/crt-phosphor-active.glsl`) at either the light or dark phosphor shader. Wire your Ghostty config to that symlink once — the script swaps what it points to.

### Default mapping

| Time window | Shader | Look |
|-------------|--------|------|
| 07:00 – 18:59 | `crt-phosphor-paper.glsl` | Cold paper-white (light) |
| 19:00 – 06:59 | `crt-phosphor-amber.glsl` | Amber phosphor (dark) |

### Customize

Don't edit `auto-theme.sh` directly. Instead, create `scripts/auto-theme.conf.local` (gitignored — your personal overrides):

```sh
# scripts/auto-theme.conf.local
LIGHT_SHADER="crt-phosphor-paper-negative.glsl"  # any shader in shaders/
DARK_SHADER="crt-phosphor-amber.glsl"
LIGHT_THEME="phosphor-paper"
DARK_THEME="phosphor-amber"
LIGHT_START=7
DARK_START=19
```

The script loads `auto-theme.conf` (committed defaults) first, then `auto-theme.conf.local` on top — the local file wins. If you want to change the defaults for everyone using this repo, edit `scripts/auto-theme.conf` instead.

You can point `LIGHT_SHADER` or `DARK_SHADER` at any shader in the `shaders/` directory.

### Wire Ghostty to the symlink

Add this to `~/.config/ghostty/config` instead of a static shader path:

```
custom-shader = /path/to/ghostty-chrome-decay/shaders/crt-phosphor-active.glsl
custom-shader = /path/to/ghostty-chrome-decay/shaders/chrome-decay.glsl
# false = render only on terminal updates (idle GPU stays idle); true = animate continuously
custom-shader-animation = false
```

The symlink **replaces** a static CRT shader line — don't also keep a `custom-shader = shaders/<something>.glsl` line pointing at the same file. Ghostty stacks every `custom-shader` line, so wiring both double-loads the same pass and doubles its GPU cost (see [Power & GPU](#power--gpu)).

[`config.example`](config.example) at the repo root ships this wiring already done, with the power-saving defaults.

Run the script once to create the symlink before launching Ghostty:

```sh
./scripts/auto-theme.sh
```

### Schedule with cron

```sh
# Install: runs auto-theme.sh at the top of every hour
./scripts/cron-setup.sh install

# Remove
./scripts/cron-setup.sh uninstall
```

The cron job fires hourly (`0 * * * *`). After it swaps the symlink, reload Ghostty with `Cmd+Shift+,` (or quit and reopen) to pick up the new shader. If you want the switch to be seamless and immediate, set up a login item or `launchd` agent calling `auto-theme.sh` on each login/wake instead.

---

## License

MIT. Fork it, mutate it, tune it past sanity, ship it under another alias. The chrome decays either way.

---

*"The grid isn't a window. It's a wound that won't close."*
