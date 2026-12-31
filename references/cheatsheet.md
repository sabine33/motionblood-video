# MotionBlood MotionScript cheatsheet (`motionblood/v1`, v1.0.0)

Compact reference for what **MotionBlood** accepts and renders. Source of
truth: `model.blood` key lists, `render.blood`, `three.blood`, `main.blood`.
Strict validation rejects any key not listed here (`E001`).

## 1. Units, colours, values

| kind | forms |
| --- | --- |
| time | number = seconds; `"1.5s"`, `"500ms"`, `"1.5m"`, `"90f"`/`"90frames"` (fps-dependent) |
| angle | number = degrees; `"0.5rad"`, `"0.25turn"` |
| length | number px; `"50%"` of parent box; `"0.5n"`/`"0.5norm"` fraction of canvas |
| 2-vector | `[x, y]`, `{x, y}` / `{width, height}` / `{w, h}`, scalar (both axes) |
| colour | `#rgb`, `#rgba`, `#rrggbb`, `#rrggbbaa`, `rgb(r,g,b)`, `rgba(r,g,b,a)` (a 0..1), CSS names (`black white red green blue yellow cyan magenta gray grey orange purple transparent`), palette token `$name` |
| effect colour | `[r,g,b]` or `[r,g,b,a]` (0..255, alpha 0..255) or hex/palette string |
| boolean | `true`/`false` |
| text | plain scalar; `${var}` substituted before parse, `$${var}` escape |

Colours in styles/palettes resolve via `$tool` (palette from
`project.settings.color.palette` and composition `color.palette`, comp
overrides project). Unknown `$token` → colour parse fails (falls back, may
draw nothing) — define tokens under `color.palette`. Unknown `${var}` →
`E110`.

## 2. Root document keys

Allowed (`ROOT_KEYS`):
`schema`, `validation`, `default_composition`, `default_timeline`,
`variables`, `project`, `includes`, `assets`, `fonts`, `components`,
`characters`, `physics`, `compositions`, `timelines`.

* `schema`: REQUIRED, must be exactly `motionblood/v1` (`E002` otherwise).
* `validation`: `strict` (default) or `permissive`. `--strict`/`--permissive`
  CLI flags override. Unknown key → `E001` strict / `W001` permissive.
* `default_composition`: must match a composition id (`E009` if not).
* `default_timeline`: must match a timeline id (`E010` if not).
* `variables`: map `name: value` or seq of `{id|name, default|value}`.
* `characters` / `physics`: accepted, warn `MB201`, ignored.
* `compositions`: REQUIRED, ≥ 1 seq.

Project keys (`PROJECT_KEYS`): `name` (required non-empty, `E003`),
`version`, `description`, `author`, `tags`, `metadata`, `settings`.

Settings keys (`SETTINGS_KEYS`): `width` (960 default), `height` (540),
`fps` (30), `timebase`, `duration` (0), `background` (`#0b1020` default),
`color`, `defaults`.

`color` keys (`COLOR_KEYS`): `color_space`, `bit_depth`, `alpha_mode`,
`palette`. Palette is map `token: colour`.

`defaults` keys: `font_size`, `color`, `fill`, `font`, `anchor`, `opacity`.
Applied project → composition → layer → object (`defaults:` on each level
overrides those fields).

Canvas per composition: `width`/`height`/`fps`/`duration` override settings
when > 0; `comp_canvas` falls back to project settings.

## 3. Includes, assets, fonts, components

```yaml
includes:
  - path: "blocks/card.yaml"      # or bare string entry
```

Included YAML is parsed, variable-substituted, merged: `assets`, `fonts`,
`components` maps merge main-wins; `compositions`, `timelines` seqs
concatenate main-first. Missing include → `E000`.

Assets (map or seq):
```yaml
assets:
  tile: {type: image, src: "assets/tile.png", preload: true}
  icon: {src: "assets/star.svg"}      # type auto if omitted
```
Map:
{id, type, src, preload}; seq: [{id, type, src, preload}]. Object `asset: id`
resolves to `base_dir + src`; object `src:` resolves directly relative to
project dir; absolute paths and `@...` passed through. `assets` lists
`(MISSING)`; `lint` errors `missing_asset`. `type: svg` object uses
`parse_svg` subset: `path rect circle ellipse polygon polyline line`
(fill/stroke/width/opacity attrs, viewBox). `image` decodes through Blood
`image` (PNG/JPEG; RGB/RGBA) once per process, nearest-neighbour sampling.

Fonts (native TrueType, no libraries):
```yaml
assets:
  brand: {type: font, src: "assets/Brand-Bold.ttf"}
fonts:
  - {family: "Brand", weight: 700, asset: brand}
# style.font: "@brand" | "assets/Brand-Bold.ttf" | font_family: "Brand" + font_weight: 700
```
Default when no font resolves: embedded **Hack** (MIT) Regular/Bold (Latin-1,
punctuation, arrows, math, box drawing subset). `.ttf` (`glyf` + cmap 4/6/12 +
optional `kern`) supported; CFF `.otf`, variable fonts and shaping/ligatures
are not. Missing glyphs fall back to Hack. Audio assets (`type: audio`, WAV
PCM) auto-mux into MP4 from timeline `asset:` clips / project audio asset /
`render --audio FILE`.

Components:
```yaml
components:
  badge:
    params:
      label: {default: "NEW", required: false}
      tint: {default: "$coral", required: false}
    objects:
      - {id: bg, type: rounded-rect, size: [120, 36], corner_radius: 18, style: {fill: "{{tint}}"}}
      - {id: txt, type: text, text: "{{label}}", anchor: center, position: [60, 18],
         style: {font_size: 16, color: "#0b1020", align: center}}
```
`params` map: each param is `{default, required}` or a scalar default.
`props` on the instance override. `{{name}}` replaced in every string scalar
of the component's `objects` (including animation values/expressions).
Missing required prop → `E032`; unknown component → `E030`. Instance compiles
to a group (`otype = group`) with `size` default 0 (unless `size:` set; use
explicit/percent positions carefully), children compiled as children of the
instance group; instance `position`, `scale`, `rotation`, `opacity`,
`animations` apply to the group. Components can be declared at root or inside
a composition (`components` comp-local key merges over root).

## 4. Compositions

Allowed (`COMP_KEYS`): `id`, `name`, `file`, `width`, `height`, `fps`,
`timebase`, `duration`, `background`, `color`, `defaults`, `camera`,
`effects`, `audio_react`, `timeline`, `layers`, `objects`, `assets`, `fonts`,
`components`.

* `id` required (`E007`), unique (`E008`).
* `layers` OR `objects` shortcut (single layer `content`) OR `file:` OR
  embedded `timeline:`. No layers/objects → `E006`; file failed → `E005`.
* `audio_react` present → warn `MB201`, ignored.
* `file:` external composition YAML path relative to project dir; accepts
  `{composition: {...}, layers: [...]}` or bare composition; inline keys
  override file keys; layers/objects from file used when inline missing.
* layer keys (`LAYER_KEYS`): `id`, `name`, `order`, `visible`, `opacity`,
  `blend_mode`, `locked`, `defaults`, `objects`. `order` defaults to layer
  index; sorted ascending (stable). `opacity < 1` or non-`normal` blend
  renders to a temporary layer frame, then composites.
* composition `effects`: list of effect objects (see §9).
* composition `camera`: see §10.
* embedded timeline: composition with `timeline: {id?, duration, work_area,
  tracks: [...]}` and no layers; compiled as extra timeline (id defaults
  `<comp.id>_embedded`), composition renders it.

## 5. Objects

Allowed object keys (`OBJ_KEYS`):
`id`, `type`, `name`, `parent`, `visible`, `position`, `size`, `anchor`,
`pivot`, `rotation`, `scale`, `opacity`, `blend_mode`, `clip_path`,
`modifiers`, `style`, `effects`, `animations`, `defaults`, `children`,
`corner_radius`, `radius`, `star_points`, `inner_radius`, `sides`, `vertices`,
`closed`, `path`, `morph_path`, `morph`, `fill_rule`, `text`, `spans`,
`text_reveal`, `text_path`, `text_path_offset`, `asset`, `src`, `frame_w`,
`frame_h`, `columns`, `animation`, `sprite_states`, `state`, `transitions`,
`component`, `props`, `light`, `mesh`, `annotations`, `layer`.

Do NOT use `x`, `y`, `width`, `height` as static object keys (not allowed
strict); use `position`/`size`. They ARE valid animation `property:` names.

Normalized `type` aliases: `rectangle`/`shape` → `rect`, `null`/`empty` →
`group`, `rounded_rect` → `rounded-rect`. Default `type` if omitted: `rect`.

| type | geometry | notes |
| --- | --- | --- |
| `rect` | `size` (default 160×100); `corner_radius` rounds it too | fill/pattern/gradient/strokes/clip_path |
| `rounded-rect` | `size`, `corner_radius` (default -1 → no radius; set >0) | |
| `circle` | `size` (w,h); optional `radius` overrides w.min(h)/2 | 48-gon |
| `ellipse` | `size` (w,h) radii | 48-gon |
| `line` | `vertices` (≥2) or defaults horizontal `(0,h/2)-(w,h/2)` using `size`; `closed` default true, set `closed: false` to avoid closing last→first stroke | strokes only visible |
| `polygon` | `vertices` (≥3) or regular `sides` (default 6) inscribed in `size` | `closed` |
| `star` | `size`, `star_points` (default 5), `inner_radius` (≤1 = fraction of outer; default 0.5; >1 px) | |
| `path` | SVG `d` string in `path`; full flattening M L H V C S Q T A Z abs/rel; `closed` default true; `morph_path` + static `morph` 0..1 blends numbers | animation `path` morphs via keyframes |
| `svg` | `asset:`/`src:` SVG file rendered as shapes scaled into `size`; if no file falls back to `path`/rect | subset listed §3 |
| `text` | `text` or `spans`; see §8 | auto intrinsic size |
| `image` | `asset:`/`src:`; `size` optional (else native pixels); missing image with `style.fill`/gradient draws magenta 35% placeholder | nearest sampling |
| `sprite` | image + `frame_w`/`frame_h`; frame index = `state:` numeric string (e.g. `"2"`) if set, else if `animation:` name present or type sprite cycles `floor(t*10)`; columns inferred from image width/frame_w | ignores `sprite_states`/`transitions`/`columns` |
| `group` | container; `children` and/or `parent:` refs; `size` default 0 | children inherit transform/opacity |
| `instance` | component instance → group | see §3 |
| `mesh` | 3D primitive/inline mesh | see `references/3d.md` |
| `light` | 3D light | see `references/3d.md` |

Transform fields:

* `position: [x, y]` places the object's anchor at that point (default `[0,0]`).
* `anchor`: `top-left` (default), `top-center`/`top`, `top-right`, `center-left`/`left`,
  `center`/`middle`, `center-right`/`right`, `bottom-left`, `bottom-center`/`bottom`,
  `bottom-right`. Anchor offset = fraction of `size`.
* `pivot`: same names; defaults to **anchor**. Rotation/scale pivot around it.
  Set `pivot: center` for in-place spin of top-left-anchored shapes.
* `rotation`: degrees (or sequence `[rx, ry, rz]`; z used for 2D rendering).
* `scale`: scalar or `[sx, sy]` or `[sx, sy, sz]`; default `[1,1]`.
* `opacity`: 0..1 (clamped), multiplies down to children/layers.
* `blend_mode`: one of 14 modes (see §9), default `normal`.
* `visible`: default true.
* `parent`: id of another object in the same layer to nest under; if missing
  warns `W031` and becomes a root. `children:` list nests directly.
* Local child space origin = parent's top-left after parent's transform;
  parent position/rotation/scale/opacity apply.

Shape extra fields: `corner_radius` (px; also `radius` alias parsed as length
for radius; for `circle` `radius` overrides), `star_points`, `inner_radius`,
`sides`, `vertices: [[x,y], ...]` (local coords; resolved against size/canvas),
`closed: true`, `path`, `morph_path`, `morph`, `clip_path` (fill clip in
object local coords), `fill_rule` (accepted, ignored), `modifiers`
(accepted, ignored), `annotations`/`layer` (accepted, ignored).

Per-object `effects:` (list; required params enforced):
* `drop_shadow` / `soft_shadow`: `{dx, dy, blur, color, opacity}` — dX/dY
  offset fill under shape; `soft_shadow` draws a second 40% copy (no real
  blur); only generic vector shapes.
* `glow`: `{radius, color, intensity}` — colored stroke under shape (width
  `2*radius`); only generic vector shapes.
Other effect types in object `effects:` are parsed/validated but not drawn.
Text/image/svg objects skip per-object effects.

## 6. Styles

Allowed style keys (`STYLE_KEYS`): `fill`, `color`, `gradient`, `pattern`,
`stroke`, `stroke_width`, `dash`, `dash_offset`, `cap`, `join`,
`miter_limit`, `strokes`, `font`, `font_family`, `font_weight`,
`font_fallbacks`, `font_size`, `align`, `letter_spacing`, `line_height`,
`wrap`, `max_width`.

* `fill`: colour/token; shapes with no fill/gradient/pattern/strokes draw
  nothing. Defaults: none (unless `defaults.fill`).
* `gradient`: `{type: linear|radial, from, to, center, radius, spread,
  stops: [{offset, color}, ...]}` (allowed keys `type from to center radius
  spread stops`). Linear defaults `from [0,0]` → `to [w,0]` (explicitly set
  `from`/`to` for clarity). Radial defaults center `[w/2,h/2]`, radius
  `min(w,h)*0.75`. `spread`: `pad` (clamp, default), `repeat`, `reflect`.
  offsets are fractions (`0.5` or `"50%"`).
* `pattern`: `{type: checker|stripes, cell, period, duty, angle, color_a,
  color_b, offset}`. `checker` uses `cell` (12); `stripes` uses `period` (16),
  `duty` (0.5), `angle` degrees (25). Pattern colours default white /
  slate; pattern overrides solid fill.
* `stroke`: colour/token; `stroke_width` length (default 1). Drawn after fill.
* `dash`: array of lengths (e.g. `[10, 6]`), `dash_offset`; approximation
  via per-segment distance; caps/joins approximated (`cap`: butt/round/square,
  `join`: miter/round/bevel accepted; miter_limit ignored).
* `strokes`: list of `{color, width, join}` layered passes drawn before the
  legacy single `stroke` (bottom first).
* Text style: `font_size` (em px, default -1 → 32 at render), `color` (falls
  back to `fill` then white), `align` (`left` default, `center`, `right` —
  inside `size` width / intrinsic box), `letter_spacing` (extra px per glyph,
  default 0), `line_height` (multiplier, default 1.2; line advance =
  `font_size * line_height * 1.15`), `wrap` (bool, default false), `max_width`
  (wrap width when `wrap` has no explicit box width; the renderer uses box
  width `st.size.0` with `max_width` fallback when style.wrap), `font` /
  `font_family` / `font_weight` (TrueType font selection, see §3).

## 7. Animations

Allowed keys (`ANIM_KEYS`): `property`, `from`, `to`, `start`, `duration`,
`delay`, `easing`, `repeat`, `yoyo`, `reverse`, `composition`, `expression`,
`preset`, `amount`, `keyframes` (keyframe object keys: `time`, `value`,
`easing`).

```yaml
animations:
  - {property: x, from: 0, to: 100, start: 0s, duration: 1s, delay: 0s,
     easing: ease-out, repeat: 1, yoyo: false, reverse: false, composition: replace}
  - {property: fill, from: "#ff0000", to: "#00ff00", start: 0s, duration: 1s}
  - property: rotation
    start: 0s
    duration: 3s
    repeat: infinite
    yoyo: true
    keyframes:
      - {time: 0s, value: -10, easing: ease-out}
      - {time: 1.5s, value: 10}
  - {property: y, start: 0s, duration: 4s, expression: "180 + 60*sin(time*2)"}
  - {preset: fade-in, start: 0s, duration: 0.5s}
```

* Properties: `x`, `y`, `position` (v2), `width`, `height`, `size` (v2),
  `scale` (v2), `scale.x`, `scale.y`, `rotation`, `rotation.x/y/z`,
  `rotation_deg`, `opacity` (alias `alpha`), `stroke_width`, `fill`, `color`,
  `stroke`, `anchor` (v2), `path` (keyframes/from-to). 3D objects/groups also
  `position.x/y/z`, `rotation.x/y/z`, `scale.x/y/z`.
* Tween: `from` default = current/base property value; `to` default = from
  (so supply `to`). `easing` default `linear`.
* `start`: seconds (time offset). `delay` added. Before start, holds `from`
  (tween); after end holds `to`. `duration <= 0` ≈ instant.
* `repeat`: count (default 1), `infinite` = -1. `yoyo` flips odd loops.
  `reverse` flips every progress. `iteration` env = loop index.
* `keyframes`: `time` relative to `start + delay`; each keyframe's `easing`
  drives the span from it to the next (last easing ignored); first value
  held before, last after. v2 values accept `[x,y]`/`{x,y}`; colours accept
  hex/tokens; `path` interpolates numbers when counts match.
* `composition`: `replace` (default), `add`, `multiply` (scalar/position;
  `multiply` divides by `from` when nonzero).
* Presets: `fade-in fade-out slide-in-left slide-in-right slide-in-up
  slide-in-down pop-in pulse spin bounce-in shake`.
  Defaults: slide/bounce `amount=120`, pulse peak `1.15`, spin `360` deg,
  shake `16` px. Presets ignore `property` (synthetic tween against base
  state). `slide-in-up` starts at `base.y + amount`; `slide-in-down` starts
  at `base.y - amount`; `bounce-in` rises from `base.y - amount` with
  ease-out-bounce; `pop-in` scale from 0 with ease-out-back; `shake` x
  oscillation `(p*40).sin()*(1-p)*magnitude`.
* Keys not listed → `E001`; missing required params in effect → `E090`.

## 8. Text details

```yaml
- id: title
  type: text
  text: "HELLO"                    # or spans:
  spans:
    - {text: "BLOOD ", font_size: 20, color: "$coral"}
    - {text: "ENGINE", font_size: 20, color: "$gold"}
  position: [320, 180]
  anchor: center
  style: {font_size: 28, color: "#f8fafc", align: center, letter_spacing: 2,
          line_height: 1.2, wrap: false, max_width: 600}
  text_reveal: {mode: characters, start: 0.4s, duration: 1.6s}
  text_path: "M 0 0 L 300 0"        # optional curved text
  text_path_offset: 0
```

* Native TrueType rendering (embedded MIT Hack Regular/Bold default + user
  `.ttf` fonts). UTF-8 codepoints (Latin-1, punctuation, arrows, etc.) render
  from the active font; missing glyphs fall back to Hack.
* Default `font_size` 32 if style.font_size < 0 (em size in px).
* Advance per codepoint = real `hmtx` advance × `font_size/upem` + optional
  `kern` + `letter_spacing`. Line height = `font_size * line_height * 1.15`.
* No `size:` → intrinsic box computed at compile: max line width ×
  line count × line height (so anchor center/right work, and align works
  within intrinsic max width). Empty text → size 0×0.
* With `size: [w,h]`: box width `w`; `align: center/right` offsets each line
  within `w` (`max(0, ...)`); `wrap: true` breaks words at `w` (or `max_width`
  if `size` absent? renderer uses `st.size.0`). Height isn't clipped.
* `text_reveal`: `mode` `characters` (default), `words`, `lines`; `start`,
  `duration` seconds. Characters reveal floor(p * total_chars); words reveal
  whole words; lines reveal whole lines. `p` clamps 0..1 (before start hidden
  unless duration 0 and t >= start).
* `text_path`: glyphs placed along flattened path at per-glyph advance
  intervals from `text_path_offset`; path point is the baseline, axis-aligned.
* Colours per span override base colour. `alpha` from object opacity multiplies.

## 9. Effects

Composition `effects:` list entries: `{type, ...params, animate: {param:
[{time, value}, ...]}}`. Required params must exist statically or in
`animate` (`E090`); unknown type warns `W090` (skipped). `animate` track
points interpolate linearly over absolute time (seconds; before first point
holds first, after last holds last).

Supported at composition level:

| type | required params | optional / behavior |
| --- | --- | --- |
| `gaussian_blur` | `radius` | two box-blur passes (`r`, `r*0.6`), O(n) prefix sums |
| `glow` | `radius`, `color`, `intensity` | blur current frame, tint by color & intensity (0..2 clamped) additive |
| `vignette` | `amount`, `radius`, `softness` | radial darkening LUT; `amount` 0..1 |
| `grain` | `amount`, `seed` | deterministic tile noise, amount ~0.02 |
| `pixelate` | `block_size` | integer block px |
| `exposure` | `stops` | multiply by 2^stops |
| `contrast` | `amount`, `pivot` | pivot 0..1 (×255), amount multiplier |
| `hue_saturation` | `hue_degrees`, `saturation`, `brightness` | saturation/brightness multipliers |
| `chromatic_aberration` | `amount`, `angle_degrees` | integer px shift |
| `wave_distortion` | `amplitude`, `wavelength`, `phase`, `horizontal` | `horizontal` 1 = x shift by y, 0 = y shift by x |

Parsed/validated but **not applied** at composition scope: `motion_blur`
(`angle_degrees`, `distance`, `samples`), `drop_shadow`/`inner_shadow`/
`soft_shadow` (`dx`, `dy`, `blur`, `color`, `opacity`), `rim_light`
(`angle_degrees`, `width`, `color`, `intensity`), `displacement_map`
(`amount`, `seed`), `directional_fade` (`angle_degrees`, `span`, `color`).
(Per-object shadow/glow are separate — see §5.)

Blend modes: `normal multiply screen overlay darken lighten add subtract
difference exclusion hard-light soft-light color-dodge color-burn`.

## 10. Camera

Allowed camera keys (`CAMERA_KEYS`): `projection`, `zoom`, `target`,
`center`, `position`, `rotation`, `fov`, `near`, `far`, `sky`, `sky_density`,
`sky_seed`, `sky_nebula`, `bloom`, `bloom_threshold`, `bloom_radius`,
`exposure`, `ssaa`, `animate`.

2D (`projection` omitted or `2d`): `zoom` (default 1, must be > 0 or
`E111`), `target` (default canvas center; alias `center`), `position` pan
offset px (scene shifts opposite camera motion), `rotation` degrees roll.
View matrix: translate(target) · rotate(rot) · scale(zoom) ·
translate(-target - position). Camera applies to composition and composition
clips in timelines. Animations in `camera.animate`: `camera.zoom`,
`camera.fov`, `camera.position(.x/.y/.z)`, `camera.target(.x/.y/.z)`,
`camera.rotation(.x/.y/.z)`.

3D (`projection: perspective`): see `references/3d.md`. `ssaa` accepted,
ignored (1× render).

## 11. Timelines

Allowed (`TIMELINE_KEYS`): `id`, `name`, `timebase`, `fps`, `duration`,
`range`, `work_area`, `loop_mode`, `reverse`, `background`, `markers`,
`events`, `tracks`.
Track (`TRACK_KEYS`): `id`, `name`, `order`, `visible`, `muted`, `locked`,
`opacity`, `blend_mode`, `clips`, `layer`.
Clip (`CLIP_KEYS`): `id`, `name`, `composition`, `layer`, `timeline`, `asset`,
`color`, `start`, `duration`, `end`, `offset`, `in_point`, `out_point`,
`trim_start`, `trim_end`, `speed`, `time_scale`, `reverse`, `loop_mode`,
`loop_count`, `freeze_frame`, `freeze_ranges`, `time_remap`, `order`,
`visible`, `opacity`, `blend_mode`.

* Clip source resolution order in code: `composition` sets kind
  composition; `timeline` overrides; `asset` overrides; `color` overrides
  (solid fill frame).
* `start` default 0; `duration` default 0 then inferred from `end - start`
  if `end > start`; timeline `duration` inferred from max clip end if <=0.
* `work_area` `{start, end}` or `range` `{start, end}`; if end <= start uses
  timeline duration. `render --timeline` renders `[work_start, work_end)` at
  fps (`round((end-start)*fps)` frames, min 1).
* Source time: relative `lt = t - start`; if `lt < 0` no draw; if
  `loop_mode: loop` local = lt % duration (stops after `loop_count` cycles if
  > 0); `ping_pong` mirrors; `hold` clamps at end; otherwise `lt > duration`
  stops. Then `src = offset + local*speed`; `reverse` uses
  `offset + (duration-local)*speed`; `freeze_frame >= 0` overrides src time.
* `composition` clip may set `layer:` to render only that layer id.
* Nested `timeline:` clips render recursively at local time.
* `asset:` clip draws image full-canvas; `color:` fills frame (fill_all).
* Clip `order`/`visible`/`opacity`/`blend_mode` and track `order` are
  accepted; clips are flattened in declaration order (tracks order not
  independently sorted in renderer). `trim_*`/`out_point`/`freeze_ranges`/
  `time_remap` accepted, ignored.
* If output frame size differs from clip composition canvas, composite
  nearest-neighbour resizes to fit (composite_resize).
* Lint warnings: `clip_overlap` (any two overlapping clips, even across
  tracks), `zero_length_clip`, `zero_duration_timeline`,
  `missing_clip_composition` (error).

## 12. Expressions

Deterministic script evaluated per frame.

Variables: `time`, `t`, `duration`, `progress`, `fps`, `frame`, `iteration`,
`value`.
Syntax: numbers (incl. `1e-3`), `pi`, `tau`, `e`; unary `+ - !`; binary
`+ - * / % ^` comparisons `== != < <= > >=`, `&& ||`, ternary `?:`;
`let name = expr;` in blocks `{ ... }` (block value last expr);
`if cond { a } else { b }` / `else if`; `fn name(a, b) = expr;` top-level
(recursion depth 64 + step budget; error falls back).
Builtins: `sin cos tan asin acos atan atan2 abs sign floor ceil round trunc
fract sqrt hypot dist exp exp2 log log10 log2 deg rad min max pow clamp
clamp01 lerp remap step smoothstep ease_in ease_out ease_in_out mod wrap
pingpong noise noise2 fbm hash hash2 rand random`. `min`/`max` accept 2+
args. `dist(x1,y1,x2,y2)` if 4 args else `hypot(a,b)`. `remap(v,a,b,c,d)`.
`step(edge,x)` or `step(edge,x,value?)` (code: if 3 args compares c>=a).
`noise(x)`/`noise2(x,y)` value noise; `fbm(x,y,octaves?)`; `hash(x)`,
`hash2(x,y)`, `rand(seed)` in [0,1).
Limits: scalar result; applied to scalar properties. For `position` expr
only x changes; for `fill`/`color`/`stroke` expr sets **opacity**; `path`
expr returns unchanged base (use keyframe path); `size`/`scale` v2 expr sets
both via scalar x; `scale` scalar sets both.

## 13. Easings

| name | curve |
| --- | --- |
| `linear` (default) | x |
| `ease-in` / `ease-out` / `ease-in-out` | quadratic |
| `ease-in-cubic` / `ease-out-cubic` / `ease-in-out-cubic` | cubic |
| `ease-out-back` | overshoot back |
| `bounce-out` | bounce out |
| `smoothstep`, `hermite`, `catmull-rom` | smoothstep approximation |
| `spring`, `damped-oscillation` | `1 - exp(-5x)*cos(12x)` |
| `step-start` | 0 at x=0 else 1 |
| `step-end`, `discrete`, `hold`, `constant` | 0 until x>=1 then 1 |
| `cubic-bezier(x1,y1,x2,y2)` | bisection solve, 40 iters |
| `step(n)` / `step(n, start)` | floor steps, start mode shifts +1/n |
| anything unrecognized | silently `linear` |

## 14. Diagnostics

| code | severity | meaning |
| --- | --- | --- |
| `E000` | error | unreadable project/include, YAML parse failure |
| `E001` | error | unknown key (strict validation) |
| `E002` | error | schema not `motionblood/v1` |
| `E003` | error | `project.name` missing/empty |
| `E004` | error | width/height <= 0 or no compositions |
| `E005` | error | composition `file:` but no layers loaded |
| `E006` | error | composition has no layers/objects |
| `E007` | error | composition missing `id` |
| `E008` | error | duplicate composition id |
| `E009` | error | `default_composition` id not found |
| `E010` | error | `default_timeline` id not found |
| `E030` | error | instance references unknown component |
| `E032` | error | instance missing required component prop |
| `E090` | error | effect missing required parameter |
| `E091` | error | effect entry without `type` |
| `E110` | error | unknown `${variable}` |
| `E111` | error | camera zoom <= 0 |
| `W001` | warning | unknown key (permissive) |
| `W031` | warning | object `parent:` id not found → treated as root |
| `W090` | warning | unknown effect type (skipped) |
| `MB114` | warning | unsupported mesh primitive or missing mesh/light block |
| `MB201` | warning | characters/physics/audio_react ignored |
| `MB301` | error (CLI) | verb/flag not implemented (preview/catalog/add/keyframes/--batch) |

Lint JSON entries `{severity, code, message}` with codes: `missing_asset`
(error), `missing_clip_composition` (error), `sweep_static`, `empty_scene`,
`object_offscreen`, `text_overflow`, `clip_overlap`, `zero_length_clip`,
`zero_duration_timeline` (warnings).

## 15. CLI flags

`check/info/assets/frame/render/snapshot/lint/doctor/docs`; flags:
`--var k=v` (repeatable; also `--var=k=v`), `--strict`, `--permissive`,
`--json` (lint), `--time`, `--output`, `--composition`, `--timeline`,
`--at`, `--range`, `--samples`, `--format`, `--mp4`, `--audio FILE`,
`--quality`/`--speed` (accepted, ignored), `--batch` (MB301). Unknown `-`
option → error.
