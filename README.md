# rex-projects

Claude Code skill for running projects in Rex with a coordinator agent, a live dashboard and disposable worker agents.

- `skills/rex-projects/SKILL.md`: the skill
- `agents/`: `rex-coordinator` and `rex-worker` agent definitions
- `bin/rex-proj`: session, dashboard and worker helper
- `bin/rex-wt`: git worktree and task-state helper

Install with `./install.sh`, which symlinks these into `~/.claude` and `~/.config/rex/bin`. If the files already exist there as regular files, remove them first.
