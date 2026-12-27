---
name: project-setup
description: Set up a repository, new or existing, so Claude can work in it - authority tier, check command, size limit, short CLAUDE.md.
disable-model-invocation: true
---

# Project setup

Set this repository up for agent work. What you write stays local and untracked
unless I say otherwise: `CLAUDE.md`, `CLAUDE.local.md`, `.claude/check`,
`.claude/size-gate` and `.claude/settings.local.json` are globally git-ignored.

## 1. Look first

Read what already answers the questions below: README, Makefile or package
scripts, CI workflows, lockfiles, an existing CLAUDE.md or AGENTS.md, deploy
config. Find out what a push to the default branch triggers.

## 2. Ask, in one round

Ask only what the repository did not answer.

1. Tier: run `claude-tier` without an argument for the tiers and what each
   permits, and ask which one applies. Say what a push triggers here when you ask.
2. The check: which single command shows a change is sound (lint, type-check,
   tests) in about two minutes at most?
3. Real verification: how is a change seen working? Running the app, a URL, a
   screenshot script, a smoke test.
4. What must never be read, edited or run: secrets, generated or sealed data,
   paid or rate-limited services?
5. Size limit: keep the default, another number of lines, or off? Which files
   legitimately keep growing (migrations, fixtures)?
6. Is this large feature work where the superpowers workflow is wanted?

## 3. Set up

1. Run `claude-tier <tier>`.
2. Write `.claude/check`: executable, `set -e`, the command from answer 2. In
   my own repositories, if no single check command exists, add one (`make check`
   or a `check` package script) and have `.claude/check` call it. In other
   repositories only combine commands that already exist.
3. Write `.claude/size-gate` only if answer 5 differs from the default: first
   line the limit or `off`, then one exempt repo-relative path per line.
4. Write or trim `CLAUDE.md`, 60 lines at most: commands, how to verify for
   real, gotchas, decisions the repository does not show, what never to touch.
   Leave out layout the code shows and rules my global file already states. If
   the repository has an AGENTS.md, keep it and start `CLAUDE.md` with
   `@AGENTS.md`.
5. If wanted: `claude plugin enable superpowers@claude-plugins-official --scope local`.

## 4. Prove it

Run `.claude/check` once on the current tree and report the result and how long
it took. If it fails on a clean tree or takes much longer than two minutes, say
so and propose a faster subset. Do not leave a gate that blocks every stop.
