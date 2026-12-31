---
name: motionblood-video
description: >-
  Create, edit, validate, debug and render videos with MotionBlood, the
  Blood-language declarative MotionScript renderer (binary `motionblood`).
  Reads MotionScript YAML (schema motionblood/v1, latest v1 only) and renders
  deterministic frames, MP4 and a native 3D pass with no GPU/browser. Use for
  motionblood tasks: check/info/assets/frame/render/snapshot/lint/doctor/docs,
  `video.yaml` projects, compositions, timelines, components, variables,
  expressions, effects, 2D camera, native 3D mesh/light scenes, native
  TrueType typography (embedded MIT Hack default + user .ttf fonts), native
  WAV audio muxing into MP4, and diagnostic codes E001/E002/E030/E032/E090/
  E110/E111/MB114/MB201/MB301. Covers MotionBlood limits (no preview/catalog/
  add/batch, characters/rigs, physics, video clips, audio_react, SSAA,
  compressed audio codecs).
---

# MotionBlood video creation (MotionScript renderer in Blood)

MotionBlood is a **declarative MotionScript renderer written entirely in
[Blood](https://github.com/anomalyco/blood)**. One YAML file (`video.yaml`,
`schema: motionblood/v1` only) compiles to typed IR, is evaluated per frame and
rasterized by a deterministic CPU renderer — no GPU, no browser, no Node. A
single binary `motionblood` handles 2D graphics, effects, timelines and a
native z-buffered 3D pass (`projection: perspective` + `mesh`/`light`).

```
video.yaml → variables ${name} → includes merge → validate motionblood/v1
           → typed IR (strict/permissive) → evaluate(t) → 2D raster
           → optional native 3D pass behind 2D → camera → effects
           → PNG/JPG/PPM frames | native H.264 + PCM audio MP4
```

Everything is deterministic: identical input → identical frames. Rendering
uses a native TrueType glyph rasterizer (embedded MIT Hack default or user
`.ttf` fonts), nearest-neighbour image sampling and box-blur approximations.

**You almost never need the Blood source.** This skill plus its references
contain the whole supported language. Study the syntax **once, narrowly**:

1. this file (workflow + rules that prevent wasted renders)
2. `references/cheatsheet.md` — grammar, every supported field, defaults, keys
3. `references/cookbook.md` — copy-paste recipes rendered with MotionBlood
4. `references/troubleshooting.md` — diagnostics, blank frames, gotchas
5. `references/3d.md` — native 3D camera, mesh primitives, materials, lights
6. `references/full-schema-example.yaml` — self-contained strict-valid sample

Also available from the engine itself: `motionblood docs <topic>` for
`schema|objects|effects|expressions|variables|camera|3d|lint|cli`.

---

## 1. Locate the engine (build only if missing)

The binary is `motionblood` (project repo usually `~/personal/MotionBlood`).

```bash
cd ~/personal/MotionBlood
export PATH="$HOME/.local/bin:$PATH"       # Blood toolchain
ls -l motionblood                          # if present, use it directly
blood pkg fetch && blood test && blood build -o motionblood
./motionblood doctor                        # version, native MP4 encoder, project check
```

`--mp4` uses the built-in H.264/MP4 encoder (`mp4.blood`, Constrained
Baseline, `yuv420p`, all-IDR) and native audio muxer (`audio.blood`, WAV PCM
→ MP4 `sowt` track mixed from timeline audio clips / project `audio` asset /
`--audio FILE`): **no ffmpeg or other runtime dependency**. Blood 0.0.25+ is
required to build.

Bundled runnable examples in the repo (all pass `check` and `lint`):

| example | shows |
| --- | --- |
| `examples/demo/video.yaml` | camera zoom, gradients, star, expression orbit, text reveal, vignette+grain |
| `examples/timeline/video.yaml` | two compositions on a timeline (`work_area`) |
| `examples/full-schema/video.yaml` | broad 2D schema + components + variables + timeline + 3D composition + assets |
| `examples/showcase/{lumen,orbital,afterglow,wander}/video.yaml` | four 8s design films (gradients, space flyby, synthwave grid, paper-cut parallax) |
| `examples/3d-solar-system/video.yaml` | native 3D solar system with four compositions |
| `examples/graphics-typography/video.yaml` | shapes, gradients, patterns, SVG, paths, rich typography |
| `examples/intro/video.yaml` | 30s red launch film: 5 scenes on a timeline, 3D, VFX, voice/SFX pipeline |

All bundled examples (including showcase films) and
`references/full-schema-example.yaml` pass `check` and `lint --strict`;
unsupported characters/physics/`audio_react` (and unknown mesh primitives)
emit warnings and are skipped while supported 2D/3D content still renders.

The skill is also published as an installable skill repo:
`npx skills add sabine33/motionblood-video`
(https://github.com/sabine33/motionblood-video).

---

## 2. The CLI contract

```
motionblood check    PROJECT [--var k=v ...] [--strict|--permissive]
motionblood info     PROJECT [--var k=v ...]
motionblood assets   PROJECT [--var k=v ...]
motionblood frame    PROJECT [--time 1.5s] [--composition ID|--timeline ID]
                     [--format png|jpg|ppm] [--output out.png] [--var k=v ...]
motionblood render   PROJECT [--output DIR] [--mp4] [--format png|ppm|jpg]
                     [--composition ID|--timeline ID] [--var k=v ...]
motionblood snapshot PROJECT [--composition ID|--timeline ID]
                     [--at "0,1.5s,3s" | --range 0s,4s --samples N]
                     [--output DIR] [--format png|jpg|ppm] [--var k=v ...]
motionblood lint     PROJECT [--strict] [--json] [--var k=v ...]
motionblood doctor   [PROJECT]
motionblood docs     [schema|objects|effects|expressions|variables|camera|3d|lint|cli]
```

Verified behaviour:

* `check` prints `OK: <name> (<n> compositions, <m> timelines, <k> assets)` and
  exits non-zero on errors. Warnings alone still print `OK`; they are printed
  after the OK line. `--strict` / `--permissive` override the project's
  `validation:` field (strict unknown keys → `E001`; permissive → `W001`).
  Passing both is an error.
* `info` prints canvas, fps, duration, background, per-composition summary
  (canvas, fps, duration, layers, objects, `, camera`) and timelines +
  declared variables.
* `assets` tabulates id, type, preload and src; missing files marked
  `(MISSING)`.
* `frame --output` is a **file** (default `frame.<ext>`); `render --output` is
  a **directory** (default `<project dir>/output`), writing
  `frame_000000.<ext>` … and with `--mp4` also `final.mp4`.
* `render --mp4` encodes exactly the current frame count natively (every frame
  is an IDR), so stale higher-index frames from an earlier longer render are
  ignored. Odd width/height round up to even (`4:2:0` needs even dimensions;
  even sizes are still recommended). Output is video-only H.264:
  Constrained Baseline, `yuv420p`, CAVLC, BT.601 limited range; default
  quality ≈ QP 26 (~1 MB for the 120-frame 640×360 demo, ~34 dB PSNR), encode
  adds ~20 ms/frame at 640×360.
* `--format`: `frame`/`render`/`snapshot` accept `png`, `jpg`/`jpeg`, `ppm`
  (`render` with PPM is the fast path for `--mp4`). An unsupported format is
  an error. `frame` default extension follows `--format`.
* `--composition` and `--timeline` are mutually exclusive; an unknown id is
  an error. Without either, uses `default_timeline` if declared, else
  `default_composition`, else the first composition.
* Timelines: `render --timeline` renders only `work_area` frames; time `t` is
  absolute timeline time. Nested timeline clips and `+ layer:` filters work.
* `snapshot` writes review frames (default 5 times: 0, 25%, 50%, 75%, last
  frame) to `--output` (default `<project>/.motionblood/snapshots`) named
  `snapshot_<label>_<idx>_t<secs>.<ext>`; `--at` is comma-separated times;
  `--range START,END --samples N` samples evenly.
* `lint` audits the compiled project (see §13); exit non-zero on errors,
  and with `--strict` on warnings too. `--json` prints an array of
  `{severity, code, message}`.
* `--var name=value` (repeatable) overrides top-level `variables:` defaults.
* Time values: bare number = seconds, `1.5s`, `500ms`, `1.5m`, `90f`/`90frames`.
* Not implemented in v1 → `error MB301`: `preview`, `catalog`, `add`,
  `keyframes`, and `render --batch` (the flag is rejected, never ignored).
  Unknown options and `--strict`+`--permissive` together are errors.
* `--quality` / `--speed` are accepted for command-line compatibility and
  ignored (the native encoder uses fixed H.264 settings: Constrained
  Baseline, `yuv420p`, QP 26).
* `docs` prints built-in help; `doctor [PROJECT]` checks version, reports the
  native MP4 encoder and optionally compiles the project.

---

## 3. Plan first, write once, verify once (token-lean workflow)

**Default flow — do not skip planning, do not loop on renders:**

```
clarify missing essentials (format!) → study syntax once → research if needed
  → write a compact detailed scene plan → write the complete file in ONE pass
  → check + lint → fix all reported errors in ONE pass
  → snapshot at 2–3 times ONCE → targeted fix only if visibly broken
  → render --mp4 ONCE → verify output
```

### 3.1 Ask before guessing

If the user did not specify the video format, **ask once** before planning:
horizontal 16:9, vertical 9:16, or square 1:1; also group any other missing
essential (duration, tone/style, brand colours, narration/music, output path)
in that single question round. Default resolutions: horizontal `1920×1080`,
vertical `1080×1920`, square `1080×1080` (prefer even sizes). If the user gave
the format or said "use your judgement", proceed without asking.

### 3.2 Study syntax once

Read only what the task needs: this file, the relevant sections of
`references/cheatsheet.md`, one matching recipe from `cookbook.md`, and
`troubleshooting.md` only when a diagnostic fires. Use `grep` on headings or
`motionblood docs <topic>` instead of reading whole reference files. Do not
read Blood source "just in case".

### 3.3 Research when it improves the video

Use web search (a few targeted queries) for current/factual material: news,
statistics, product/API facts, dates, quotes, people/company info, or visual
references. Verify claims; never invent numbers or citations; borrow
structure, not copyrighted text or assets. Skip for purely creative briefs.

### 3.4 Write a compact plan first

Cover: deliverable path, aspect/resolution, fps, duration, background,
audio/narration need (native WAV PCM audio muxing into MP4 is supported via
timeline audio clips / project audio asset / `--audio FILE`; compressed codecs
must be converted to WAV first); scene/timeline table
(composition id, start, duration, purpose, exact on-screen copy, layout
positions/sizes, safe margins); palette + typography (hex colours, font sizes,
font choice — embedded Hack or a user `.ttf`); motion per element (`from`/`to`/keyframes with
exact `start`, `duration`, `easing`); camera/effects; every asset path verified
to exist. Sanity-check against the language rules: every effect parameter
present, valid easing names, required fields, durations fit, timeline clips
cover runtime.

### 3.5 Write the complete project in one pass

Write the full `video.yaml` in a single write based on the plan — all scenes,
objects, animations, assets. No placeholder comments or TODOs. For variants
use `variables:` + `${name}` + repeated renders with `--var` (there is no
`--batch`); for repeated UI use `components:` / `includes:`.

### 3.6 Validate and fix once

```bash
motionblood check PROJECT        # must exit 0
motionblood lint  PROJECT        # layout/asset/static/overflow audit
```

Read every diagnostic, fix all errors in one edit pass, re-check. Warnings
are optional unless `--strict`. If a code is unclear look it up in
`references/troubleshooting.md` — do not guess-and-retest. Target at most
1–2 check cycles.

### 3.7 Review once, then render

Render **one** `snapshot --at "<early>,<middle>,<late>"` command (or one
`frame` at 40–60% of duration). Judge the middle frame (t=0 is often empty).
Only make a targeted edit if something is clearly broken/off-screen — do not
polish tiny aesthetics in a loop. Then render once:

```bash
motionblood render PROJECT --output out --format ppm --mp4
```

### Token & time discipline (hard rules)

- **Ask format first** — never re-render because you guessed.
- **Plan in words, then write once** — one complete file beats many edits.
- **Render to judge only once** — `check`/`lint` are cheap; renders are not.
- **Never read the whole reference set or Blood source** — targeted lookup.
- **No speculative rebuilds** — only `blood build` if `motionblood` is missing.
- **Stop when it is good**; do not polish indefinitely unless asked.

### If you cannot see images, measure them

```bash
python3 - <<'PY'
from PIL import Image
import numpy as np
im = np.asarray(Image.open('/tmp/frame.png').convert('RGB')).astype(int)
mask = im.sum(2) > 60
ys, xs = np.where(mask)
if mask.sum() == 0:
    print('BLANK FRAME — nothing drew')
else:
    print('bbox y', ys.min(), ys.max(), 'x', xs.min(), xs.max(), 'px', mask.sum())
    h, w = im.shape[:2]
    print('centre colour', im[h//2, w//2])
small = np.asarray(Image.fromarray(im.astype('uint8')).convert('L').resize((72, 28)))
chars = ' .:-=+*#%@'
for row in small:
    print(''.join(chars[min(9, v * 10 // 256)] for v in row))
PY
```

| Symptom | Most likely cause |
| :-- | :-- |
| blank | text colour = background / empty text; `visible: false`; layer `opacity: 0`; object off-canvas; clip not covering time; wrong composition/timeline |
| bbox smaller than expected | shape `size` missing (defaults 160×100); text `font_size` or `letter_spacing` small |
| object at wrong place | `anchor` ≠ assumed; animated `x` in world space on a child; text alignment with explicit `size` |
| blocky pixels | `pixelate` effect; user font rendered at tiny size; nearest-neighbour image scaling |
| soft/dark edges | heavy `gaussian_blur` radius, `vignette` amount, or missing `fill` (unfilled shapes draw nothing) |
| MP4 missing/fails | output dir unwritable, or canvas exceeds H.264 level limits (level is auto-chosen from MB count × fps) |
| Audio missing in MP4 | no audio asset/clip or `--audio`; WAV must be PCM 8/16/24/32-bit |

---

## 4. Scaffold a project

```
my-video/
  video.yaml            # entrypoint
  assets/               # images / svg / .ttf fonts / .wav audio
  output/               # generated by render
```

Minimal valid project:

```yaml
schema: motionblood/v1          # REQUIRED — only motionblood/v1 accepted
validation: strict             # optional: strict (default) | permissive
default_composition: main      # optional: defaults to first
default_timeline: film         # optional

project:
  name: "My Video"             # REQUIRED, non-empty
  settings:                    # REQUIRED (width/height/fps/duration)
    width: 1280
    height: 720
    fps: 30
    duration: 6s
    background: "#0b1020"
    color:
      palette:
        ink: "#f8fafc"
        sky: "#38bdf8"
    defaults:
      color: "#f8fafc"
      font_size: 24

compositions:                  # REQUIRED, ≥ 1
  - id: main
    layers:                    # REQUIRED unless `objects:` shortcut or embedded timeline
      - id: content
        objects:
          - {id: dot, type: circle, anchor: center, position: [640, 360],
             size: [48, 48], style: {fill: "$sky"}}
```

Verify immediately: `motionblood check my-video/video.yaml`.

---

## 5. Non-negotiable coordinate rules

* Origin `(0,0)` = **top-left**. **+y is down.**
* `position: [x, y]` places the object's **`anchor`**, not its corner. Default
  anchor `top-left`; `anchor: center` is the common surprise
  (`position: [w/2, h/2]` centres an object).
* `size: [w, h]` is local pixels. Shapes without `size` default to `160×100`.
  `text`, `image`, `svg`, `group`, `instance` without `size` get measured /
  intrinsic sizes (text: measured with the active font's real metrics; image: native image size).
* `rotation` spins around `pivot`, which defaults to the **anchor**. Add
  `pivot: center` to spin a shape in place when anchor is default.
* `scale` multiplies **around `pivot`**; it does not change sibling layout.
* **Group `scale` in MotionBlood propagates to child offsets.** Group
  `position` moves children rigidly. For whole-scene pan/zoom/roll use the
  composition `camera:` — don't scale a root group.
* Children are positioned in the **parent's local space**, inherit the
  parent's animated position/rotation/scale and opacity. `parent: id` nests a
  sibling object by id (children listed under `children:` also work).
* Layers draw in ascending `order` (stable), objects draw in declaration order
  (later = on top). `layer.opacity < 1` or non-normal blend composites the
  layer into a temp frame.
* Do not use static `x`/`y`/`width`/`height` keys on objects — they are not in
  the strict schema (`E001`); use `position` / `size` and animate properties
  `x`, `y`, `width`, `height`.
* `clip_path` clips **fills only** (not strokes/text/images).
* `visible: false` hides an object and its children.

---

## 6. What to reach for

| Need | Use |
| :-- | :-- |
| solid/gradient/pattern panel | `rect` / `rounded-rect` + `style.fill` / `style.gradient` / `style.pattern` |
| star / polygon / ellipse / line | `type: star` (star_points, inner_radius), `polygon` (sides or vertices), `ellipse`, `line` |
| logo, icon, organic shape | `path` with SVG path data (full flattening incl. arcs); `svg` asset (file subset) |
| image background / photo | `image` with `asset:` or `src:` (PNG/JPEG decoded by Blood image; nearest sampling) |
| sprite sheet | `sprite` + `frame_w`/`frame_h`; `state:` numeric frame or `animation:` (≈10 fps cycle) |
| text / revealed text / curved text | `text` (+ `spans`, `text_reveal` characters/words/lines, `text_path`) |
| reusable badge/card | `components:` + `type: instance` + `props` (`{{param}}`) |
| whole-scene pan / zoom / roll | composition `camera:` with `animate:` (2D or perspective 3D) |
| native 3D planets/objects | `camera.projection: perspective` + `type: mesh` + `type: light` (see `references/3d.md`) |
| grain / vignette / bloom / distortion | composition `effects:` |
| cut scenes together | `timelines:` with one clip per composition |
| template variants over rows | `variables:` + `${name}` + `--var name=value` renders |
| procedural motion / helpers | `expression:` scripts (`let`, `fn`, `if/else`, `hash`, `noise2`, `fbm`) |
| review frames / audits | `snapshot`, `lint`, `info`, `assets`, `docs` |

More, tested numbers: `references/cookbook.md`.

---

## 7. Animation in one page

```yaml
animations:
  # tween (from optional -> current property value)
  - {property: opacity, from: 0, to: 1, start: 0s, duration: 0.6s, easing: ease-out}

  # keyframes: `time` is relative to start + delay, easing belongs to the
  # previous keyframe (or each keyframe's easing drives the span to the next)
  - property: y
    start: 0s
    duration: 2s
    keyframes:
      - {time: 0s, value: 0, easing: ease-out}
      - {time: 1.2s, value: 180, easing: linear}
      - {time: 2s, value: 120}

  # loop forever, bounce
  - {property: rotation, from: -3, to: 3, start: 0s, duration: 3s, yoyo: true, repeat: infinite}

  # expression (scalar property)
  - {property: x, start: 0s, duration: 4s, expression: "80 + 40*sin(time*2)"}

  # expression script: let bindings, helpers, conditionals
  - property: opacity
    start: 0s
    duration: 999s
    expression: |
      fn bump(x) = ease_out(clamp(x, 0, 1));
      let t0 = 0.4;
      if (time < t0) { 0 } else { bump((time - t0) / 0.5) }

  # presets (no property needed)
  - {preset: slide-in-up, start: 0s, duration: 0.7s, amount: 120, easing: ease-out}
```

Animatable properties: `x y position width height size scale scale.x scale.y
scale.z rotation rotation.x rotation.y rotation.z opacity fill color stroke
stroke_width anchor path` (3D mesh/group: `position.x/.y/.z`,
`rotation.x/.y/.z`, `scale.x/.y/.z`). Camera properties live in
`camera.animate:` with names `camera.zoom`, `camera.fov`,
`camera.position(.x/.y/.z)`, `camera.target(.x/.y/.z)`,
`camera.rotation(.x/.y/.z)`.

Easings that exist: `linear`, `ease-in`, `ease-out`, `ease-in-out`,
`ease-in-cubic`, `ease-out-cubic`, `ease-in-out-cubic`, `ease-out-back`,
`bounce-out`, `smoothstep`, `cubic-bezier(a,b,c,d)`, `step(n)`,
`step(n, start)`, `step-start`, `step-end`, `discrete`/`hold`/`constant`,
`hermite`, `catmull-rom`, `spring`, `damped-oscillation`.

**Unknown easing names silently become `linear`.** Don't use names like
`elastic-out`, `back-in`, or `bounce-in-ease`; build overshoot with keyframes
or `ease-out-back` / `bounce-out`.

Presets: `fade-in fade-out slide-in-left slide-in-right slide-in-up
slide-in-down pop-in pulse spin bounce-in shake`. `amount` defaults: slide/
bounce `120` px, pulse peak `1.15`, spin `360` deg, shake `16` px.
Preset meanings: `slide-in-up` enters from below (`base.y + amount` →
`base.y`), `slide-in-down` from above; `bounce-in` enters from above with a
bounce; `pop-in` scales with ease-out-back.

Timing details:

* `start` and `delay` are seconds; effective start = `start + delay`. Before
  start, a tween holds its `from` value (or base); after end it holds `to`;
  an expression is evaluated at all times (its own envelope controls start).
* `repeat: N` repeats N times total; `repeat: infinite` loops forever;
  `yoyo: true` reverses on odd iterations; `reverse: true` flips progress.
* `duration` missing/0 ≈ instant (epsilon). Set explicit durations.
* `composition: replace | add | multiply` controls scalar accumulation
  (default `replace`).
* Keyframe `time` values are offsets from `start + delay`, not absolute scene
  time.

**Scripting inside `expression:`** (deterministic, per frame; multi-line via
YAML `|`):

* `let name = value;` locals in `{ ... }` blocks (block value = last expr).
* `if cond { a } else { b }`, `if (cond) a else b`, `else if`, ternary
  `cond ? a : b`; user `fn name(a, b) = expr;` at top; recursion depth 64 +
  step budget; errors fall back.
* Env vars: `time`/`t`, `duration`, `progress` (t/duration clamped), `fps`,
  `frame` (floor(t*fps)), `iteration`, `value` (current property value).
* Builtins: `sin cos tan asin acos atan atan2 abs sign floor ceil round trunc
  fract sqrt hypot dist exp exp2 log log10 log2 deg rad min max pow clamp
  clamp01 lerp remap step smoothstep ease_in ease_out ease_in_out mod wrap
  pingpong noise noise2 fbm hash hash2 rand random`; consts `pi tau e`;
  scientific notation `1e-3`.
* `hash`/`hash2`/`rand` deterministic `[0,1)`; `noise`/`noise2`/`fbm` value
  noise `[-1,1]`.
* **Expression pitfalls in MotionBlood:** expression values are scalar.
  `position` expression only drives **x** (use separate `x` and `y`
  animations); color/fill/stroke expressions drive **opacity**, not colour
  (use keyframes/tweens for colours); path expression is ignored (use path
  keyframes).

Not animatable (author statically): `clip_path`, `corner_radius`, `dash`,
`blend_mode`, per-object effect parameters, `text` content, `visible`,
gradient/pattern paints, `morph_path`/`morph` (use `path` keyframes to morph).
Composition-level effect parameters ARE animatable via `animate:` inside each
effect entry.

---

## 8. Effects

```yaml
# composition-level (applied to the finished frame; params animatable)
compositions:
  - id: main
    effects:
      - {type: vignette, amount: 0.35, radius: 0.48, softness: 0.45}
      - {type: grain, amount: 0.02, seed: 11}
      - type: gaussian_blur
        radius: 0
        animate:
          radius:
            - {time: 0.0, value: 0.0}
            - {time: 1.5, value: 4.0}
```

**Every required parameter of an effect must be supplied → `E090`.** Colours
in effects are `[r, g, b, a]` arrays (or hex strings / palette tokens); alpha
`0..255` in the array form. Unknown effect types warn `W090` and are skipped.

Applied at composition scope:

| type | required fields | notes |
| :-- | :-- | :-- |
| `gaussian_blur` | `radius` | two box-blur passes (fast prefix-sum approximation) |
| `glow` | `radius`, `color`, `intensity` | blurred frame tinted & added |
| `vignette` | `amount`, `radius`, `softness` | squared-distance LUT |
| `grain` | `amount`, `seed` | precomputed 256² tile |
| `pixelate` | `block_size` | |
| `exposure` | `stops` | |
| `contrast` | `amount`, `pivot` | `pivot` 0..1 |
| `hue_saturation` | `hue_degrees`, `saturation`, `brightness` | |
| `chromatic_aberration` | `amount`, `angle_degrees` | |
| `wave_distortion` | `amplitude`, `wavelength`, `phase`, `horizontal` | |

Parsed/validated (`E090` still enforced) but **not applied** at composition
scope (ignored at render; don't rely on them): `motion_blur`, `drop_shadow`,
`inner_shadow`, `soft_shadow`, `rim_light`, `displacement_map`,
`directional_fade`.

Per-object `effects:` only draws `drop_shadow` / `soft_shadow` and `glow`
approximations, and only for generic vector shapes (`rect`, `rounded-rect`,
`circle`, `ellipse`, `line`, `polygon`, `star`, `path`, inline svg fallback) —
text/image/svg-file objects skip per-object effects. Shadow/glow are simple
offset fills / strokes, not blurred.

Blend modes (objects, layers, clips): `normal multiply screen overlay darken
lighten add subtract difference exclusion hard-light soft-light color-dodge
color-burn` (implemented in `blend_rgb`; `normal` is the fast path).

---

## 9. Timelines (multi-scene films)

```yaml
default_timeline: film
timelines:
  - id: film
    duration: 12s
    timebase: "30"
    work_area: {start: 0s, end: 12s}
    tracks:
      - id: picture
        order: 0
        clips:
          - {id: s1, composition: intro, start: 0s, duration: 3s}
          - {id: s2, composition: body,  start: 3s, duration: 6s}
          - {id: s3, composition: outro, start: 9s, duration: 3s}
```

Clip sources: `composition:` (optionally `layer:` to render only that layer of
the composition), nested `timeline:`, `asset:` (image) or `color:` (solid
fill). Clip timing: `start`, `duration` (or `end`), `offset`/`in_point`
(default 0), `speed`/`time_scale`, `reverse`, `loop_mode` (`loop`,
`ping_pong`, `hold`, otherwise no loop), `loop_count`, `freeze_frame`.
`work_area: {start, end}` (alias `range:`) limits `render --timeline`;
`duration <= 0` is inferred from the latest clip end. Clips overlapping in
time on any tracks are composited in encounter order (warnings for overlap).

Embedded timeline: a composition with `timeline: {...}` and no layers/objects
links that timeline as its body (`embedded_tl`); compose by id or let default
selection render it.

```bash
motionblood render film.yaml --timeline film --output out --format ppm --mp4
```

Without `--timeline`/`--composition`, `render` uses `default_timeline` if
declared, otherwise `default_composition` (first composition).

Composition `file:` loads external composition YAML relative to project dir
(shape `{composition: {...}, layers: [...]}` or a bare composition; inline
keys override file keys; missing file/empty layers `E005`, no layers `E006`).

---

## 9b. Variables, camera, components, includes

### Project variables

```yaml
variables:                      # mapping or list form ({id/name, default/value})
  headline: "Roadmap 2027"
  accent: "#f59e0b"
  budget: 42
```

`${name}` substitutes in **every string scalar and map key** after parse
(comments are safe); `$${name}` escapes to literal `${name}`; unknown names
are `E110`. Substitution covers text, colours, asset paths, expression
strings, tween/keyframe values. Override with `--var name=value` on
check/info/assets/frame/render/snapshot/lint. There is no `--batch` (`MB301`);
loop over rows in your shell for variants.

### Composition camera (2D + perspective 3D)

```yaml
compositions:
  - id: main
    camera:
      zoom: 1.1
      target: [640, 360]       # canvas point kept fixed (default center; alias center)
      position: [0, 0]         # pan offset px
      rotation: 0              # roll degrees around target
      fov: 45                  # 3D perspective only
      animate:
        - {property: camera.zoom, from: 1.0, to: 1.35, start: 0s, duration: 4s, easing: ease-in-out}
        - {property: camera.position.x, from: 0, to: 120, start: 0s, duration: 5s, expression: "60*sin(time)"}
```

Animatable camera props: `camera.zoom`, `camera.fov`,
`camera.position(.x/.y/.z)`, `camera.target(.x/.y/.z)`,
`camera.rotation(.x/.y/.z)`. Invalid `zoom <= 0` is `E111`. For 3D add
`projection: perspective`, `near`, `far`, `sky`, `bloom`, `exposure` — full
reference in `references/3d.md`. Declare camera on the composition.

### Components (reusable blocks)

```yaml
components:
  badge:
    params:
      label: {default: "NEW", required: false}
      tint: {default: "#38bdf8", required: false}
    objects:
      - {id: bg, type: rounded-rect, size: [120, 36], corner_radius: 18, style: {fill: "{{tint}}"}}
      - {id: txt, type: text, text: "{{label}}", anchor: center, position: [60, 18],
         style: {font_size: 16, color: "#0b1020", align: center}}
compositions:
  - id: main
    layers:
      - id: content
        objects:
          - {id: b, type: instance, component: badge, position: [64, 64], props: {label: "LIVE", tint: "#fb7185"}}
```

`{{param}}` substitution applies to all string scalars in the component's
objects (including animation expressions/twens). Param defaults come from
`params.<k>.default` (or a scalar value); missing required param is `E032`;
unknown component is `E030`. Component objects compile as children of a group
at the instance position/size; animations on the instance apply to the group.
There is no built-in catalog/add (`MB301`) — define blocks yourself or via
`includes:`.

### Includes

```yaml
includes:
  - path: "blocks/lower-third.yaml"    # relative to project dir
```

Included YAML is variable-substituted, then merged under the main document:
maps (`assets`, `fonts`, `components`) merge with **main winning**; sequences
(`compositions`, `timelines`) concatenate main-first. Only those top-level
keys merge — put reusable blocks in `components` or `compositions`. Missing
include → `E000`.

### Assets

```yaml
assets:
  logo: {type: svg,   src: "assets/logo.svg", preload: true}   # map form
  photo: {type: image, src: "assets/plate.jpg"}
  brand: {type: font, src: "assets/Brand-Bold.ttf"}            # TrueType font
  score: {type: audio, src: "assets/score.wav",
          metadata: {gain_db: "0", fade_in: "0.2", fade_out: "0.5"}}
# or list form: [{id: logo, type: svg, src: ...}]

fonts:                              # optional family/weight registry
  - {family: "Brand", weight: 700, asset: brand}
```

Reference images/SVGs via `asset: logo` (resolved to base_dir + src) or
direct `src:`. Fonts resolve through `style.font: "@brand"` (asset id),
`style.font: "assets/Brand-Bold.ttf"` (direct path, relative to project dir),
or `style.font_family: "Brand"` + `style.font_weight: 700` through `fonts:`.
Without a font, the embedded MIT **Hack** (Regular/Bold) default is used.
User `.ttf` fonts are parsed and rasterized natively (TrueType `glyf`, no
external libraries). Audio assets (`type: audio`, WAV PCM 8/16/24/32-bit) are
muxed automatically into `final.mp4`: use timeline clip
`{asset: score, start: 0s, duration: 6s}` or rely on the project's first audio
asset; `render --audio FILE` overrides. `assets` command and `lint` report
missing files (`missing_asset` error).

---

## 10. Native 3D (summary)

Set `camera: {projection: perspective, ...}` on a composition, add `type:
light` objects (`point`/`directional`/`ambient` in `light:`) and `type: mesh`
objects (`mesh: {primitive: sphere|box|plane|ring|disc|cylinder|cone|torus|
inline, material: {pattern: ...}}`). The 3D pass renders behind the 2D pass;
2D objects are not depth-tested against meshes. Materials: `solid`, `noise`,
`bands`, `earth`, `mars`, `rock`, `sun`, `rings`, `backdrop`, `floor` with
fields `color`, `color2`, `color3`, `spot_color`, `atmosphere`, `emissive`,
`emissive_strength`, `atmosphere_strength`, `roughness`, `specular`, `seed`,
`scale`, `bands`, `turbulence`, `opacity`, `double_sided`, `spot_lat`,
`spot_lon`, `spot_radius`. Animatable 3D props use `.x/.y/.z` suffixes.
Read `references/3d.md` before building a 3D scene; see

---

## 11. Text & typography rules (native TrueType)

* **Default font: embedded Hack (MIT License)** Regular (weight < 600) and
  Bold (weight ≥ 600), subset to Latin-1, general punctuation, arrows, math
  signs and box drawing; UTF-8 input is decoded to codepoints.
* **User fonts:** any TrueType `.ttf` (`glyf` simple/compound, `cmap` 4/6/12,
  `hmtx`, optional `kern`): `assets: {id: {type: font, src: ...}}` +
  `style.font: "@id"`, direct `style.font: "assets/Foo.ttf"`, or
  `fonts: [{family, weight, asset}]` with `style.font_family` +
  `style.font_weight`. Missing glyphs fall back to the embedded default; a
  missing/unreadable font falls back to Hack. OpenType CFF `.otf`, variable
  fonts, ligatures/GPOS shaping are not supported (basic `kern` is).
* `font_size` = em size in px (default `32`); glyphs are anti-aliased vector
  rasterizations (coverage cached per font/glyph/effective pixel size), so
  text stays crisp when rotated or scaled by object/camera transforms.
* Width/advance uses each glyph's real `hmtx` advance + optional `kern` +
  `letter_spacing` px. Line height = `font_size * style.line_height * 1.15`
  (default `line_height: 1.2`), baseline at `ascent` (~0.93 em for Hack).
* Intrinsic text box (no `size:`): measured at compile with the active font's
  real metrics (max line width × stacked line height), so `anchor:
  center/right/bottom` and `align: center/right` work as expected. With
  explicit `size:`, the box is your width/height; `align` positions lines
  inside it, and `wrap: true` wraps words to the box or `max_width`.
  `lint` warns `text_overflow` when text exceeds explicit `size` width or
  `max_width` (and `wrap` is false).
* `spans: [{text, color, font_size}]` render sequentially; newlines in a span
  break lines; a segment's font_size changes its own advance.
* `text_reveal: {mode: characters|words|lines, start, duration}` progressively
  reveals Unicode characters (mode omitted/other = characters). Works with
  spans
* `text_path: "M ..."` + `text_path_offset` lays glyphs along a path
  (axis-aligned glyphs, path point = baseline).
* Text colour: `style.color` (falls back to `style.fill` then white).
  `style.gradient`/`pattern` do not paint text.
* `type: text` objects can have children (they inherit text transform).

---

## 12. Compatibility & limits (v1)

Implemented: schema `motionblood/v1` only (dual `v1`/`v1.0` alias removed);
root/settings/palette/variables/includes/assets/fonts/components; compositions
(inline/file/embedded timeline); layers; 2D objects listed in §6; text reveal
(characters/words/lines), text_path, spans, wrap; gradients/patterns/strokes/
dash; tweens/keyframes/expressions/presets; easings listed in §7; 2D camera;
timelines with offset/speed/reverse/loop/hold/freeze/asset/color/nested clips;
14 blend modes; effects in §8; native 3D pass (`three.blood`); CLI commands in
§2.

Diagnosed / skipped (not silently wrong):

* `characters`, `physics`, `composition.audio_react` → warning `MB201`,
  ignored; the rest of the project still renders.
* Unknown/unsupported mesh primitive or malformed `mesh:`/`light:` →
  warning `MB114`, object skipped.
* `preview`, `catalog`, `add`, `keyframes`, `--batch` → `MB301` error.
* Video clips, SSAA (rendered 1×), exact procedural-texture parity,
  compressed audio codecs (AAC/MP3/Opus), OpenType CFF `.otf`/variable fonts,
  full shaping/ligatures: not present. Native TrueType `.ttf` fonts (default
  embedded MIT Hack + user fonts) and native WAV PCM audio muxing into MP4
  `sowt` audio tracks are supported — no ffmpeg needed.
* Static `morph_path`/`morph` supported on `path` (same numeric count);
  composition-scope `motion_blur`, `displacement_map`, `directional_fade`,
  `rim_light`, `inner_shadow` validated but not applied; per-object effects
  only shadow/glow on vector shapes.
* `sprite_states`/`transitions`/`columns` metadata ignored (basic frame
  cycling: `state:` numeric frame or `animation:` cycles at 10 fps);
  `fill_rule`/`modifiers`/`annotations`/`layer` accepted and ignored.
* Per-object shadow/glow are hard-edged approximations (no blur).
* Unknown keys fail strict validation (`E001`); use `validation: permissive`
  or `--permissive` to downgrade to `W001` while iterating.
* Lint does not implement full title-safe/contrast/WCAG audits; it reports
  missing assets/clip comps (errors), static/empty/offscreen/text overflow/
  clip overlap/zero-length/empty timeline (warnings).

---

## 13. Lint & diagnostics quick table

Compiler: `E000` I/O/YAML/include, `E001` unknown key (strict), `E002` schema
must be `motionblood/v1`, `E003` project.name required, `E004` settings/
compositions invalid, `E005` comp file failed, `E006` comp has no layers,
`E007` composition missing id, `E008` duplicate composition id, `E009` missing
default_composition, `E010` missing default_timeline, `E030` unknown component,
`E032` missing required prop, `E090` effect missing required param, `E091`
effect without type, `E110` unknown variable, `E111` bad camera zoom. Warnings:
`W001` unknown key (permissive), `W031` parent id not found (treated as root),
`W090` unknown effect type, `MB114` unsupported mesh primitive, `MB201`
characters/physics/audio_react ignored.

Lint codes: errors `missing_asset`, `missing_clip_composition`; warnings
`sweep_static` (composition ≥3s with no anim/camera), `empty_scene`,
`object_offscreen` (static non-animated object fully outside canvas),
`text_overflow`, `clip_overlap`, `zero_length_clip`,
`zero_duration_timeline`.

Full fixes: `references/troubleshooting.md`.

---

## 14. Verify before you claim success

Minimum evidence (once, not in a loop):

1. `check` prints `OK:` with expected composition/timeline counts.
2. `lint` has no errors (review warnings); one snapshot/early-middle-late
   frame was inspected or measured.
3. `render` completed and output exists with expected size:

```bash
ls -la out/final.mp4
python3 - <<'PY'
p='out/final.mp4'
d=open(p,'rb').read()
print('bytes', len(d), 'has moov', b'moov' in d)
PY
```

A non-trivial MP4 is more than a few hundred bytes and contains `moov`;
`ffprobe` isn't required by MotionBlood itself.

---

## 15. Reference index

| File | Contents |
| :-- | :-- |
| `references/cheatsheet.md` | complete supported grammar, allowed-key lists, defaults, object/style/animation/effect/camera/3D/timeline/component fields, CLI, diagnostics |
| `references/cookbook.md` | tested recipes: title card, kinetic text, gradients/glow, particles, path morph, timeline film, components, variables/—var, camera, effects stack, 3D orrery, images/svg |
| `references/troubleshooting.md` | diagnostics + fixes, lint findings, blank frames, font/text/audio gotchas, effect/timing/3D pitfalls, unsupported features |
| `references/3d.md` | native 3D camera, primitives, tessellation, materials, lights, sky, bloom, example |
| `references/full-schema-example.yaml` | self-contained strict-valid sample touching the supported 2D schema + 3D composition |

Repo references when checkout available: `README.md`, `examples/*`,
`motionblood docs <topic>`.
