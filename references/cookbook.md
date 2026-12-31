# MotionBlood cookbook (recipes rendered with the v1.0.0 engine)

Every recipe is a complete or drop-in `video.yaml` fragment valid under
`schema: motionblood/v1` strict validation. Run
`motionblood check <project>` and `motionblood lint <project>` on your
assembled file, then `snapshot` / `render`.

Remember: shapes without `size` default to 160×100; `position` places the
`anchor`; text uses native TrueType rendering (embedded MIT Hack default or user `.ttf` fonts; `font_size` is em px,
advance = `font_size + letter_spacing`).

---

## 1. Title card (gradient background, centered text, fade/slide)

```yaml
schema: motionblood/v1
project:
  name: "Title Card"
  settings:
    width: 1280
    height: 720
    fps: 30
    duration: 4s
    background: "#0b1020"
    color:
      palette:
        ink: "#f8fafc"
        sky: "#38bdf8"
compositions:
  - id: main
    effects:
      - {type: vignette, amount: 0.32, radius: 0.55, softness: 0.45}
    layers:
      - id: bg
        objects:
          - id: wash
            type: rect
            position: [0, 0]
            size: [1280, 720]
            style:
              gradient:
                type: linear
                from: [0, 0]
                to: [1280, 720]
                stops:
                  - {offset: 0.0, color: "#0b1020"}
                  - {offset: 1.0, color: "#1e293b"}
      - id: text
        objects:
          - id: title
            type: text
            text: "MOTION IN BLOOD"
            anchor: center
            position: [640, 340]
            style:
              font_size: 60
              color: "$ink"
              align: center
              letter_spacing: 4
            animations:
              - {preset: slide-in-up, start: 0.2s, duration: 0.8s, amount: 60, easing: ease-out}
              - {property: opacity, from: 0, to: 1, start: 0.2s, duration: 0.5s, easing: ease-out}
          - id: rule
            type: rect
            anchor: center
            position: [640, 415]
            size: [0, 4]
            style: {fill: "$sky"}
            animations:
              - {property: width, from: 0, to: 360, start: 0.6s, duration: 0.9s, easing: ease-out-cubic}
```

Note: keep `color: {palette: {...}}` to colour tokens only — unknown keys
inside settings are rejected under strict validation (`E001`).

---

## 2. Kinetic typography (spans + word/line reveal + curved text)

```yaml
schema: motionblood/v1
project:
  name: "Kinetic Type"
  settings: {width: 1280, height: 720, fps: 30, duration: 5s, background: "#0b1020"}
compositions:
  - id: main
    layers:
      - id: content
        objects:
          - id: kicker
            type: text
            text: "BLOOD ENGINE"
            position: [80, 120]
            style: {font_size: 22, color: "#38bdf8", letter_spacing: 6}
            text_reveal: {mode: characters, start: 0.1s, duration: 0.8s}
          - id: headline
            type: text
            position: [80, 190]
            spans:
              - {text: "MOTION", font_size: 84, color: "#f8fafc"}
              - {text: "BOOOD", font_size: 84, color: "#fb7185"}
            text_reveal: {mode: words, start: 0.5s, duration: 1.2s}
            style: {letter_spacing: 2}
          - id: paragraph
            type: text
            position: [80, 340]
            size: [520, 0]
            text: "Declarative YAML renders deterministic frames with no browser and no GPU."
            style:
              font_size: 22
              color: "#cbd5e1"
              align: left
              line_height: 1.35
              wrap: true
            animations:
              - {preset: fade-in, start: 1.4s, duration: 0.6s}
          - id: curved
            type: text
            position: [80, 560]
            text: "CURVED TEXT ON A PATH"
            text_path: "M 0 0 Q 260 -80 520 0"
            text_path_offset: 0
            style: {font_size: 26, color: "#fbbf24", letter_spacing: 2}
```

`text_reveal.mode` supports `characters` (default), `words`, `lines`.
`size: [520, 0]` gives a wrap box width; height is ignored for layout.

---

## 3. Glow orb, particles and screen blending

```yaml
schema: motionblood/v1
project:
  name: "Particles"
  settings: {width: 1280, height: 720, fps: 30, duration: 6s, background: "#050816"}
compositions:
  - id: main
    effects:
      - {type: vignette, amount: 0.35, radius: 0.45, softness: 0.5}
      - {type: grain, amount: 0.02, seed: 11}
    layers:
      - id: back
        objects:
          - id: orb
            type: circle
            anchor: center
            position: [640, 360]
            size: [320, 320]
            style:
              gradient:
                type: radial
                center: ["50%", "50%"]
                radius: "50%"
                stops:
                  - {offset: 0.0, color: "rgba(56,189,248,0.85)"}
                  - {offset: 0.55, color: "rgba(56,189,248,0.25)"}
                  - {offset: 1.0, color: "rgba(56,189,248,0.0)"}
            blend_mode: screen
            animations:
              - {preset: pulse, start: 0s, duration: 2s, amount: 1.12, yoyo: true, repeat: infinite}
      - id: particles
        objects:
          - id: p0
            type: circle
            anchor: center
            position: [640, 360]
            size: [10, 10]
            style: {fill: "#fbbf24"}
            animations:
              - property: x
                start: 0s
                duration: 6s
                expression: "640 + 260*cos(time*0.9 + 0) + 40*noise(time*1.3)"
              - property: y
                start: 0s
                duration: 6s
                expression: "360 + 160*sin(time*1.1 + 0) + 30*noise(time*1.7 + 3)"
              - property: opacity
                start: 0s
                duration: 6s
                expression: "0.55 + 0.45*sin(time*3 + 0)"
```

Make several particles with different phase constants and `hash(i)` /
`noise2` for variety; `blend_mode: screen` adds light; radial gradients
with transparent outer stops fake soft glow without an effect budget.

---

## 4. Path morph + spinning star/polygon

```yaml
schema: motionblood/v1
project:
  name: "Morph"
  settings: {width: 960, height: 540, fps: 30, duration: 4s, background: "#0f172a"}
compositions:
  - id: main
    layers:
      - id: shapes
        objects:
          - id: blob
            type: path
            position: [430, 220]
            path: "M 0 40 L 30 0 L 60 40 L 30 80 Z"
            style: {fill: "#a78bfa", stroke: "#ede9fe", stroke_width: 2}
            animations:
              - property: path
                start: 0s
                duration: 2s
                easing: ease-in-out
                yoyo: true
                repeat: infinite
                keyframes:
                  - {time: 0s, value: "M 0 40 L 30 0 L 60 40 L 30 80 Z", easing: ease-in-out}
                  - {time: 1.5s, value: "M 30 0 L 90 30 L 60 90 L 0 60 Z"}
          - id: spin_star
            type: star
            anchor: center
            pivot: center
            position: [720, 270]
            size: [140, 140]
            star_points: 6
            inner_radius: 0.45
            style: {fill: "#fbbf24", stroke: "#78350f", stroke_width: 3}
            animations:
              - {preset: spin, start: 0s, duration: 4s, amount: 360, repeat: infinite}
          - id: hex
            type: polygon
            sides: 6
            anchor: center
            position: [160, 270]
            size: [120, 120]
            style:
              pattern: {type: checker, cell: 12, color_a: "#38bdf8", color_b: "#0ea5e9"}
              stroke: "#e0f2fe"
              stroke_width: 3
            animations:
              - {property: rotation, from: 0, to: 180, start: 0s, duration: 4s, easing: ease-in-out, yoyo: true, repeat: infinite}
```

Path morph keyframes need the same number of numeric values in both path
strings (`lerp_path_str` interpolates numbers when counts match). For static
blending use `morph_path:` + `morph: 0.0..1.0`.

---

## 5. Timeline film with work area

```yaml
schema: motionblood/v1
default_timeline: film
project:
  name: "Film"
  settings: {width: 1280, height: 720, fps: 30, duration: 10s, background: "#0b1020"}
compositions:
  - id: intro
    duration: 3s
    layers:
      - id: stage
        objects:
          - {id: t, type: text, text: "INTRO", anchor: center, position: [640, 360],
             style: {font_size: 72, color: "#f8fafc", align: center},
             animations: [{preset: pop-in, start: 0.2s, duration: 0.7s, easing: ease-out}]}
  - id: body
    duration: 4s
    layers:
      - id: stage
        objects:
          - {id: bar, type: rounded-rect, position: [240, 330], size: [800, 60], corner_radius: 30,
             style: {gradient: {type: linear, from: [0, 0], to: [800, 0],
                     stops: [{offset: 0.0, color: "#38bdf8"}, {offset: 1.0, color: "#fb7185"}]}},
             animations: [{property: x, from: 100, to: 240, start: 0s, duration: 1s, easing: ease-out}]}
  - id: outro
    duration: 3s
    layers:
      - id: stage
        objects:
          - {id: t, type: text, text: "OUTRO", anchor: center, position: [640, 360],
             style: {font_size: 72, color: "#f8fafc", align: center},
             animations: [{preset: fade-in, start: 0.2s, duration: 0.6s}]}
timelines:
  - id: film
    duration: 10s
    work_area: {start: 0s, end: 10s}
    tracks:
      - id: picture
        clips:
          - {id: c1, composition: intro, start: 0s, duration: 3s}
          - {id: c2, composition: body, start: 3s, duration: 4s, loop_mode: ping_pong, speed: 1.0}
          - {id: c3, composition: outro, start: 7s, duration: 3s}
```

Render with `motionblood render film.yaml --timeline film --output out --format ppm --mp4`.
Without `--timeline`, `default_timeline` is used when no `--composition` is
given. `work_area` restricts rendered times; `render --timeline` writes frames
starting at 0 for the work-area duration.

---

## 6. Components + variables + shell variants

```yaml
schema: motionblood/v1
variables:
  title: "LAUNCH"
  accent: "#38bdf8"
project:
  name: "Cards"
  settings: {width: 1280, height: 720, fps: 30, duration: 3s, background: "#0f172a"}
components:
  stat_card:
    params:
      label: {default: "USERS", required: true}
      value: {default: "0", required: false}
      tint: {default: "#38bdf8", required: false}
    objects:
      - {id: bg, type: rounded-rect, size: [320, 180], corner_radius: 20,
         style: {fill: "#111827", stroke: "{{tint}}", stroke_width: 2}}
      - {id: pill, type: rounded-rect, position: [20, 20], size: [10, 140], corner_radius: 5,
         style: {fill: "{{tint}}"}}
      - {id: lbl, type: text, text: "{{label}}", position: [50, 34],
         style: {font_size: 20, color: "#94a3b8", letter_spacing: 2}}
      - {id: val, type: text, text: "{{value}}", position: [50, 74],
         style: {font_size: 56, color: "#f8fafc"}}
compositions:
  - id: main
    layers:
      - id: content
        objects:
          - {id: title, type: text, text: "${title}", position: [80, 80],
             style: {font_size: 56, color: "#f8fafc", letter_spacing: 3},
             animations: [{preset: slide-in-up, start: 0.1s, duration: 0.6s, amount: 30}]}
          - {id: card, type: instance, component: stat_card, position: [80, 200],
             props: {label: "VIEWS", value: "12.4K", tint: "${accent}"}}
```

Render variants without `--batch` (MB301):

```bash
for row in "LAUNCH|#38bdf8" "BETA|#fb7185"; do
  title="${row%%|*}"; accent="${row##*|}"
  motionblood render video.yaml --var "title=$title" --var "accent=$accent" \
    --output "renders/$title" --format ppm --mp4
done
```

Required params missing on an instance → `E032`; unknown component → `E030`.

---

## 7. 2D camera zoom/pan/roll

```yaml
schema: motionblood/v1
project:
  name: "Camera"
  settings: {width: 1280, height: 720, fps: 30, duration: 6s, background: "#0b1020"}
compositions:
  - id: main
    camera:
      zoom: 1.0
      target: [640, 360]
      position: [0, 0]
      rotation: 0
      animate:
        - {property: camera.zoom, from: 1.0, to: 1.25, start: 0s, duration: 6s, easing: ease-in-out}
        - {property: camera.position.x, from: 0, to: 80, start: 0s, duration: 6s, easing: ease-in-out}
        - {property: camera.rotation.z, from: -2, to: 2, start: 0s, duration: 6s, easing: ease-in-out, yoyo: true, repeat: infinite}
    layers:
      - id: content
        objects:
          - {id: card, type: rounded-rect, position: [440, 260], size: [400, 200], corner_radius: 24,
             style: {fill: "#1e293b", stroke: "#38bdf8", stroke_width: 3}}
          - {id: dot, type: circle, anchor: center, position: [640, 360], size: [40, 40], style: {fill: "#fb7185"}}
```

Camera target is the canvas point held fixed; camera position pans the scene
opposite the direction; rotation rolls around target. `camera.zoom <= 0` is
`E111`. Animations allowed inside `camera.animate` only.

---

## 8. Composition effects stack (animated blur, chromatic, wave)

```yaml
schema: motionblood/v1
project:
  name: "FX"
  settings: {width: 960, height: 540, fps: 30, duration: 4s, background: "#0b1020"}
compositions:
  - id: main
    effects:
      - {type: hue_saturation, hue_degrees: 0, saturation: 1.0, brightness: 1.0}
      - type: gaussian_blur
        radius: 0
        animate:
          radius:
            - {time: 0.0, value: 0.0}
            - {time: 1.0, value: 6.0}
            - {time: 2.0, value: 0.0}
      - {type: chromatic_aberration, amount: 2.0, angle_degrees: 0}
      - {type: wave_distortion, amplitude: 6.0, wavelength: 80.0, phase: 0.0, horizontal: 1}
      - {type: vignette, amount: 0.35, radius: 0.5, softness: 0.5}
      - {type: grain, amount: 0.03, seed: 4}
    layers:
      - id: content
        objects:
          - {id: title, type: text, text: "EFFECTS", anchor: center, position: [480, 270],
             style: {font_size: 96, color: "#f8fafc", align: center, letter_spacing: 4},
             animations: [{property: scale, from: 0.8, to: 1.0, start: 0s, duration: 1.2s, easing: ease-out-back}]}
```

Every required param must be present (`E090`). Effects run in list order on
the composed frame. `animate:` points use absolute seconds and linear
interpolation. Effects that are validated but skipped at composition scope:
`motion_blur`, `drop_shadow`, `inner_shadow`, `soft_shadow`, `rim_light`,
`displacement_map`, `directional_fade` — use per-object `effects:` for
shadow/glow on vector shapes instead.

---

## 9. Image, SVG and sprite assets

```
project/
  video.yaml
  assets/
    tile.png
    emblem.svg
    sheet.png      # e.g. 4 columns × 1 row of 32×32 frames = 128×32
```

```yaml
schema: motionblood/v1
project:
  name: "Assets"
  settings: {width: 960, height: 540, fps: 30, duration: 3s, background: "#0b1020"}
assets:
  tile: {type: image, src: "assets/tile.png", preload: true}
  emblem: {type: svg, src: "assets/emblem.svg"}
  sheet: {type: image, src: "assets/sheet.png"}
compositions:
  - id: main
    layers:
      - id: content
        objects:
          - {id: photo, type: image, asset: tile, position: [80, 80], size: [160, 160], style: {fill: "#111827"}}
          - {id: icon, type: svg, asset: emblem, position: [300, 80], size: [120, 120]}
          - {id: anim, type: sprite, asset: sheet, position: [500, 80], frame_w: 32, frame_h: 32,
             size: [128, 128], animation: "run"}
```

Create `assets/tile.png`, `assets/emblem.svg`, `assets/sheet.png` (or adjust
paths) before running this recipe. Direct `src:` also works on objects. Missing image file draws a magenta
placeholder only when `style.fill`/gradient is present; `lint` emits
`missing_asset` error for missing declared assets. Images are nearest
neighbour sampled; SVG supports `<path> <rect> <circle> <ellipse> <polygon>
<polyline> <line>` and basic fill/stroke attrs. Sprite frames: `state: "2"`
pins a frame; otherwise `animation:` cycles `floor(t * 10) % columns`.

---

## 10. Native 3D orrery (minimal)

```yaml
schema: motionblood/v1
project:
  name: "3D Orbit"
  settings: {width: 960, height: 540, fps: 30, duration: 6s, background: "#050914"}
compositions:
  - id: orbit
    duration: 6s
    background: "#050914"
    camera:
      projection: perspective
      fov: 42
      position: [0, 34, 120]
      target: [0, 0, 0]
      sky: space
      sky_seed: 7
      sky_nebula: 0.2
      bloom: 0.85
      exposure: 1.05
    layers:
      - id: space
        objects:
          - {id: key, type: light, position: [0, 0, 0], light: {kind: point, color: "#fff0d2", intensity: 2.6}}
          - {id: amb, type: light, position: [0, 0, 0], light: {kind: ambient, color: "#1e293b", intensity: 0.35}}
          - id: sun
            type: mesh
            position: [0, 0, 0]
            mesh:
              primitive: sphere
              radius: 13
              material: {pattern: sun, color: "#ffb703", color2: "#fb8500", color3: "#fff3c4", emissive_strength: 1.8}
          - id: pivot
            type: group
            animations:
              - {property: rotation.y, from: 0, to: 360, start: 0s, duration: 6s, easing: linear, repeat: infinite}
            children:
              - id: earth
                type: mesh
                position: [38, 2, 0]
                mesh:
                  primitive: sphere
                  radius: 6.5
                  material: {pattern: earth, color: "#1d4ed8", color2: "#16a34a", color3: "#f8fafc",
                             atmosphere: "#7dd3fc", atmosphere_strength: 0.8}
```

Full details, primitives, materials, lights, sky/bloom, limits:
`references/3d.md`.

---

## 11. Timeline clip timing tricks (loop / ping-pong / freeze / hold)

```yaml
timelines:
  - id: montage
    duration: 8s
    work_area: {start: 0s, end: 8s}
    tracks:
      - id: main
        clips:
          - {id: bgloop, composition: bg, start: 0s, duration: 2s, loop_mode: loop}
          - {id: ping, composition: pulse, start: 0s, duration: 4s, loop_mode: ping_pong, speed: 0.8}
          - {id: hold, composition: title, start: 4s, duration: 1.5s, loop_mode: hold}
          - {id: frozen, composition: title, start: 5.5s, duration: 2.5s, freeze_frame: 0.5s}
          - {id: solid, color: "#38bdf8", start: 8s, duration: 1s}
```

For `loop`, add `loop_count: N` to stop after N cycles. `offset`/`in_point`
shifts the composition time read at clip start; `reverse: true` plays source
backwards; `speed` / `time_scale` scales source time. Nested `timeline:`
clips nest timelines. `asset:` clips draw an image full-frame.

---

## 12. Text wrapping inside a card

```yaml
- id: card_text
  type: text
  position: [120, 160]
  size: [300, 0]
  text: "MotionBlood renders declarative YAML with a fast CPU renderer."
  style:
    font_size: 22
    color: "#cbd5e1"
    line_height: 1.35
    wrap: true
    align: left
```

With an explicit `size` width, `wrap: true` breaks at word boundaries using
advance `font_size + letter_spacing`; `align: center/right` offsets each line
inside that box. Without `size`, text gets a measured intrinsic box so
`anchor: center` centers it. `lint` warns `text_overflow` when text exceeds a
box width or `style.max_width` without wrap.

---

## 13. QA loop recipes

```bash
motionblood check  video.yaml
motionblood info   video.yaml
motionblood assets video.yaml
motionblood lint   video.yaml --json
motionblood snapshot video.yaml --at "0.5s,2s,4s" --output /tmp/snaps --format jpg
motionblood frame  video.yaml --time 2s --composition main --output /tmp/f.png
motionblood render video.yaml --output out --format ppm --mp4
```

Per-var check/render:

```bash
motionblood check video.yaml --var title="A" --var accent="#fb7185"
```

Measure frames when you cannot view them — see the Python snippet in
`SKILL.md` §3.7.
