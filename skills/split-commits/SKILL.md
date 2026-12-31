---
name: split-commits
description: Split a change into one-logical-change commits, one at a time, the rest waiting in git.
disable-model-invocation: true
---

# Split a change into commits, one at a time

The user approves a list of commits. You then prepare them one at a time in the working tree, while the rest of the change waits in git, and the user reviews and commits each one. Everything lives in git, so the user can stop at any step, resume in another session, or recover by hand.

Two files next to this one hold the details; read them only when needed, and run them to test the skill:
- `split.test.sh`: what each action of `split.sh` does, one minimal function per behavior, named after it;
- `recovery.test.sh`: how to inspect and recover a split with plain git, one function per recipe.

## Roles

- The user commits. You never run `git commit`, `git stash` or `git update-ref`.
- You run `split.sh` yourself once the user asks for the split or its next step, in any words, and `drop` only once the user confirms it.
- You design the split, carve and verify each commit, and stop at each one.
- Speak to the user of the plan, the commits and the rest, not of the refs the script saves, unless they need to recover a split by hand with git.

## The script and its states

Run `split.sh`, next to this file, by its full path: `<this directory>/split.sh <action> <name>`. It saves each state as a commit under `refs/split/<name>/`, written `<split>` below:
- **`todo`**: the whole change left to commit, with the plan in its message;
- **`next`**: the commit being prepared; the diff from `next` to `todo` is the **rest**, **on the shelf** while a commit is prepared;
- **`backup`**: the working tree before the last `unshelve`.

For each commit: **carve** it, that is leave only its changes in the working tree; `shelve`; the user commits; `done`; `unshelve`. Then `drop` at the end. The phase is a `shelved` ref while the rest is on the shelf, a `merging` ref while `unshelve` is stopped, neither while the working tree holds the whole rest. `show` prints the plan and the phase.

## What makes a good commit

A commit holds **one logical change**, which its subject states without "and", in the project's vocabulary, with no word that names something else there. A reviewer can read it and the user can revert it without the others.
- Cut where both sides stand on their own: the earlier commit builds, passes the tests and makes sense alone, so a new type or interface comes with a user; reverting the later one leaves the earlier intact.
- Two changes that pass this test go to separate commits, even for the same goal.

From this rule:
- **Behavior and NFC never share a commit.** Behavior is what a user or another program observes: a tool's output, the generated code. Before calling a commit NFC, check that every behavior change of the split can stay out of it without transition code.
- **Order by what each commit makes possible**: removing a consumer comes before removing what only fed it.
- **A comment changes with the commit that makes it false.**
- **Keep transition code minimal**: when an early commit keeps something a later one removes, say what, which commit removes it, what it buys (coverage, an NFC proven by the existing tests) and what the alternatives cost.

## Steps

### 1. Propose the split

1. **List the commits** before touching anything, each with:
   - its subject, its content and why the frontier falls there;
   - behavior or NFC, saying so when a behavior change cannot leave an NFC commit without transition code;
   - why it is not cut further, and, when it brings nothing alone, why it is not merged with the commit that uses it.
2. **Show the files the split will save** (`git status --short`), so that one approval covers both.
3. **Ask for the split's name**, in the same message, in kebab case: propose the branch's name (`git branch --show-current`, `/` turned into `-`), or a name after the change when `HEAD` is detached. The refs are shared by every worktree: say so when `git for-each-ref refs/split` already lists that name.
4. **Stop until the user approves the list and the name.** Before that, change nothing in the working tree and run no `split.sh` action. Present a revised list whole: an earlier approval does not carry over.

### 2. Save the change

1. **Format** the change as the repository requires.
2. **Save**: `split.sh save <name>`, then check that the stat it prints lists every changed file.
3. **Record the plan**: `split.sh plan <name>`, from a heredoc with a quoted delimiter:
   - one line per commit, in order: `[ ] <subject> (behavior|NFC): <its content in a few words>`;
   - then any transition code, and which commit removes it.

### 3. Prepare the next commit

Carve and shelve in one go, without handing over to the user: ask any question before carving or after `shelve`.

1. **Find the next commit**: the first `[ ]` line of the plan; when this session does not hold the plan, `split.sh show <name>` prints it.
2. **Carve it**; the last commit needs no carving.
   - Remove what later commits hold by editing, or with `git checkout HEAD -- <paths>` for whole files.
   - Delete the files only later commits add, which `git checkout` leaves.
   - Add only the transition code the plan names.
   - Take content back from `git show <split>/todo:<path>`, never from notes or temporary files.
3. **Shelve before verifying**, since `unshelve` undoes a fix made before `shelve`: `split.sh shelve <name>`, then check that the stat it prints, the rest, holds the files of the later commits.
4. **Verify**: the commit builds and passes the tests the repository names for its files. Fix failures in the working tree.
   - *NFC*: compare the output of the repository's tools with the parent's (the commit just made, or `HEAD` for the first), with its comparison tools if any; comparing with `todo` proves nothing when a later commit changes behavior.
   - *When the build overwrites the parent's tools*: copy them before rebuilding.
5. **Stop with a short report**:
   - what `shelve` printed: the commit's place in the plan, how many follow, and the new files to `git add`;
   - subject ready to paste, behavior or NFC, files touched;
   - what the commit means, to review it without the plan: what was wrong or missing, what it changes, what later commits build on it; for behavior, an input and what the code does with it before and after; for NFC, what changes shape and what that enables;
   - for transition code, a sentence for the commit message saying a later commit replaces it;
   - the verification in one line, with any failure and its output;
   - fixes made after `shelve` and conflicts resolved.

### 4. Go on to the next commit

Once the user has committed (amended or not) and asks for the next one:

1. **Mark the commit made**: `split.sh done <name>`. When it refuses, ask: either the user has not committed yet, or a pull or a rebase moved `HEAD`.
2. **Read what `done` reports**:
   - *Edits since shelve*: summarize them in one line, your fixes and the user's edits. When they remove, rename or hide a name, `git grep <name> <split>/todo`, since a new file of the rest using it breaks without a conflict. When the user took something out of the commit, ask whether it is dropped or deferred, since the rest lacks it, and put a deferred part back before `unshelve`, from `git show <split>/next:<path>`.
   - *New files left untracked*: suggest `git add` and `git commit --amend`.
   - *Staged changes*: they lose their staging, not their content, at `unshelve`: warn the user and wait.
   - *Changes in the working tree*: for one that no report has classified yet, ask whether it is kept out of the split (a debug print, a local setting), which you leave, never carve away and name in every report, or new work to split, which you add to the split instead of going on.
3. **Take the rest off the shelf**: `split.sh unshelve <name>`. When it stops, handle the stop before carving:
   - *Conflicts*: keep both sides of a file when nothing is lost, with the file and its resolution in one line of the next report. When they pull apart, one undoing, replacing or voiding the other (a function the user renamed and the rest deletes), show both versions and your resolution, and wait. Then `git add` each file, build and run the tests the repository names for them, and `split.sh save <name>`.
   - *Nothing applied*: one side deleted or renamed a file the other changed. Show the user both sides and ask, unless the plan deletes the file and the user's change is committed: then delete it and say so in the next report. Then `split.sh unshelve <name> --exclude <path>`, apply the decision to that file, the rest's version being `git show <split>/todo:<path>`, and `split.sh save <name>`.
4. **Go on**:
   - *The split is complete*, as `unshelve` says: offer `split.sh drop <name>`.
   - *`unshelve` says the rest and the plan disagree*: ask whether the difference is new work or changes kept aside.
   - Otherwise, prepare the next commit.

## Other requests

- *"Let's resume the split"*, in a new session:
  - find the split with `git for-each-ref refs/split`, then `split.sh show <name>`;
  - when `show` reports a working tree that differs from `todo`, by a carve cut short, bring the missing part back with `git checkout <split>/todo -- <paths>`;
  - go on from the phase `show` gives.
- *"Bring the rest back", "Abandon the split"*: `split.sh unshelve <name>`; to abandon, then offer `drop`, which leaves the rest in the working tree.
- *"Add this to the split", "Merge these two commits", "Change the plan"*:
  - for new work, `split.sh unshelve <name>` when a commit is prepared, `split.sh save <name>` otherwise;
  - revise the plan with the same rules, keeping the `[x]` lines, get it approved, and record it with `split.sh plan <name>`;
  - when the rest is in the working tree, or the revision changes the prepared commit, carve the next commit again, after `split.sh unshelve <name>` if the rest is on the shelf, keeping the user's rework and asking when a change could go either way.
- *"Split this commit"*: the user brings its changes back uncommitted with `git reset HEAD~`, if needed after `git rebase -i` to move an older commit last; then propose the split.
- *"I need to fix a commit already made"*: the user fixes it, at a moment when the rest is on the shelf: after committing the prepared commit, and before asking for the next one.
  - Tell them so: they can then run `git commit --amend`, or `git rebase -i`, with `--autostash` when changes are kept aside.
  - When they ask while the rest is in the working tree, prepare the next commit first: they fix the older one at that stop.

## Habits

- **Untracked files**: saves (`save`, `shelve`, `unshelve`) take them all; check each with `git status --short` before, and ask only about one that seems unrelated (a log, a scratch file).
- **Keep it light**: read diffs as `--stat` or `--name-only`, opening a hunk only to decide where it goes; edit line by line only the files two commits share; read one file of a state with `git show <split>/<state>:<path>`, never a whole state; from builds and tests, keep the summary lines.
