# rex-projects

Claude Code skill for running projects in Rex with a coordinator agent, a live dashboard and disposable worker agents.

- `skills/rex-projects/SKILL.md`: the skill
- `agents/`: `rex-coordinator` and `rex-worker` agent definitions
- `bin/rex-proj`: session, dashboard and worker helper
- `bin/rex-wt`: git worktree and task-state helper

Install with `./install.sh`, which symlinks these into `~/.claude` and `~/.config/rex/bin`. If the files already exist there as regular files, remove them first. In a terminal it then runs `rex-proj setup`, which asks for the worker settings. Then run `~/.config/rex/bin/rex-proj doctor`.

### Installing as an agent

An agent that installs rex-projects runs `./install.sh` without a terminal, so nothing is asked. It then:

1. Runs `~/.config/rex/bin/rex-proj doctor` to see which worker agents are installed.
2. Asks the user for the default worker agent (`claude`, `codex`, `opencode` or `auto`) and, for a fixed agent,
   any default model and effort. For `auto`, it shows the built-in routes and asks whether to change any difficulty.
   Then it asks each question in [Rules](#rules), showing the default.
3. Writes the answers, for example:

   ```sh
   ~/.config/rex/bin/rex-proj setup --agent auto \
     --route "medium=codex,gpt-5-codex,medium;claude,sonnet,medium" --route "hard=claude,opus,high"
   ~/.config/rex/bin/rex-proj setup --agent claude --model opus --effort high \
     --rule bot_reviews=fix --rule human_reviews=user --rule merge=never
   ```

   `setup` changes only the `REX_WORKER_*` lines of `rex-proj.conf`. It writes the routes file when there is none,
   and otherwise changes only the difficulties passed with `--route` (`--force` rewrites the file from the built-in
   routes). `setup --yes` with no flags writes the built-in routes for the installed agents and changes nothing else.
4. Runs `doctor` again and reports what each difficulty resolves to.

Optional settings, as environment variables or `KEY=value` lines in `~/.config/rex/rex-proj.conf` (the environment wins):

| Variable | Default | Effect |
| --- | --- | --- |
| `REX_BIN`, `GH_BIN` | found on `PATH` | path to `rex` and `gh` |
| `REX_TZ` | system timezone | local time shown on the dashboard, e.g. `America/Los_Angeles` |
| `REX_BOT_LOGINS` | none | extra comma-separated GitHub logins to treat as bots |
| `REX_PROJECTS_STATE` | `~/.local/state/rex-projects` | project state directory |
| `REX_WORKTREES` | `~/.rex-worktrees` | where task worktrees are created |
| `REX_WORKER_AGENT` | `claude` | default worker agent: `claude`, `codex`, `opencode` or `auto` |
| `REX_WORKER_MODEL`, `REX_WORKER_EFFORT` | agent default | default worker model and effort, used only with `REX_WORKER_AGENT` |
| `REX_CLAUDE_BIN`, `REX_CODEX_BIN`, `REX_OPENCODE_BIN` | found on `PATH` | path to each agent CLI |
| `REX_CLAUDE_ARGS`, `REX_CODEX_ARGS`, `REX_OPENCODE_ARGS` | none | extra flags for that CLI, e.g. `--sandbox workspace-write` for codex |
| `REX_WORKER_ROUTES` | `~/.config/rex/rex-proj-routes.json` | auto-mode routes file |
| `REX_POLICY_*` | see [Rules](#rules) | how workers handle reviews, merging, branch updates and attribution |
| `REX_WORKER_BUDGET_MINUTES` | `60` | default time budget of a worker; `watch` reports `LONG` past it |
| `REX_WORKER_HARD_FACTOR` | `3` | a worker is stopped and marked failed at this many times its budget; `0` turns it off |

## Workers

Workers are disposable. Each runs one task, from a brief with a `## Goal` and a `## Done when` section, writes a
report and exits; the next task always gets a new worker. `rex-proj start` refuses a brief without those sections
and a task ID that already had a worker, so a retry is a new task. Each worker has a time budget (`--budget`):
`watch` reports it as `LONG` once over, and the worker is stopped at `REX_WORKER_HARD_FACTOR` times it.

## Rules

What workers may do in your repos is set once by `rex-proj setup` and written at the top of each project's
`rules.md`, which every brief points to. Edit a project's `rules.md` to change a rule for that project only;
`rex-proj policy` prints the current defaults.

| Setting | Values (default first) | Rule |
| --- | --- | --- |
| `REX_POLICY_BOT_REVIEWS` | `fix-and-reply`, `fix`, `report` | fix bot review comments and reply on the PR; fix without replying; or only report them |
| `REX_POLICY_HUMAN_REVIEWS` | `user`, `workers` | leave human reviews to you (workers report them, you decide); or let workers address and answer them |
| `REX_POLICY_MERGE` | `brief`, `never` | merge only when the brief says so; or never merge |
| `REX_POLICY_ATTRIBUTION` | `on`, `off` | sign every comment the agents post as written by an AI agent on your behalf |
| `REX_POLICY_BRANCH_UPDATE` | `rebase`, `merge` | rebase on the base and push with `--force-with-lease`; or merge the base in and never force-push |

Always on, whatever the settings: workers stay in their worktree, never wait for a person (they finish `blocked`),
never write to issue trackers or chat, never use plain `--force`, and follow your own agent instructions
(`CLAUDE.md`, `AGENTS.md`).

## Worker agents

Each worker runs Claude Code, Codex or opencode. The agent, model and effort of a worker come from, in order: the
`rex-proj start` flags (`--agent`, `--model`, `--effort`), the project's `worker` object in `state.json` (set with
`rex-proj init --agent --model --effort`), then the `REX_WORKER_*` settings. A default model or effort applies only
to its default agent.

| Agent | Model | Effort |
| --- | --- | --- |
| `claude` | `--model` (`opus`, `sonnet`, `haiku` or a full name) | `--effort` (`low` to `max`) |
| `codex` | `-m` | `-c model_reasoning_effort="<effort>"` |
| `opencode` | `--model provider/model` | `#<variant>` appended to the model; needs a model |

Claude workers load the `rex-worker` agent. Codex and opencode cannot, so their prompt tells them to read
`agents/rex-worker.md`, and `~/.claude/CLAUDE.md` when it exists, before the brief. If your CLI version uses other flags, set
`REX_<AGENT>_ARGS` or pass a full command after `--` to `rex-proj start`.

`--agent auto` picks the agent, model and effort from the task's `--difficulty` (`easy`, `medium` or `hard`,
default `medium`), which the coordinator sets for each task. Each difficulty lists choices in order, and the first
one whose CLI is installed wins. `--model` and `--effort` still override the choice. The built-in routes use Claude
(`haiku`/`low`, `sonnet`/`medium`, `opus`/`high`) and fall back to Codex, then opencode. A routes file replaces the
difficulties it names:

```json
{
  "easy": [{"agent": "opencode", "model": "openai/gpt-5-mini", "effort": "low"}],
  "medium": [{"agent": "codex", "model": "gpt-5-codex", "effort": "medium"}, {"agent": "claude", "model": "sonnet"}],
  "hard": [{"agent": "claude", "model": "opus", "effort": "high"}]
}
```

`rex-proj setup` writes these settings (see above). `rex-proj doctor` lists the installed agents and what each difficulty resolves to. The dashboard marks each running worker with its agent's icon
(✻ claude, ◎ codex, ▣ opencode) and its tab. Click a worker's line, or press its number, to open its tab and pane;
`c` opens the coordinator. The dashboard captures mouse clicks, so select text in its pane with Option or Shift held.

## License

MIT, see [LICENSE](LICENSE).
