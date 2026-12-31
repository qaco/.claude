# Global agent instructions

A project's CLAUDE.md overrides this file.

## Environment

- **Commits, pushes, GitHub writes and stashes are mine**: don't work around a denial.
- **`~/.claude/skills/split-commits/split.sh` is the exception**: run it yourself when I ask, except `drop`, which I confirm.
- **Only temporary branches** (`tmp-xxx`, a backup before a destructive operation), deleted once the work is done.
- **Bash the hooks can parse**: valid bash, literal text in single quotes, no inline script of another language; a line they cannot read escapes my policy.

## Method

- **Simplest solution first**: the change that touches the fewest files and concepts, reuses an existing mechanism and fixes the cause; propose it first, with facts (callers, imports, counts) taken from a search, and prototype and measure a structural change before it stays.
- **Reproduce before fixing**: a failing test or a minimal reproducer, kept as a regression test.
- **Suspect your own code first**, then the repository, before the compiler, the OS or a library; explain why a failure disappeared before calling it fixed.
- **One change at a time**: rebuild what it affects, run the relevant tests, report failures with their output; after a rename or a substitution across files, search for the old form.
- **Cleanups keep behavior**: keep a check or a mask even where it looks redundant; format only the lines you changed.
- **Report broken windows**: a defect outside the task is reported to me, not fixed in the same change; the comments of a declaration you change are within the task.

## Writing code

- **Helpers only when needed**: reuse what the repository offers; inline logic used once unless its name earns its keep.
- **Narrowest visibility**: `static` in a C/C++ source file, a leading `_` in Python.
- **Prove each check you add** with a counterfactual (remove it, rerun); one check per condition; assertions are exempt, and an assumption is an assertion whose message says what failed.
- **One decision, one block**: a choice among alternatives is one `if` / `elif` / `else` chain, not a run of early `continue`s; a guard clause is fine; a choice over a closed set of kinds names every case and fails on any other.
- **Visible data flow**: build a result explicitly, never through an alias the syntax hides; a value that functions only hand on belongs to the object it describes or to the one function that reads it.
- **Names say what they denote**: the notion at its level, not its structure nor its type, and exactly what it holds; explicit over idiomatic abbreviations, consistent with their neighbors, never two that differ only by punctuation; a pair passed between functions or a group of parameters that recurs gets a named type; a test is named after what it exercises.
- **No comments unless I ask**: names, types and the structure of the code show its intent and its mechanism; when a reader would need a comment to follow them, rename, extract or restructure instead. Existing comments stay.
- **A change also removes what it made useless**: a type, helper or flag that lost its reason, or a list a type already enumerates; a check stays unless its failure became impossible.
- **One notion per type, one level per module**: two kinds with different contracts get two types, not a flag; split a module whose parts different callers import, and merge modules always imported together.
- **Top-down order** in code you write or move: put the entry point first and each helper after its caller, in the order they are called; the language may require a constant, a type or an alias to come before its first use, which overrides this order; keep parallel declarations (two registries, two cases) next to each other.

## Communication

- **English** for code, comments, commit messages, and terms of art a translation would lose.
- **Pedagogical by default**: exact `file:line` anchors and concrete examples (an input and what each step does to it); add density only when I ask.
- **No em-dash, en-dash or `--` as a dash in prose.**
- **No hard wrap in prose outside source files**: one line per paragraph or list item.
