---
name: pr-description
description: Write or reword a pull request description for the user to post. Trigger when asked for a PR description, title or summary of a branch's changes (e.g. "description de PR", "écris la PR", "PR description for this branch").
---

The user opens and edits pull requests; this skill only drafts the text.

- **Read the changes first**: `git diff <base>...HEAD` and `git log <base>..HEAD`, `<base>` being the PR's base (the parent branch for a stacked branch).
- **One paragraph on a single line: exactly 3 sentences, at most 70 words, present tense**:
  1. *Context*: what happens today to one concrete example from the real case: a test input of the branch, or an input you ran; never one you only suppose reaches the changed code.
  2. *Gap*: what goes wrong on the same example (a wrong result, a limit, a cost).
  3. *Change*: what happens now instead, plus, in a few words, every case no longer handled (if none, say nothing); nothing else, even if the branch makes other refinements.
- **For a reader who uses the code but has never opened it**: say what happens to the example as they see it (input, output, what goes wrong), not the internal mechanism; plain words, short sentences, each idea once; explain or replace any term they may not know; simplify any sentence that needs a second reading.
- **Claim no more than the change guarantees**: don't generalize from the example, and don't cite as fixed a case it does not fix.
- **Leave out** what the diff shows (edge cases, helper or file names), tests, code, logs, causes and history.
- **Reply with the description alone**, ready to copy: nothing around it.
