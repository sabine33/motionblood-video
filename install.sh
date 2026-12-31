#!/bin/sh
# Install the MotionBlood agent skill into ~/.agents/skills (and ~/.claude/skills if present).
set -eu
REPO_URL="${MOTIONBLOOD_SKILL_REPO:-https://github.com/sabine33/motionblood-video.git}"
AGENTS_DIR="${AGENTS_SKILLS_DIR:-$HOME/.agents/skills}"
DEST="$AGENTS_DIR/motionblood-video"
mkdir -p "$AGENTS_DIR"
if [ -d "$DEST/.git" ]; then
  echo "Updating $DEST"
  git -C "$DEST" pull --ff-only
else
  rm -rf "$DEST"
  git clone --depth 1 "$REPO_URL" "$DEST"
fi
if [ -d "$HOME/.claude/skills" ]; then
  rm -rf "$HOME/.claude/skills/motionblood-video"
  cp -r "$DEST" "$HOME/.claude/skills/motionblood-video"
  echo "Also installed to $HOME/.claude/skills/motionblood-video"
fi
echo "Installed MotionBlood skill to $DEST"
