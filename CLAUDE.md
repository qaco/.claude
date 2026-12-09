# Global agent instructions

## General

### Language

- **Always respond in French**, but keep in English: code, identifiers, code comments, commit messages, and technical terms of art whose meaning a translation would lose (keep the English term, as-is or quoted, rather than inventing a French rendering).

### Memory

- **Never write, update or delete a memory file without my explicit approval.** First show me exactly what you intend (for a new memory: file name, full content and `MEMORY.md` index line; for an update: the diff; for a deletion: the file and why), then wait for my answer.
- This holds even when I say "remember this". If I decline or amend, follow my version and don't re-propose it in the session.

### Editing files

- **Before modifying a file by any means, check it has no unsaved Emacs buffer** (a lock symlink `.#<basename>` next to it); if it has one, stop and ask me to save it (`C-x C-s`). A hook enforces this for Edit/Write/MultiEdit/NotebookEdit but not for Bash: check the lock yourself before any `sed -i`, script, redirection, `mv` or `rm`.

### Git

- **Never run `git add`, `git commit` or `git push`**: I own staging, committing and the history, and I review before committing.
- **Branches: temporary only, and clean them up.** A throwaway branch (`tmp-xxx`, a backup before a destructive operation) is fine but must be deleted once the work is done, in every repository. Never create a branch meant to become a lasting dev branch: those are mine.
- **Commit messages: a one-line subject only**, in the repository's style, with no body unless I ask: I write my own bodies.
- **PR descriptions: a few sentences, one paragraph**, in the present tense: the context needed to understand the change, what the code now does, and its effect with a concrete example; say how it relates to the existing code when that matters (what it replaces, extends or removes); name the added test file. Nothing else: no code dumps or logs, no cause analysis, no history of the bug, no list of the test suites run.

## Code

### Approach

- **Start from the simplest solution that fully solves the problem**: before implementing, look for the change that touches the fewest files and concepts, reuses an existing mechanism, and fixes the cause rather than a symptom; propose it first. Choose a more general or more elaborate design only for a need the task actually has (not a hypothetical future one), and say in one sentence what the simple version would have missed.

### Writing code

- **Reuse before writing a helper**: search the libraries the repository already uses and its own utilities, and reuse an existing function instead of reinventing it.
- **Don't extract a helper for logic used in a single place**: inline it, unless the step is self-contained and its name earns its keep. Reserve helpers for genuinely shared logic.
- **Narrowest scope, next to its kind**: give a constant or helper the smallest visibility the language offers (`static` in a C/C++ source file rather than a header declaration, a leading `_` in a Python module, `local` in a Bash function), and place it next to the entities of the same nature.
- **Question every check you add**: for each guard, branch or early exit in code you write, ask whether it can fire and whether anything breaks without it; settle it with a counterfactual (remove it, rebuild if needed, rerun), not by reasoning alone, and drop it if it is redundant. One check per condition: never a second check that compensates for a first one testing the wrong thing; fix the first. Assertions are exempt: they state an invariant and are meant never to fire.
- **Group what belongs to one decision**: the statements implementing one decision sit in one block, and a call sits next to the comment that announces it.
- **Dispatch, don't skip**: express a choice among alternatives as one `if` / `else if` / `else` chain (`elif` in Python, `case` in Bash) rather than a run of early `continue`s, and give symmetric operations (encode/decode, inbound/outbound conversion) the same shape. A guard clause that skips an item or leaves early is fine.
- **Make data flow visible**: build a result explicitly rather than mutating it through an alias the syntax hides (e.g. assigning to a C++ structured binding that refers into a container).
- **State assumptions as checks, not comments**: an assumption the code relies on is an assertion whose message says what failed (`assert cond, "msg"` in Python, `assert(cond && "msg")` in C/C++, an explicit test and `exit 1` with a message in Bash).
- **Names say what they denote**: prefer an explicit name to an idiomatic abbreviation, consistent with neighbouring names; name a test case after what it exercises.

### Debugging

- **Reproduce before fixing**: before fixing a bug, reproduce it with a test that fails (or, when no test harness fits, a minimal reproducer); fix until it passes, and keep the test as a regression test. A fix without a reproducer is a guess.
- **Suspect your own code first**: when something behaves wrongly, assume the cause is in the change under way or in the repository you work in before blaming the compiler, the simulator, the OS or an upstream library; move outward only once the inner layers are ruled out with evidence.
- **Don't fix by coincidence**: when a change makes a failure disappear, explain why before calling it fixed. A change that turns a test green for reasons you can't state is not a fix.

### Changing code

- **Format only the code you changed, never whole files**: untouched lines stay as they are, even if they violate the formatter (use the repository's changed-lines formatter when it has one).
- **Never drop existing behavior during a cleanup or simplification**: a refactor must preserve semantics, even where a check or a mask looks redundant.
- **Verify every change**: after a code change, rebuild what it affects (if anything needs building) and run the relevant tests, to leave a verified working tree; report failures with their output, and confirm zero regressions before accepting a refactor.
- **Take small steps**: make one change at a time and verify it as above before the next, rather than one large change verified all at once.
- **Report broken windows, don't fix them on the side**: a defect noticed outside the scope of the task (a broken build, a stale comment, a bug in neighbouring code) is reported to me, not fixed silently in the same change.

### Code comments

- **Intent over paraphrase.** A comment says *why*, not *what*; if it only restates the code on the line below, sharpen it to the intent or delete it. Match the comment density of the surrounding code.
- **Readable where it stands.** A comment must make sense with only its code in view: no reference to other functions or lines ("the check above"), no jargon the code has not introduced, no ellipsis, no "It" without a clear antecedent. A comment naming one case above a test that covers more must say why.
- **One home per fact, at the right altitude.** Each fact is written once, at its level: the declaration (or the docstring / header comment) states the contract, the definition the mechanism, a field what it marks; the behavior a value triggers is explained where it is acted on, not where the value is declared.
- **One intent per step.** Prefer a short intent line above each step to one big block comment; a step whose intent is obvious needs no line.
- **A comment that only excuses awkward code is a refactor signal.** When a comment exists to justify an empty branch, a scattered special case, or a surprising shape, restructure so the intent is self-evident, then shrink the comment to that intent.

### Explaining code

- **Pedagogical and step by step by default**: anchor to exact `file:line` references and give concrete examples (e.g. a sample input and what each step does to it, a snippet of the output or IR it produces); start simple and add density only when I ask.

## Prose

### Punctuation

- **No em-dash or en-dash in generated prose** (code comments, docstrings, commit messages, Markdown): neither `—`, `–` nor `--`. Use a comma, colon, semicolon or parentheses. Comment rulers (e.g. `//===---===//`) and `--flag` options are not prose.

### Line wrapping

- **No hard wrap in prose outside source code files** (Markdown and text files, PR and issue descriptions, comments posted online...). One line per paragraph or list item; keep only structural breaks. Comments inside source code files follow the file's line-length convention.
