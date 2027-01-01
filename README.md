# rex-projects

Run a software project with a team of AI agents in [Rex](https://www.superlogical.com/rex), and watch it from one live dashboard.

You describe a goal to your coding agent. A **coordinator** agent plans it with you, splits it into small tasks, and
hands each task to a short-lived **worker** agent in its own git worktree and Rex pane. Coordinator and workers can
each run Claude Code, Codex or opencode.
The dashboard shows what needs you, who is working on what, and where every PR stands.

![The project dashboard](docs/dashboard.png)

> rex-projects is an independent project. It is not made by or affiliated with Superlogical, the makers of Rex.

## How it works

- **One Rex session per project.** Its first tab holds the coordinator (left) and the dashboard (right).
- **Planning first.** You and the coordinator shape the plan: work streams, tasks, their order. Nothing runs
  until you tell it to start.
- **One worker per task.** Each task has a clear goal and "done when" criteria. A worker gets a brief, does the
  task in its own worktree, pushes, writes a report and exits. The next task gets a fresh worker. Workers never
  wait for you: when they need a decision, they stop as *blocked* and the coordinator asks you.
- **You stay in control.** Decisions, approvals and human reviews show up under **NEEDS YOU**. What workers may do
  on their own (answer bot reviews, merge, force-push) is set by you, once, in [rules](#rules).

## Requirements

- [Rex](https://www.superlogical.com/rex) on macOS or Linux
- At least one coding agent: [Claude Code](https://claude.com/claude-code) (the default),
  [Codex CLI](https://github.com/openai/codex) or [opencode](https://opencode.ai)
- [GitHub CLI](https://cli.github.com) (`gh`), logged in
- git and Python 3

## Install

```sh
git clone https://github.com/dhiaayachi/rex-projects.git
cd rex-projects
./install.sh
```

`install.sh` links the skill and agents into `~/.claude` and the helpers into `~/.config/rex/bin`, then asks a few
questions: which agent coordinates, which runs workers, how [auto mode](#choosing-the-worker-agent) routes tasks, and the
[rules](#rules) workers follow. Press Enter to keep a default. Check the result with:

```sh
~/.config/rex/bin/rex-proj doctor
```

Change your answers later with `~/.config/rex/bin/rex-proj setup`.

<details>
<summary>Installing with an agent</summary>

An agent running `./install.sh` has no terminal, so nothing is asked. It should then:

1. Run `~/.config/rex/bin/rex-proj doctor` to see which worker agents are installed.
2. Ask you for the coordinator agent (`claude`, `codex` or `opencode`), the default worker agent (`claude`, `codex`, `opencode` or `auto`), any default model and effort,
   whether to change the auto-mode routes, and each question in [Rules](#rules).
3. Write the answers with `rex-proj setup`, for example:

   ```sh
   ~/.config/rex/bin/rex-proj setup --coordinator claude --agent auto \
     --route "medium=codex,gpt-5-codex,medium;claude,sonnet,medium" \
     --rule bot_reviews=fix --rule merge=never
   ```

4. Run `doctor` again and report what each difficulty resolves to.

</details>

### Upgrade

```sh
~/.config/rex/bin/rex-proj upgrade
```

It pulls this checkout (fast-forward only, and never over local changes), links what `install.sh` installs, asks
only the setup questions added since your last setup, adds new default rules to every project's `rules.md`, and runs
`doctor`. Running dashboards reload on their own; running coordinators and workers keep the version they started
with. Without a terminal, as when an agent runs it, it lists the new questions with the defaults now in use: answer
them with `rex-proj setup` flags, or `rex-proj setup --new` in a terminal.

## Use it

In Claude Code, which loads the `rex-projects` skill, ask for a project:

> Start a project in Rex to add Apple Pay to checkout in ~/code/shop

With another agent, point it at the skill first:

> Read ~/rex-projects/skills/rex-projects/SKILL.md, then start a project in Rex to add Apple Pay to checkout in ~/code/shop

Or start it yourself:

```sh
~/.config/rex/bin/rex-proj init apple-pay --title "Apple Pay" --repo ~/code/shop --goal "Add Apple Pay to checkout"
```

A Rex session named after the project opens, with the coordinator and the dashboard side by side. Talk to
the coordinator to plan; say "start" when the plan is right. You can also start from a Linear project, a Notion
doc or a set of PRs, and ask the coordinator to keep Linear up to date.

### Reading the dashboard

| Section | What it shows |
| --- | --- |
| **NEEDS YOU** | Questions, decisions and approvals waiting on you, plus blocked tasks and PRs ready to merge |
| **WORKING** | Running workers: agent icon (✻ claude, ◎ codex, ▣ opencode), tab, run time, latest status. Yellow means over its time budget |
| **PRS** | Every PR of the project: CI failing, changes requested, approved, in review, draft, merged |
| **NEXT** | Planned tasks and what they wait on |
| **RECENT** | The latest events |

Click a worker, or press its number, to jump to its pane; press `c` to go back to the coordinator. The dashboard
takes mouse clicks, so hold Option or Shift to select text in it.

On a Rex server with Lua blocks (1.1 and later), the dashboard is a Rex block instead of a terminal program. It shows
the same sections, fits them to the pane, and adds a selection: `j`/`k` or the arrows move it over every item,
`enter` opens the selected worker's pane or PR, `o` opens the selected item's PR, `1`-`9` and `c` jump as above, `r`
re-reads every PR, and `?` lists the keys. The list scrolls to keep the selection in view.

A detail pane, under the list or beside it in a wide pane, shows more about the selected item: the full text of a
decision and any detail after ` | ` in its `dashboard.decisions.txt` line; a task's goal, status file, PRs and the end
of its report; a PR's approvers, review state, merge state and failing checks. `J`/`K` or Page Down/Up scroll it, and
`d` hides or shows it.

| A running worker | A PR, in a tall pane |
| --- | --- |
| ![Detail pane for a running worker](docs/dashboard-task.png) | ![Detail pane for a PR, under the list](docs/dashboard-pr.png) |

`install.sh` adds the block to Rex's `init.lua`; older servers skip it and keep the terminal dashboard. Set
`REX_DASHBOARD=terminal` to always use the terminal one.

## Configuration

### Choosing the coordinator

The coordinator runs Claude Code by default. Pick another with `rex-proj setup` (`REX_COORDINATOR_AGENT`), or for
one project with `rex-proj init --coordinator codex` (plus `--coordinator-model` and `--coordinator-effort`). The
dashboard shows its icon next to `c coordinator`.

### Choosing the worker agent

Workers can run Claude Code, Codex or opencode. Pick one for every task, or `auto` to pick per task by difficulty.
The coordinator rates each task `easy`, `medium` or `hard`, and auto mode uses the first installed agent listed for
that difficulty:

| Difficulty | Built-in choice | Fallbacks |
| --- | --- | --- |
| easy | Claude `haiku`, effort `low` | Codex `low`, opencode |
| medium | Claude `sonnet`, effort `medium` | Codex `medium`, opencode |
| hard | Claude `opus`, effort `high` | Codex `high`, opencode |

Change the routes with `rex-proj setup`, or edit `~/.config/rex/rex-proj-routes.json`; each difficulty you list
replaces the built-in one:

```json
{
  "easy": [{"agent": "opencode", "model": "openai/gpt-5-mini", "effort": "low"}],
  "medium": [{"agent": "codex", "model": "gpt-5-codex", "effort": "medium"}, {"agent": "claude", "model": "sonnet"}],
  "hard": [{"agent": "claude", "model": "opus", "effort": "high"}]
}
```

A project can override the default (the coordinator asks while planning), and a single task can too.

### Adversarial review

On by default, and `setup` asks whether to keep it. Every change a worker pushes gets a review by a second worker on
a different harness: a Claude-written change is reviewed by Codex and a Codex-written one by Claude. The reviewer changes nothing; it hunts for real failures, backs
each finding with evidence and ends with `VERDICT: pass` or `VERDICT: changes`. The coordinator judges the findings,
starts a fix task and a new review for the ones it accepts, and asks you to merge or apply only once a review passes.

Reviewers come from the `review` key of the routes file: the first installed one on another harness than the
author's wins, else one on another model. Built-in: Codex `high`, then Claude `opus` `high`, then opencode.

```json
{ "review": [{"agent": "codex", "effort": "xhigh"}, {"agent": "claude", "model": "opus", "effort": "high"}] }
```

Turn it off with the `review` rule (`rex-proj setup`, or `--rule review=off`), for all projects or in one project's
`rules.md`.

> Codex and opencode support, as coordinator or worker, is experimental: their command-line flags for model and effort have not been
> tested against every version. If yours differ, add flags with `REX_CODEX_ARGS` / `REX_OPENCODE_ARGS`.

### Rules

These decide what workers may do in your repositories without asking. `setup` asks for each one; they are written
at the top of every project's `rules.md`, where you can change them for that project only.

| Rule | Options (default first) |
| --- | --- |
| Bot reviews (Copilot, CodeRabbit, ...) | `fix-and-reply`: fix and reply on the PR · `fix`: fix, no reply · `report`: only report them |
| Human reviews | `user`: workers report them and you decide · `workers`: workers address and answer them |
| Merging | `brief`: only when the task's brief says so · `never` |
| AI attribution | `on`: every comment agents post says an AI agent wrote it for you · `off` |
| Adversarial review | `every-change`: each pushed change is reviewed by another harness before it is done · `off` |
| Updating a branch | `rebase` (then push with `--force-with-lease`) · `merge` (never force-push) |

Always, whatever the rules: workers stay in their own worktree, never wait for a person, never write to issue
trackers or chat, never use plain `--force`, and follow your own agent instructions (`CLAUDE.md`, `AGENTS.md`).

### Time budgets

Workers are meant to be short-lived. Each gets a time budget (60 minutes by default). Past it, the dashboard turns
yellow and the coordinator checks on it; at three times the budget, the worker is stopped and the rest of its task
is split into new ones.

### Rex restarts

A Rex server restart, such as an upgrade, keeps sessions, tabs and panes but ends the programs in them. Rex starts a
program again when the program reported how to (Rex's
[Program Resume Protocol](https://www.superlogical.com/rex/docs/build/program-resume.md)) and a resume rule trusts
the command. With the rules `install.sh` adds to Rex's `init.lua`:

- Claude Code coordinators come back in their conversation through Rex's own hook (`rex skill setup`).
- Dashboards come back (Rex restores the Lua dashboard block itself), and each one then asks its coordinator to
  reconcile and restart its watch.
  `rex-proj wake <project>` (or `all`) does the same by hand.
- Workers come back in their agent session and carry on with their task: Claude Code always, Codex once the worker
  has found its session. opencode workers, and Codex coordinators, come back as a shell.

`rex-proj doctor` warns when the rules are missing.

### All settings

Set these as environment variables or as `KEY=value` lines in `~/.config/rex/rex-proj.conf` (the environment wins).
`rex-proj setup` writes the worker and rule settings for you.

| Variable | Default | Effect |
| --- | --- | --- |
| `REX_COORDINATOR_AGENT` | `claude` | coordinator agent: `claude`, `codex` or `opencode` |
| `REX_COORDINATOR_MODEL`, `REX_COORDINATOR_EFFORT` | agent default | coordinator model and effort |
| `REX_WORKER_AGENT` | `claude` | default worker agent: `claude`, `codex`, `opencode` or `auto` |
| `REX_WORKER_MODEL`, `REX_WORKER_EFFORT` | agent default | default model and effort for that agent |
| `REX_WORKER_ROUTES` | `~/.config/rex/rex-proj-routes.json` | auto-mode routes file |
| `REX_POLICY_BOT_REVIEWS`, `_HUMAN_REVIEWS`, `_MERGE`, `_ATTRIBUTION`, `_REVIEW`, `_BRANCH_UPDATE` | see [Rules](#rules) | worker rules |
| `REX_WORKER_BUDGET_MINUTES` | `60` | default time budget of a worker |
| `REX_WORKER_HARD_FACTOR` | `3` | stop a worker at this many times its budget; `0` turns it off |
| `REX_CLAUDE_ARGS`, `REX_CODEX_ARGS`, `REX_OPENCODE_ARGS` | none | extra flags for that agent's CLI |
| `REX_CLAUDE_BIN`, `REX_CODEX_BIN`, `REX_OPENCODE_BIN`, `REX_BIN`, `GH_BIN` | found on `PATH` | path to each tool |
| `REX_DASHBOARD` | `auto` | `terminal` keeps the terminal dashboard on servers that have the Lua block |
| `REX_TZ` | system timezone | local time on the dashboard, e.g. `America/Los_Angeles` |
| `REX_BOT_LOGINS` | none | extra comma-separated GitHub logins to treat as bots |
| `REX_PROJECTS_STATE` | `~/.local/state/rex-projects` | where project state lives (set it in the conf file: Rex panes do not inherit your shell's environment) |
| `REX_WORKTREES` | `~/.rex-worktrees` | where task worktrees are created |

## Commands

The coordinator drives `rex-proj` for you. These are useful by hand:

| Command | Does |
| --- | --- |
| `rex-proj doctor` | checks that everything is installed and configured |
| `rex-proj upgrade` | updates rex-projects and asks the new setup questions |
| `rex-proj setup` | changes the worker agent, routes and rules |
| `rex-proj dash <project> --once` | prints the dashboard once |
| `rex-proj ls <project>` | lists tasks with their state and PRs |
| `rex-proj peek <project> <task>` | shows the end of a worker's pane |
| `rex-proj kill <project> <task>` | stops a worker |
| `rex-proj end <project>` | closes the project's Rex session |
| `rex-proj wake <project>` | after a Rex restart, asks the coordinator (every one with `all`) to reconcile and restart its watch |

Run `rex-proj --help` for the rest. Each project keeps its plan, briefs, reports and event log in
`~/.local/state/rex-projects/<project>/`.

## What's in the repo

| Path | What it is |
| --- | --- |
| `skills/rex-projects/SKILL.md` | the skill that starts a project (loaded by Claude Code; other agents can read it) |
| `agents/rex-coordinator.md`, `agents/rex-worker.md` | the coordinator and worker agents |
| `bin/rex-proj` | sessions, dashboard, workers, setup |
| `bin/rex-wt` | git worktree helper |
| `rex/rexprojects_dashboard.lua` | the Lua dashboard block, linked next to Rex's `init.lua` |

## Uninstall

```sh
rm ~/.claude/skills/rex-projects ~/.claude/agents/rex-coordinator.md ~/.claude/agents/rex-worker.md \
   ~/.config/rex/bin/rex-proj ~/.config/rex/bin/rex-wt ~/.config/rex/rexprojects_dashboard.lua
# and delete the rex-projects resume rules and dashboard plugin lines from Rex's init.lua
rm ~/.config/rex/rex-proj.conf ~/.config/rex/rex-proj-routes.json   # your settings
rm -r ~/.local/state/rex-projects                                    # project history
```

## License

MIT, see [LICENSE](LICENSE).
