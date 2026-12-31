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
- **A change also removes what it made useless**: a type, helper or flag that lost its reason, or a list a type already enumerates; a check stays unless its failure became impossible.
- **One notion per type, one level per module**: two kinds with different contracts get two types, not a flag; split a module whose parts different callers import, and merge modules always imported together.
- **Top-down order** in code you write or move: put the entry point first and each helper after its caller, in the order they are called; the language may require a constant, a type or an alias to come before its first use, which overrides this order; keep parallel declarations (two registries, two cases) next to each other.

## Code comments

- **A comment earns its place**: write one only when the code (names, types) cannot say it; the test is whether a maintainer, without it, would misread or misuse the code, or "fix" it wrongly. Prefer a better name to a comment.
- **Intent over paraphrase**: say why, not what the lines visibly do; a choice names the alternative it rejects and what it gives up; match the surrounding comment format.
- **Readable where it stands**: it holds without the diff, the conversation or the code's history; it names the fact it relies on, never the line or the earlier branch that establishes it; when a test covers several cases but its comment names one, the comment says why that one.
- **Words the maintainer knows**: the reader maintains the code and knows its language, the domains it works in and the notions the project's declarations define; use that vocabulary. A term coined while writing the code, or borrowed from a domain the code does not work in, is replaced by what it denotes; an abbreviation outside that vocabulary is expanded in the comment that uses it. A paraphrase longer or vaguer than the term it avoids is worse than the term. A term is not kept because the comment being changed used it.
- **Clear sentences**: no ellipsis, no reference without a clear antecedent, no compression that needs a second reading.
- **Shorter by saying less**: cut ideas the reader does not need, never the words that make a sentence readable.
- **One home per fact, at its altitude**: the declaration states the contract, the definition the mechanism, a field what it marks, a test the behavior it observes rather than how the code produces it; the effect of a value is explained where it is acted on, not where it is declared.
- **Every claim checked, every verb exact**: a comment states only what the code, its documentation or a run confirms, or says what the claim rests on; it uses the verb that says exactly that.
- **An example earns its place**: it states the types and values it relies on and is a case the commented lines handle; otherwise complete it or drop it.
- **Parallel cases, parallel sentences**: comments on cases that look alike (test cases, sibling branches) share the same sentence except where they differ, so each shows what sets its case apart; a case keeps its own reason.
- **One intent per step**: a step that needs a comment gets its own short line above it, not a sentence in a block comment that covers several steps.

## Communication

- **English** for code, comments, commit messages, and terms of art a translation would lose.
- **Pedagogical by default**: exact `file:line` anchors and concrete examples (an input and what each step does to it); add density only when I ask.
- **No em-dash, en-dash or `--` as a dash in prose.**
- **No hard wrap in prose outside source files**: one line per paragraph or list item.
