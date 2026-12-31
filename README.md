<div align="center">

# Motionblood Video — AI Agent Skill

**Teach any AI coding agent to write, validate and render [MotionBlood](https://github.com/sabine33/MotionBlood) videos from declarative YAML.**

[![Sync](https://github.com/sabine33/motionblood-video/actions/workflows/sync-skill.yml/badge.svg)](https://github.com/sabine33/motionblood-video/actions/workflows/sync-skill.yml)
[![Validate](https://github.com/sabine33/motionblood-video/actions/workflows/validate.yml/badge.svg)](https://github.com/sabine33/motionblood-video/actions/workflows/validate.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-ff2442.svg)](LICENSE)

*Turn version-controlled YAML specs into deterministic MP4s at native Blood speed.*

▶ **[Watch the 30-second MotionBlood intro film](https://github.com/sabine33/MotionBlood/raw/main/examples/intro/intro.mp4)**

</div>

## What this repo is

`motionblood-video` is the installable **Agent Skill** for
[MotionBlood](https://github.com/sabine33/MotionBlood) — the declarative
YAML video-as-code engine written in Blood (`schema: motionblood/v1`).

It is a **mirror** of [`MotionBlood/skills/motionblood-video`](https://github.com/sabine33/MotionBlood/tree/main/skills/motionblood-video).
A CI workflow in this repository automatically syncs `SKILL.md` and
`references/` from MotionBlood every 15 minutes, on manual dispatch, and on
repository dispatch (`skill-updated`). Do not edit synced files here directly —
open a pull request against MotionBlood instead.

## Install

### Any Agent Skills harness (OpenCode, Claude Code, Codex, Cursor, Gemini CLI)

```bash
npx skills add sabine33/motionblood-video
```

Or clone straight into your agent's skills directory:

```bash
# OpenCode / Agent Skills
git clone https://github.com/sabine33/motionblood-video.git ~/.agents/skills/motionblood-video

# Claude Code
git clone https://github.com/sabine33/motionblood-video.git ~/.claude/skills/motionblood-video
```

Or run the tiny installer:

```bash
curl -fsSL https://raw.githubusercontent.com/sabine33/motionblood-video/main/install.sh | sh
```

The installer copies the skill into `~/.agents/skills/motionblood-video` and,
when `~/.claude/skills` exists, also into `~/.claude/skills/motionblood-video`.

### Plugin marketplace

The repo ships `.claude-plugin/plugin.json` and
`.claude-plugin/marketplace.json` so Claude Code-compatible harnesses can add
it as a plugin/marketplace source.

## What the agent learns

| File | Contents |
| --- | --- |
| [`SKILL.md`](SKILL.md) | plan-first workflow, `motionblood` CLI contract, coordinate rules, animation/effects/3D rules, verification loop |
| [`references/cheatsheet.md`](references/cheatsheet.md) | complete supported schema (`motionblood/v1`), allowed keys, defaults, diagnostics |
| [`references/cookbook.md`](references/cookbook.md) | tested recipes: title cards, kinetic type, particles, path morph, timelines, components, 3D |
| [`references/troubleshooting.md`](references/troubleshooting.md) | diagnostic codes, lint findings, blank-frame debugging |
| [`references/3d.md`](references/3d.md) | native 3D camera, mesh primitives, procedural materials, lights, sky, bloom |
| [`references/full-schema-example.yaml`](references/full-schema-example.yaml) | strict-valid sample project |

The skill teaches an agent to:

1. Plan a scene/timeline in words before writing YAML.
2. Write a complete `video.yaml` (`schema: motionblood/v1`) in one pass.
3. Validate with `motionblood check` + `motionblood lint`.
4. Review one `snapshot`, then render deterministic frames/MP4 with `motionblood render --mp4`.
5. Debug with the full diagnostic table (`E001`, `E002`, `E030`, `E032`, `E090`, `E110`, `E111`, `MB114`, `MB201`, `MB301`).

## Requirements

The agent needs the `motionblood` binary built from
[MotionBlood](https://github.com/sabine33/MotionBlood):

```bash
curl -fsSLO https://github.com/anomalyco/blood/raw/HEAD/tools/install/install.sh && sh install.sh --version 0.0.25
git clone https://github.com/sabine33/MotionBlood.git
cd MotionBlood && blood pkg fetch && blood build -o motionblood
```

`ffmpeg` on `PATH` enables `--mp4` encoding.

## Auto-sync CI/CD

- **`sync-skill.yml`** — runs on a 15-minute schedule, `workflow_dispatch`, and
  `repository_dispatch` (`skill-updated`). It checks out
  `sabine33/MotionBlood@main`, copies `skills/motionblood-video/SKILL.md` and
  `references/` into the repo root, and commits/pushes only when content
  changed.
- **`validate.yml`** — checks SKILL.md frontmatter, reference files, the
  full-schema YAML sample and internal links on every push/PR.
- **Instant sync (optional):** add a `SKILL_SYNC_TOKEN` repository secret (a
  fine-grained PAT with `contents: write` on this repo + `actions: write`) in
  MotionBlood. Its CI workflow will send a `skill-updated` dispatch on every
  push to `main`; without it, the 15-minute schedule keeps this repo in sync.

## Links

- **Engine & examples:** [sabine33/MotionBlood](https://github.com/sabine33/MotionBlood)
- **Releases:** [MotionBlood v1.0.0](https://github.com/sabine33/MotionBlood/releases/tag/v1.0.0)
- **Schema:** `motionblood/v1`
**Topics:** `blood-lang` · `video-as-code` · `yaml` · `video-rendering` · `cli` · `motion-graphics` · `ai-agents` · `deterministic-video`

- **License:** MIT
