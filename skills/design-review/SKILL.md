---
name: design-review
argument-hint: "[low|medium|high|xhigh|max] [<PR number>|<branch>|<path>] [--fix] [--max-findings <n>|all|default]"
description: Review the design of a change or of a whole project against six principles (correct, safe when wrong, proportionate, well divided, understandable, verifiable and operable), one agent per principle, the gravest findings checked by an agent that tries to refute them, and report them ranked, without editing the project unless --fix is given. Trigger when the user asks for a design review, an architecture review or an evaluation of the code's quality beyond bugs (e.g. "design review", "review the architecture", "is this well designed", "evaluate the code quality"). Not for hunting bugs in a diff, which /code-review does, nor for applying cleanups, which /simplify does.
---

The review leaves the project's files as they are; fetching a PR only adds to the repository's objects. Its output is one report from which the user picks what to fix, unless `--fix` is given.

## Arguments

The level comes first, before any target; the others in any order.

- **Level**: `low`, `medium`, `high`, `xhigh` or `max`, as in Levels. With no level given, the level typed last; with none ever typed, `medium`. `ultra` is not offered: say so and stop.
- **Target**: a PR number, a branch or a path, as in Target.
- `--fix`: after the report, apply its fixes, as in Fixing.
- `--max-findings <n>`: report at most `n` findings per principle; `all` for every finding; `default` to go back to the level's cap. The choice stays for later runs until `--max-findings default`.
- `--comment`: refused, since writing to GitHub is the user's: say so and run the review without it.

The level and the `--max-findings` choice typed last are kept in `~/.claude/skills/design-review/state`, one `key=value` line each (`level=high`, `max-findings=all`): read it when an argument is missing, write it when one is given, and remove the `max-findings` line on `--max-findings default`.

## Levels

Each level sets what an agent reports, which principles' findings a second agent tries to refute, and how many findings the report holds at most for each principle. The cap is per principle so that the first principles, which rank first, do not push the others out of the report.

- `low`: findings whose evidence settles them; refuted for principles 1 and 2; at most 1 per principle.
- `medium`: findings whose evidence settles them; refuted for principles 1 and 2, and the gravest finding of every other principle; at most 2 per principle.
- `high`: findings whose evidence settles them; refuted for principles 1, 2 and 3, and the gravest finding of every other principle; at most 4 per principle.
- `xhigh`: also findings with partial evidence, marked uncertain; refuted for every principle; at most 8 per principle.
- `max`: every finding with any evidence, the uncertain ones marked; refuted for every principle; no cap.

## Target

The target given; by default, the changes not yet committed, or else the commits of the branch that its main branch does not have.

- A PR number: its diff (`gh pr diff <n>`) and its files at its head, fetched and read with `git show`, without checking it out; nothing is posted to the PR.
- A branch: its commits that the main branch does not have.
- A path: that file or directory.
- The whole project if the user asks for it, after saying that this costs one agent per principle reading every file.

With no change under way and no target given, say so and stop.

A finding is about the target if the target introduces it or makes it worse. A problem the target leaves as it was goes to a list of earlier problems, one line each, outside the caps and unchecked by a second agent; in a review of the whole project, every finding is about the target.

## Context

Write once, to a temporary file every agent reads first:
- what the project is for, from its documentation;
- the rules of the CLAUDE.md files that apply, the user's and the project's, each under the principle it belongs to, as requirements; without any, the principles alone apply;
- what the CLAUDE.md or the user says of the project's real use;
- a short map of the parts, what each exposes, and the path of a piece of data from input to output;
- the target, and what it is meant to achieve;
- measurements taken with the tools the project already has, written outside the project: the target's line and branch coverage, the test suite's run time, and a dependency audit if the project has a tool for one.

The agents may read anything and run commands that change nothing; they run the tests on a copy of the project, or in a way that writes nothing to it, and write only to a temporary directory. An agent that runs a modified copy first checks that the copy's code is what runs, as an editable install imports the original instead. They leave aside what the project's formatters and linters already check, and a bug that one input triggers in a few lines, which /code-review finds.

## The six principles

One agent per principle, run in parallel. Each receives the context file, the text of its principle below, and what its level lets it report. Each reports every finding with its place, its evidence (a quote, a run, a counterexample), the rule of the CLAUDE.md it breaks if it breaks one, what leaving it costs, and a fix with its own cost. A finding without evidence is dropped. A problem that answers another principle's question more directly gets one line naming that principle, without an investigation of its own. A choice the code's comments or the CLAUDE.md justify is not a finding, unless the evidence shows that its reason no longer holds.

1. **Correct**: the design lets the code do what it says.
   Does each part do what its documentation says? Do the parts' contracts leave room for a wrong result? Which class of inputs does a contract leave unhandled? Where it mirrors the behavior of something else, where does it depart from it, and is each departure known?
2. **Safe when wrong**: every uncertainty, every failure and every input it cannot trust goes the cautious way, and shows.
   Where the code cannot tell, which way does it decide, and is that the cautious way? Is any case left as a silent gap? Which inputs come from whom, and what can a malformed or hostile one make it do? Which properties must hold for every input, and do they? When it fails, can its user tell why?
3. **Proportionate**: each mechanism serves a real use, at a cost in line with what it brings.
   Which uses does it serve, and how often do they occur, by what the CLAUDE.md or the user says; marked as unmeasured otherwise? What does it cost in code, tests, dependencies, run time and wrong answers? Is it general enough for plausible uses, without serving uses no one will have? What does the change add to the code and the tests, and what does it remove? Could the same behavior take less?
4. **Well divided**: each part has one responsibility and exposes little, each fact and each way of solving a problem one home, dependencies point one way, and a foreseeable change touches one place.
   Does a part depend on more of another than it exposes? Is a fact, or a way of solving one problem, written in two places? Is a special case laid on shared code where the shared code should change? What must be touched to add the next foreseeable thing?
5. **Understandable**: code, names, documentation and messages say what is true now, and enough of it, to a reader without the history.
   Can a reader follow a decision from input to output? Do names say what they denote? Does anything describe a former state? Does a message tell its reader what happened and what to do? Can a newcomer install, configure and use it from its documentation alone, and does the change update what it makes wrong or incomplete?
6. **Verifiable and operable**: each part can be tested alone, tests pin the behavior and are deterministic; the software works where it runs.
   Would each test fail if the behavior it names changed? Does each test pin a behavior no other test pins, by the code it alone runs or by an outcome it alone checks? Could fewer tests keep every line and branch covered and every outcome checked? Does any test depend on time, the machine or another test? Is any behavior untested? What does the code cost where it runs most? What happens under concurrency, on another platform or with another version of a dependency? Do files, configuration and interfaces written by an earlier version still load? Is each dependency maintained and pinned, and does the CI run the tests on every platform the project targets?

## Checking the gravest findings

In this order:
1. Merge the findings that name the same place or mechanism into one entry, under the principle whose question it answers most directly, naming the other principles it touches.
2. Give the findings the level names (see Levels) to a second agent per principle, which tries to refute each one. Keep a finding only if it survives, and say how it was checked.
3. Apply the cap of the level or of `--max-findings` to what survives.

## Report

A finding that sets two principles against each other is reported as a choice for the user, with the side the principle that comes first in the list above favors.

One entry per place or mechanism, grouped by principle in the order of the list above, and within a principle ranked by what leaving it costs: the principle, the place, the evidence, the rule broken if any, the cost, the fix and its cost. Then one line per principle on what was found sound, so that the user sees what the review covered, and the list of earlier problems. Past the cap of the level or of `--max-findings`, say how many findings were left out.

End with the fixes to make first, ranked by what leaving each costs, whatever its principle: the order of the principles settles a conflict between two of them, not which finding matters most. Without `--fix`, ask which to make.

## Fixing

With `--fix`, after the report, apply its fixes one at a time, ranked by what leaving each costs, whatever its principle: rebuild what a fix affects and run the relevant tests before the next. A fix of a principle 1 or 2 finding starts with a test that fails, kept as a regression test. Leave out a fix the report gives a large cost (one that moves a responsibility between parts or changes an interface), a finding reported as a choice for the user, and a fix that touches a file with an unsaved Emacs buffer. End with what was applied, what was left out and why, and the output of any failing test. `--fix` applies to the working tree: with a PR or a branch other than the one checked out as target, say so and only report.
