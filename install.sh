#!/usr/bin/env bash
# Symlinks the skill, agents and helpers into ~/.claude and ~/.config/rex/bin, then configures the workers.
set -euo pipefail
D="$(cd "$(dirname "$0")" && pwd)"
mkdir -p ~/.claude/skills ~/.claude/agents ~/.config/rex/bin
ln -sfn "$D/skills/rex-projects" ~/.claude/skills/rex-projects
for f in "$D"/agents/*.md; do ln -sf "$f" ~/.claude/agents/; done
for f in "$D"/bin/rex-*; do ln -sf "$f" ~/.config/rex/bin/; done
if [ -t 0 ]; then
  ~/.config/rex/bin/rex-proj setup
else
  echo "Linked. Next: ask the user for the coordinator agent (claude, codex or opencode), the default worker agent"
  echo "(claude, codex, opencode or auto), how auto mode"
  echo "should route easy, medium and hard tasks, and each worker rule (README: Rules), then run"
  echo "~/.config/rex/bin/rex-proj setup with their answers"
  echo "(see rex-proj setup --help), then ~/.config/rex/bin/rex-proj doctor."
fi
