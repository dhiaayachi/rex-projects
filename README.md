# rex-projects

Claude Code skill for running projects in Rex with a coordinator agent, a live dashboard and disposable worker agents.

- `skills/rex-projects/SKILL.md`: the skill
- `agents/`: `rex-coordinator` and `rex-worker` agent definitions
- `bin/rex-proj`: session, dashboard and worker helper
- `bin/rex-wt`: git worktree and task-state helper

Install with `./install.sh`, which symlinks these into `~/.claude` and `~/.config/rex/bin`. If the files already exist there as regular files, remove them first. Then run `~/.config/rex/bin/rex-proj doctor`.

Optional settings, as environment variables or `KEY=value` lines in `~/.config/rex/rex-proj.conf` (the environment wins):

| Variable | Default | Effect |
| --- | --- | --- |
| `REX_BIN`, `GH_BIN` | found on `PATH` | path to `rex` and `gh` |
| `REX_TZ` | system timezone | local time shown on the dashboard, e.g. `America/Los_Angeles` |
| `REX_BOT_LOGINS` | none | extra comma-separated GitHub logins to treat as bots |
| `REX_PROJECTS_STATE` | `~/.local/state/rex-projects` | project state directory |
| `REX_WORKTREES` | `~/.rex-worktrees` | where task worktrees are created |
