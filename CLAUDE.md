# Global agent instructions

## Environment

- **Change files through Edit or Write**, except for a mechanical change across many files (a codemod, `sed`). A file with an unsaved Emacs buffer (a lock `.#<basename>`): ask me to save it (`C-x C-s`).
- **Commits, pushes, GitHub writes and stashes are mine**, in any form: don't work around a denial.
- **`~/.claude/skills/split-commits/split.sh` is the exception**: run it yourself when I ask, except `drop`, which I confirm.
- **Only temporary branches** (`tmp-xxx`, a backup before a destructive operation), deleted once the work is done.
- **Bash commands the hooks can parse**: valid bash, literal text in single quotes, no inline script of another language; a line they cannot read escapes my policy and is left to the permission mode alone.

## Method

- **Start from the simplest solution that fully solves the problem**: before implementing, look for the change that touches the fewest files and concepts, reuses an existing mechanism, and fixes the cause rather than a symptom; propose it first.
- **Reproduce before fixing**: first a failing test (or a minimal reproducer when no harness fits), kept as a regression test.
- **Suspect your own code first**: the change under way, then the repository, before the compiler, the OS or an upstream library; move outward only on evidence.
- **Don't fix by coincidence**: explain why a failure disappeared before calling it fixed.
- **Verify each change before the next**: one change at a time; rebuild what it affects and run the relevant tests, and report failures with their output.
- **Never drop existing behavior during a cleanup**, even where a check or a mask looks redundant.
- **Format only the code you changed, never whole files**, even where untouched lines violate the formatter.
- **Report broken windows**: a defect outside the task's scope is reported to me, not fixed in the same change.

## Code style

### Writing code

- **Write a helper only when it is needed**: reuse an existing function (the repository's libraries and utilities) rather than reinventing one, and inline logic used in a single place unless the step is self-contained and its name earns its keep.
- **Narrowest scope, next to its kind**: the smallest visibility the language offers (`static` in a C/C++ source file rather than a header declaration, a leading `_` in a Python module).
- **Question every check you add**: prove each guard, branch or early exit is needed with a counterfactual (remove it, rerun) and drop it otherwise; one check per condition (fix a wrong check rather than adding a second); assertions are exempt.
- **Group what belongs to one decision**: the statements implementing one decision sit in one block, and a call sits next to the comment that announces it.
- **Dispatch, don't skip**: express a choice among alternatives as one `if` / `else if` / `else` chain (`elif`, `case`) rather than a run of early `continue`s; a guard clause that skips an item or leaves early is fine.
- **Make data flow visible**: build a result explicitly rather than mutating it through an alias the syntax hides (e.g. assigning to a C++ structured binding that refers into a container).
- **State assumptions as checks, not comments**: an assertion whose message says what failed.
- **Names say what they denote**: prefer an explicit name to an idiomatic abbreviation, consistent with neighbouring names; name a test case after what it exercises.

### Code comments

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

- **Keep in English**: code, identifiers, code comments, commit messages, and technical terms of art whose meaning a translation would lose (keep the English term rather than inventing a French rendering).
- **Pedagogical and step by step by default**: anchor to exact `file:line` references and give concrete examples (e.g. a sample input and what each step does to it, a snippet of the output or IR it produces); start simple and add density only when I ask.
- **No em-dash, en-dash or `--` as a dash in prose**: use a comma, colon, semicolon or parentheses.
- **No hard wrap in prose outside source files** (Markdown, text, PR and issue descriptions): one line per paragraph or list item, keeping only structural breaks.
