---
name: context
description: Creates or refreshes .claude/context.md, the short project context that loads in every new session. Use when the user wants to set up, update, clean or check the project context, or when a regia hook asks for a refresh.
---

# Project context

`.claude/context.md` gives a new session what it cannot work out quickly from the code. It loads every time, so each line must be worth reading in every session.

Include a line only if a new session would otherwise make a mistake or waste time without it. Leave out what the code, the README or git history already shows.

## Create (no file yet)

1. Read the README, the manifests, the CI config and the folder layout. Open source files only to settle a doubt.
2. Write `.claude/context.md` from [references/template.md](references/template.md). Drop sections with nothing to say.
3. Take reasons and decisions from the user or the repo, never from a guess. If the purpose or a key decision is missing, ask up to 3 questions.
4. Make it load through `CLAUDE.md` in the project root:
   - `CLAUDE.md` exists: add the line `@.claude/context.md`.
   - Only `AGENTS.md` exists: create `CLAUDE.md` with `@AGENTS.md` and `@.claude/context.md`, one per line, so both load.
   - Neither exists: create `CLAUDE.md` with that one line.
   - Remove from the context anything `CLAUDE.md` already says.
5. Run the check below. Tell the user the file is meant to be committed, so it is as public as the repo.

## Refresh

1. Start from what this session decided or learned, then look at `git diff --stat` and recent commits for the rest.
2. Edit the affected lines in place. Replace what is out of date, merge duplicates, delete what no longer matters. Do not append a log.
3. Rewrite "Now" completely: it describes the present, not the history.
4. If nothing lasting changed, leave the file as it is and say so in a few words.
5. Run the check. Report the changes in one or two lines.

Do not rewrite lines that are still correct: it costs tokens and hides the real change in the diff.

## How to write a line

- One fact per bullet, concrete enough to verify: "Run `npm test -- --run`", not "test the changes".
- Decisions carry their reason: "SQLite, not Postgres: must run offline".
- Put paths and commands in backticks.
- No secrets, tokens, personal data or customer names.

## Check

    bash "${CLAUDE_PLUGIN_ROOT}/scripts/context.sh" check

It reports excess length, paths that do not exist, leftover placeholders and possible secrets. Fix what is wrong; a path that is meant not to exist may stay.
