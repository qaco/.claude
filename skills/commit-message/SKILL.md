---
name: commit-message
description: Write or reword a commit message for the user to commit. Trigger when asked for a commit message or subject, for staged changes, the working tree or a given diff (e.g. "quel message de commit", "message de commit pour le staged", "commit message for this diff", "plus court", "plus général").
---

The user commits; this skill only drafts the message.

- **Read the changes the user names first**: `git diff --cached` for what is staged, `git diff` for the working tree, or the diff or commit given. Base the message on that diff, not on the conversation.
- **A one-line subject only**, in the repository's style (read `git log --oneline -10`), with no body unless the user asks: the user writes their own bodies.
- **At most 70 characters**: count them before giving the subject, and say the count.
- **Cover every change in the diff**, at the level of generality the subject allows; when the changes are too diverse for one subject, say so and suggest splitting the commit.
- Give the subject in a code block, then one line per change saying which part of the subject covers it.
