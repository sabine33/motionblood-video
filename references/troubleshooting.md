# MotionBlood troubleshooting

Look up the diagnostic code or symptom, apply the fix once, re-run
`motionblood check` (fast) — avoid guess-and-retest loops.

## 1. Diagnostic codes

### Errors

| code | message / cause | fix |
| --- | --- | --- |
| `E000` | cannot read project file / YAML parse failure / cannot read include | check path relative to project dir; fix YAML indentation/tabs/quotes; `motionblood info` shows parse failure |
| `E001` | unknown key `'X'` in `<where>` (strict validation) | remove/rename the key to the allowed schema (see `cheatsheet.md` allowed-key lists), or use `validation: permissive` / `--permissive` while iterating. Common offenders: static `x`/`y`/`width`/`height` on objects (use `position`/`size`), `color.palette` typos, keys inside `light:`/`mesh:`? (those are not key-checked — E001 is for root/project/settings/color/composition/layer/object/style/animation/camera/timeline/track/clip) |
| `E002` | schema must be `motionblood/v1` (got `'...'`) | use exactly `schema: motionblood/v1` — v1.0/v2/other names are rejected (dual schema alias removed) |
| `E003` | `project.name` is required and non-empty | add `project: {name: "..."}` |
| `E004` | settings width/height <= 0, OR `compositions:` missing/empty | set positive width/height; provide ≥ 1 composition |
| `E005` | composition declares `file:` but no layers could be loaded | check path relative to project dir; file must contain a composition/layers/objects map |
| `E006` | composition has no layers | add `layers:` (each `{id, objects: [...]}`), or use `objects:` shortcut, or embedded `timeline:` |
| `E007` | composition #i has no id | give every composition an `id:` |
| `E008` | duplicate composition id | make ids unique |
| `E009` | `default_composition` id not found | match a composition id exactly (or remove) |
| `E010` | `default_timeline` id not found | match a timeline id exactly (or remove) |
| `E030` | object references unknown component `'name'` | declare under root `components:` (or composition-local `components:`), check spelling |
| `E032` | instance missing required prop `'k'` for component | add to `props:` or give param a `default:` |
| `E090` | effect `'type'` is missing required parameter `'param'` | supply every required field (or an `animate:` track for it); see `cheatsheet.md` §9. Note object-level effects also enforce requirements |
| `E091` | effect without `type` | add `type:` to every effect entry |
| `E110` | unknown variable `'name'` | declare under `variables:` or pass `--var name=value`; escape literal with `$${name}` |
| `E111` | camera zoom must be > 0 | use positive `camera.zoom` (or tween/keyframes to > 0) |
| `MB301` (CLI) | verb/flag not implemented | `preview`, `catalog`, `add`, `keyframes`, `--batch` are not in MotionBlood v1; use `snapshot`/`frame`/`render`; loop variants with `--var` externally |

### Warnings (exit 0; `lint --strict` treats lint warnings as failure)

| code | cause | fix / note |
| --- | --- | --- |
| `W001` | unknown key under permissive validation | harmless while iterating; remove before shipping |
| `W031` | object `parent:` id not found in layer; treated as root | fix parent id or use `children:` nesting |
| `W090` | unknown effect type (skipped at render) | check spelling (`gaussian_blur`, `vignette`, ...) |
| `MB114` | mesh primitive unsupported (not sphere/box/plane/ring/disc/cylinder/cone/torus and no inline vertices/faces) or mesh/light object without its map block | fix `primitive:`/add `vertices`+`faces`; note `light:` and `mesh:` blocks themselves are not strict-key-checked but must be maps |
| `MB201` | `characters:` / `physics:` / composition `audio_react:` declared, ignored | MotionBlood v1 does not support rigs, physics, audio-reactive scenes; remove or accept that they are skipped while 2D/3D renders |

### CLI errors (non-diagnostic)

| message | cause |
| --- | --- |
| `error: unknown composition 'x'` | `--composition` id not found |
| `error: unknown timeline 'x'` | `--timeline` id not found |
| `--composition and --timeline are mutually exclusive` | pass only one |
| `unsupported --format 'x'` | use `png`, `jpg`/`jpeg`, or `ppm` |
| `--strict and --permissive are mutually exclusive` | pick one |
| `unknown option '--x'` | typo/flag not supported; `--quality`/`--speed` are accepted no-ops |
| `error: no project file given` | pass PROJECT path |
| `error: native MP4 encode failed (could not write ...)` | output path unwritable/disk full; `--mp4` uses the built-in encoder (no ffmpeg needed) |
| `cannot read project file` with `--batch`/`keyframes` | those verbs/flags are `MB301` — use supported verbs |

## 2. Lint findings

`motionblood lint PROJECT [--json] [--strict] [--var ...]`.

| code | severity | meaning | fix |
| --- | --- | --- | --- |
| `missing_asset` | error | declared asset `src` does not exist relative to project dir | fix path / create file; `motionblood assets` shows `(MISSING)` |
| `missing_clip_composition` | error | timeline clip `composition:` references unknown id | fix id or add composition |
| `sweep_static` | warning | composition duration ≥ 3s and no animations and no camera | add motion or ignore |
| `empty_scene` | warning | composition has no visible non-group objects | add drawable objects (or ignore intentional empty comp) |
| `object_offscreen` | warning | non-animated object's static box is fully outside canvas (skipped inside animated ancestor groups) | reposition; animations intentionally offcanvas are skipped by this check |
| `text_overflow` | warning | text intrinsic width exceeds `style.max_width` (and no wrap), or exceeds an explicit `size` width without wrap | reduce `font_size`/`letter_spacing`, shorten text, set `wrap: true` with box width, or raise `max_width` |
| `clip_overlap` | warning | two timeline clips overlap in time (even across tracks; flattened check) | adjust `start`/`duration`; ignore if intentional layering |
| `zero_length_clip` | warning | clip duration ≤ 0 | set positive `duration` or `end > start` |
| `zero_duration_timeline` | warning | timeline has no clips | add clips or ignore |

Lint does NOT implement full title-safe / contrast / WCAG audits.
`--strict` returns non-zero if warnings exist; default only fails on errors.
Compiler warnings (`MB201`, `W001`, ...) also appear as lint findings.

## 3. Blank or wrong frames

| symptom | likely cause | fix |
| --- | --- | --- |
| completely blank frame | shape has no fill/gradient/pattern/strokes; `visible: false`; layer `opacity: 0`; wrong `composition`/`timeline`; text colour equals background; text empty or unknown glyphs | add `style.fill`, check visibility/opacity, check `--composition`/`--timeline`, verify colour contrast |
| frame blank at t=0 | many animations start at `from: 0`/opacity 0 or slide offscreen; intro objects haven't entered | review at middle time (`snapshot --at "0.5s,2s,3.5s"`), don't judge only t=0 |
| object missing | `parent:` typo → treated as root (W031) with parent-local coordinates; anchor wrong; child placed outside parent; layer order behind background | fix parent id, check `anchor`, `position` is in parent-local space, layer/object order (later on top) |
| object at wrong size | shape missing `size` → 160×100; `scale` vs `size` confusion; `%` lengths resolve against parent box (canvas for root) | set explicit `size`; use camera for scene zoom, not group scale |
| text starts at position instead of centered | old behavior; fixed in v1.0.0 via intrinsic box. If still misaligned: explicit `size` box narrower than text, or `align` expecting intrinsic vs box | remove `size` for auto intrinsic centering, or make box ≥ text width; `align` works within box width |
| text clipped/wrapped oddly | `wrap: true` but no `size:`/`max_width`; `size` width in px smaller than the font's real advances | keep `size`/`max_width` wide enough for the active font, or let auto-size measure it; check with `lint` (`text_overflow`) |
| text shows blank/fallback shapes | character missing from the selected custom font; CFF `.otf`/variable font unsupported | use a `.ttf` containing the glyph (or omit `font` to use embedded Hack); missing glyphs fall back to Hack |
| image missing | asset not declared/path wrong; image decode unsupported format; no `style.fill` placeholder invisible | run `assets`/`lint`, use PNG/JPEG, add `style.fill` to see placeholder |
| sprite wrong frame | `state:` string not numeric; `frame_w`/`frame_h` missing so frame = whole image; columns inferred from image width / frame_w | set `frame_w`, `frame_h`, `state: "2"` or `animation: "run"` (10 fps cycle) |
| 3D scene black | no lights (lit materials black) or camera facing away / far plane / objects at origin inside near plane; material `backdrop`/emissive only exception | add point/ambient light, check `position`/`target`/`fov`/`far`, see `references/3d.md` |
| 2D content hidden in perspective comp | perspective composition renders 3D pass then 2D layers; 2D objects use screen coords (identity camera) | place 2D overlays in screen coordinates |
| timeline blank | clips don't cover time; `work_area` excludes; composition duration mismatch; `loop_mode` stopped via `loop_count` | check `info` timeline duration, clip start/duration, work_area; snapshot at t inside clips |
| MP4 wrong length / stale | older frames left in output dir | fixed: native encoder encodes exactly `nframes` IDR frames; clean dir if you inspect frames manually |

Measurement snippet when you cannot view images (also in `SKILL.md`):

```bash
python3 - <<'PY'
from PIL import Image
import numpy as np
im = np.asarray(Image.open('/tmp/frame.png').convert('RGB')).astype(int)
mask = im.sum(2) > 60
ys, xs = np.where(mask)
print('blank' if mask.sum()==0 else (xs.min(), xs.max(), ys.min(), ys.max(), mask.sum()))
PY
```

## 4. Animation gotchas

* **Keyframe times are relative to `start + delay`**, not absolute scene
  time. With `start: 1s` and keyframe `{time: 1s, value: ...}`, the keyframe
  happens at t=2s.
* Keyframes' `easing` belongs to the span leaving that keyframe (last ignored).
* `duration: 0`/missing ≈ instant; a tween jumps to `to` almost immediately
  and holds. Set explicit durations.
* Before `start`, a tween holds `from` (or base if no from); after end holds
  `to`. Expressions always evaluate (use `clamp(time - t0, ...)` for delays).
* `repeat: infinite` works in YAML as string; `repeat: 2` = total two plays
  (not extra two). `yoyo: true` flips odd iterations.
* Presets ignore `property`; set `amount` for slide/bounce/pulse/spin/shake.
  Unknown preset names silently do nothing for that animation.
* Unknown easing names silently become `linear` — use only the easings in
  `cheatsheet.md` §13 (`ease-out-back` and `bounce-out` exist; there is no
  `elastic-out`/`back-in`/`bounce-in` easing name).
* **Expression on `position` only changes x** (scalar result). Animate `x`
  and `y` in separate animation entries (both may be expressions) for orbiting.
* **Expression on `fill`/`color`/`stroke` sets opacity**, not color; use
  tweens/keyframes with colour values for colour transitions.
* Expression on `path` is ignored; use `path` keyframes with same numeric
  count or static `morph_path` + `morph`.
* `scale` tween accepts scalar or `[sx, sy]`; `width`/`height` tweens resize
  shape geometry. `position` tween accepts `[x, y]`.
* `composition: add` adds the delta `(v - from)` to current; `multiply`
  divides by `from` when nonzero; only scalar/v2 position paths implemented —
  avoid `multiply` with `from: 0`.
* Multiple animations on the same property run in order, later entries
  overwrite earlier ones for `replace` (base state is re-derived each frame,
  not the previous animation's output except through accumulation rules).
* Group `scale` scales children's positions too; camera zoom/pan is the safe
  way to move a whole scene.

## 5. Effect gotchas

* Every required parameter must be present even if the effect is later
  skipped at render — `E090` checks statically and counts `animate:` tracks
  as presence.
* Effect colours: `[r,g,b,a]` with alpha 0..255, or hex/palette string (alpha
  in hex string 0..1 for rgba()). Palette tokens work if palette defined.
* `contrast` uses `amount` and `pivot` (0..1); `vignette` requires `amount`,
  `radius`, `softness`; `grain` requires `amount`, `seed`; `wave_distortion`
  requires `horizontal`.
* Composition-level `motion_blur`, `displacement_map`, `directional_fade`,
  `rim_light`, `inner_shadow`, `drop_shadow`, `soft_shadow` are validated but
  **not applied** at composition scope in v1. Use per-object `effects:` for
  shadow/glow on vector shapes (simple hard offset/stroke approximations).
* Per-object effects only render on generic vector shapes — not on `text`,
  `image`, `svg` files.
* `gaussian_blur` is two box passes (fast, not exact Gaussian); large radii
  are O(n) but soften whole frame; combining heavy blur + large render is
  slow.
* `chromatic_aberration` shifts channels by integer pixels (`amount` round).
* Effects apply in listed order after camera/3D; `glow` and `exposure` add
  light, bloom only exists for 3D camera (`camera.bloom`).

## 6. Font/text gotchas

* Native TrueType: embedded Hack (MIT) is the default (Regular/Bold, Latin-1,
  punctuation, arrows, math, box drawing subset). User `.ttf` fonts render
  whatever glyphs they contain (`assets` `type: font` + `font: "@id"`,
  direct `style.font: "assets/Foo.ttf"`, or `fonts:` registry family/weight);
  missing glyphs fall back to Hack. OpenType CFF `.otf`, variable fonts,
  ligatures/GPOS shaping unsupported (basic `kern` supported).
* `font_size` is the em size in px; advances come from the font's real
  metrics + `letter_spacing`; line height `font_size * line_height * 1.15`.
* Default `font_size` 32 when omitted; default line height `1.2` → line
  advance `font_size * 1.2 * 1.15`.
* Without `size:`, intrinsic box = max line width × `lines * font_size *
  line_height * 1.15`, so `anchor: center` centers on position and `align`
  works within the box. Empty text has zero size.
* With explicit `size: [w,h]`, `w` is the box width for align/wrap; text can
  overflow vertically (no clipping). `max_width` with `wrap: true` overrides
  wrap width (v1.0.0+); `lint` warns if text width > `max_width` without wrap
  or > explicit box width without wrap.
* `spans` are laid out sequentially on the current line; newlines in spans
  break; each span uses its own `font_size` for advance.
* `text_reveal`: before `start`, p=0; characters reveal
  `floor(p * bytes)`, words whole words, lines whole lines; durations use
  seconds; works with spans. Text path places glyphs along flattened path
  starting at `text_path_offset`, top edge offset `-0.8*font_size`,
  axis-aligned (does not rotate glyphs along tangent).

## 7. Validation / schema gotchas

* Only `schema: motionblood/v1` is accepted; `v1.0` alias is gone (`E002`).
* Unknown keys are errors under strict (`E001`); use `--permissive` or
  `validation: permissive` to get `W001` instead while prototyping.
  Key lists are checked at root/project/settings/color/composition/layer/
  object/style/animation/camera/timeline/track/clip. Sub-maps `gradient`,
  `pattern`, `mesh`, `light`, `text_reveal`, `keyframes` entries and `params`
  are read permissively (unknown keys inside them are ignored, not errors).
* Static `x`/`y`/`width`/`height` are NOT object keys in strict schema
  (despite the compiler tolerating them permissively in code); use
  `position`/`size`. Animation `property:` names `x`, `y`, `width`, `height`
  are valid.
* `default_composition`/`default_timeline` must reference existing ids
  (`E009`/`E010`).
* Object `type` aliases: `rectangle`/`shape` → `rect`, `null`/`empty` →
  `group`, `rounded_rect` → `rounded-rect`; default omitted type `rect`.
* `clip_path` clips fills only, local coordinates; strokes/text/images are
  not clipped.
* `gradient` fields: `type` `linear` (default) or `radial`; `stops` entries
  `{offset, color}` where offset fraction or `%`; linear defaults
  `from [0,0]` `to [w,0]`; radial defaults center `[w/2,h/2]` radius
  `min(w,h)*0.75`; `spread`: `pad` (`pad` clamps; `repeat`, `reflect`).
* Pattern `type` is `checker` (uses `cell`, default 12) or `stripes` (uses
  `period`, `duty`, `angle`); any other value behaves as checker.
* Composition `file:`/embedded `timeline:` can surprise key validation: the
  loaded external composition map is validated like an inline composition.

## 8. CLI / environment gotchas

* `motionblood` binary must be built from repo (`blood build -o motionblood`);
  `blood` toolchain must be on PATH to rebuild (`~/.local/bin`).
* `--format` values are validated; `frame` default output name follows
  format (`frame.jpg`/`frame.ppm`/`frame.png`) unless `--output` given.
* `snapshot` default output dir is `<project>/.motionblood/snapshots`;
  labels are composition id or timeline id.
* `render --timeline` with `work_area` renders only work area; fps frames
  count rounded `(end-start)*fps` min 1. Output always starts `frame_000000`.
* `--mp4` uses the built-in H.264/MP4 encoder (Constrained Baseline, yuv420p,
  all-IDR, QP 26) and native WAV PCM audio muxer — no ffmpeg dependency. Odd
  sizes round up to even. `--quality`/`--speed` accepted but ignored.
* `--batch`/`preview`/`catalog`/`add`/`keyframes` are deliberately `MB301`.
* `--var` values are substituted textually into string scalars, including
  expressions/colours; quote values carefully in shell.
* Projects that declare `characters`/`physics`/`audio_react` compile with only
  `MB201` warnings (unsupported blocks skipped); 2D and 3D content still
  renders. Font assets/`fonts:`/`style.font*` are rendered natively (TrueType
  `.ttf`; embedded MIT Hack default). Audio: WAV PCM assets/clips and
  `--audio FILE` are muxed natively into MP4 as a PCM `sowt` track.

## 9. Performance notes

* Speed-first CPU rasterizer; measured 640×360 @ 30 fps demo ~22 ms/frame
  PNG with effects, ~12 ms/frame PPM, ~10 ms/frame PNG without effects on a
  2-core VM. `--format ppm --mp4` measured ~32 ms/frame total (render + PPM +
  native H.264 encode) on the same machine.
* Avoid giant blur radii + large canvases; image cache decodes each asset once
  per process; gradients/patterns evaluate only inside filled spans.
* Prefer flattening many small shapes into `path` only if shape count hurts;
  particles as circles are fast; 3D sphere segment counts 48×24 are plenty,
  mid-complexity 3D scenes use ~48–64 segments and ~150–250 ms/frame at 1280×720.
