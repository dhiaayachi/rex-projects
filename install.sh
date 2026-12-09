#!/usr/bin/env bash
# Symlinks the skill, agents and helpers into ~/.claude and ~/.config/rex/bin.
set -euo pipefail
D="$(cd "$(dirname "$0")" && pwd)"
mkdir -p ~/.claude/skills ~/.claude/agents ~/.config/rex/bin
ln -sfn "$D/skills/rex-projects" ~/.claude/skills/rex-projects
for f in "$D"/agents/*.md; do ln -sf "$f" ~/.claude/agents/; done
for f in "$D"/bin/*; do ln -sf "$f" ~/.config/rex/bin/; done
