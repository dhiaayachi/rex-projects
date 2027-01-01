---
name: rex-projects
description: Start, plan, run or steer a project in Rex - a goal, an idea, a Linear project, a Notion doc or a set of PRs. Opens one Rex session per project with a rex-coordinator agent beside a live dashboard; the coordinator plans with the user, then runs each task with a disposable rex-worker. Use whenever the user asks to start, plan, run, coordinate or work on a project in Rex.
---

Every project runs the same way, whatever its size. Do not brainstorm, plan or do the project's work
here, and do not start workers yourself: start the project's coordinator, which does the rest with the
user.

- One Rex session per project, `<title>`, and everything of the project runs in it.
- Planning, how every project starts: one tab, `coordinator - <title>`, split in two. Left, the
  rex-coordinator agent (pane also `coordinator - <title>`), run by Claude Code, Codex or opencode, where the user
  brainstorms and plans. Right, a live dashboard that leads with what needs the user, then running
  workers (each with its agent's icon and tab; clicking one opens its tab), PRs and what is next. It redraws within a second of any state change and re-reads PRs
  every minute. The coordinator writes every change to the project's state before telling the user,
  and runs `rex-proj check` before ending a turn.
- Execution, once the user tells the coordinator to start: one more tab per work stream in the same
  session, one split pane per task, each a rex-worker in its own git worktree. Each pane and its agent
  session is named for what the worker does ("Fix #123 conflict"). A worker gets a brief, writes a
  report, and its pane closes; a stream's tab closes with its last pane.
- Each project has its own coordinator. A coordinator works only on its own project.
- Linear: the coordinator reads it, and keeps it up to date only if the user asks for that when they
  start execution.

```sh
P="$HOME/.config/rex/bin/rex-proj"
REX=${REX_BIN:-$(command -v rex || echo "$HOME/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex")}
```

When the user asks to upgrade or update rex-projects, run `"$P" upgrade --yes`. If it lists new setup
questions, ask the user each one and write the answers with `"$P" setup` flags.

Run `"$P" doctor` first. If it exits 1, tell the user what it reports as FAIL and stop. If it reports no
routes file, worker settings were never chosen: ask the user for the default worker agent (`claude`, `codex`,
`opencode` or `auto`), the auto-mode routes and the worker rules (`"$P" setup --help` lists them), write them
with `"$P" setup`, then go on.

1. For each project, resolve:
   - `TITLE`: a short, clear name, two to four words: the Linear project's name, or the Notion doc's
     title (read it when you were only given a URL), shortened if long. The session and the coordinator
     are named after it. If no Linear project or Notion doc names the project, or the name would not
     tell the user at a glance what the project is, ask the user for the name before starting it.
   - `PROJECT`: the same in short kebab-case. It keys the project's state directory and never changes.
   - `REPO`: absolute path to its git checkout, or `none` when tasks span repos or it is not known yet.
   - The goal, in the user's words or as the Linear URL, however rough, and any base branch they named.
   - Coordinator agent, only if the user named one: `claude`, `codex` or `opencode`, and any model or effort.
     Otherwise the setup default (`REX_COORDINATOR_AGENT`, else `claude`) is used.
   - Worker agent, only if the user named one: `claude`, `codex`, `opencode` or `auto` (picks provider, model and
     effort per task by difficulty), and any model or effort. Otherwise leave it out: the coordinator asks while
     planning.
   Do not ask the user to refine the goal here: that is the coordinator's planning conversation.
2. Check `"$REX" ls --json`. If the project already runs in a session under another name, ask the user
   before creating a second coordinator.
3. Start it:

```sh
"$P" init "$PROJECT" --title "$TITLE" --repo "$REPO" --base "<base or default>" --goal "<goal>" \
  [--coordinator <claude|codex|opencode>] [--coordinator-model <model>] [--coordinator-effort <effort>] \
  [--agent <claude|codex|opencode|auto>] [--model <model>] [--effort <effort>]
```

   It prints `{"session_id": "...", "coordinator_block": "...", "existing": false}` after creating the
   session `$TITLE` with both panes; the coordinator's tab and pane (and Claude session) are named
   `coordinator - $TITLE`. `"existing": true` means the project already has its coordinator and nothing
   was created: send the new instructions to that block instead (`rex send`, then `rex send-key enter`,
   only while it waits at its prompt).
4. If exactly one Rex app is connected and the user wants to see it, show it with
   `"$REX" do session.select session_id=<id>` (client action; skip it if Remote Control refuses).
5. Report one line per project: session name and ID. Tell the user the coordinator is ready to plan
   with them in its pane, that nothing runs until they tell it to start executing, and that they can
   ask it then to keep Linear up to date.

Never rename or close a Rex session that is not this project's.
