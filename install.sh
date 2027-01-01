#!/usr/bin/env bash
# Symlinks the skill, agents and helpers into ~/.claude and ~/.config/rex/bin, then configures the workers
# (--no-setup skips that: rex-proj upgrade asks only the new questions).
set -euo pipefail
D="$(cd "$(dirname "$0")" && pwd)"
mkdir -p ~/.claude/skills ~/.claude/agents ~/.config/rex/bin
ln -sfn "$D/skills/rex-projects" ~/.claude/skills/rex-projects
for f in "$D"/agents/*.md; do ln -sf "$f" ~/.claude/agents/; done
for f in "$D"/bin/rex-*; do ln -sf "$f" ~/.config/rex/bin/; done
# Resume rules, so a Rex server restart brings dashboards and workers back (Claude Code coordinators resume on their own).
INIT="${REX_CONFIG:-$HOME/.config/rex/init.lua}"
mkdir -p "$(dirname "$INIT")"
if ! grep -q 'resume.trust.rexproj-worker' "$INIT" 2>/dev/null; then
  cat >> "$INIT" <<'LUA'

-- rex-projects: let Rex start dashboards and workers again after a server restart
local rexproj = os.getenv("HOME") .. "/.config/rex/bin/rex-proj"
rex.set("resume.trust.rexproj-dash", { command = { rexproj, "dash", rex.match.name, "--resumed" } })
rex.set("resume.trust.rexproj-worker", { command = { rexproj, "worker", rex.match.name, rex.match.name, "--resume" } })
LUA
fi
# The Lua dashboard block, for Rex servers with Lua blocks (1.1+); older ones skip it and keep the terminal dashboard.
ln -sf "$D/rex/rexprojects_dashboard.lua" "$(dirname "$INIT")/rexprojects_dashboard.lua"
if ! grep -q 'module = "rexprojects_dashboard"' "$INIT" 2>/dev/null; then
  printf '\n-- rex-projects: the Lua dashboard block, on Rex servers that have Lua blocks\n%s\n' \
    'if rex.plugin then rex.plugin{ name = "dev.rexprojects", module = "rexprojects_dashboard" } end' >> "$INIT"
fi
command -v rex >/dev/null && rex config reload >/dev/null 2>&1 || true
if [ "${1:-}" = "--no-setup" ]; then
  :
elif [ -t 0 ]; then
  ~/.config/rex/bin/rex-proj setup
else
  echo "Linked. Next: ask the user for the coordinator agent (claude, codex or opencode), the default worker agent"
  echo "(claude, codex, opencode or auto), how auto mode"
  echo "should route easy, medium and hard tasks, and each worker rule (README: Rules), then run"
  echo "~/.config/rex/bin/rex-proj setup with their answers"
  echo "(see rex-proj setup --help), then ~/.config/rex/bin/rex-proj doctor."
fi
