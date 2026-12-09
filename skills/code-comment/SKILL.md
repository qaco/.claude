---
name: code-comment
description: Review or rework code comments, docstrings and test comments so that a reader who has not seen the change or the conversation understands them. Trigger when the user critiques a comment or asks to review, shorten, fix or remove one (e.g. "commentaire pas clair", "trop verbeux", "trop de commentaires", "ce commentaire sert à rien", "sans jargon", "pas au bon niveau d'abstraction", "revois ce commentaire"). Not for comments written while changing code, which the "Code comments" rules of the global CLAUDE.md cover.
---

The rules are the bullets of the "Code comments" section of the global CLAUDE.md. This skill says what they ask of each kind of comment, how to judge a word, and the checks to run before presenting a comment.

## Before writing: what kind of comment is it

A place gets a comment only when it passes the **needed** check below. When it does, the comment's job depends on where it sits:
- **declaration** (function, class, type): the contract, what a caller needs to know; the mechanism, where it needs a comment, goes in the body;
- **step** inside a body: the intent of that step;
- **branch** of an if/else or a dispatch: the case it handles, above that branch rather than in one block above the if/else;
- **condition** joining several tests with `&&` or `||`, each deciding something: a line above each test that needs one;
- **rewrite** of a pattern: "Rewrite `before` into `after` when `condition`", then why if the benefit is not local;
- **test case**:
  - the property of its input that the case exercises, and the outcome only when the test does not already show it (an error avoided, a crash that would happen); never restate the values the test spells out;
  - never how the code under test gets there inside, nor a reference to another case;
  - when why the case matters is not evident, say it in terms of the inputs met in practice;
  - in the file's existing format; for a FileCheck test, the "Comments" section of the filecheck-test skill sets the format;
- **constant or ordering**: what it is and why this value or this order;
- **TODO**: the work to do and its reason, never its history ("still", "no longer", "for now");
- **file or script header**: its role, and any contract a caller could not guess.

## Judging a word

Jargon is a sense, not a word. The reader maintains this code: they know the language, the domains the code works in (SQL, for code that builds queries) and the notions the project's declarations define. A word in a sense that reader knows is plain: keep it when the comment needs the notion, and drop the notion otherwise. A word in another specialized sense, such as a label coined while writing the code or a notion of a domain the code does not work in, is replaced by what it means. A notion the project introduces is defined once, at the declaration that introduces it; other comments use it without defining it again. A paraphrase longer or vaguer than the term it replaces is worse than the term. An identifier containing an abbreviation does not make the abbreviation known. A word is not kept because the version being fixed used it.

## Before presenting a comment

A one-line comment on a simple step only needs the **needed** and **reading** checks below. Every other comment gets all the checks: a declaration, a test comment, a comment of several lines, a comment that states a value or a claim, and any comment after a critique.

Check, for that comment:
- **needed**: remove the comment and reread the lines; if a maintainer would read them right, use them right and change them safely without it, drop it, propose a rename when a name would say what it explained, and stop there;
- **why**: when the reason for these lines, or for how they are written, is not evident from the code, find the clause that gives it; if there is none, add one;
- **terms**: find every word used in a specialized sense, and judge it as "Judging a word" says;
- **claims**: confirm each fact the comment states by reading the code it describes (the callee, the condition, the type), by running it, or from its documentation; when it cannot be confirmed, state it with what it rests on, or drop it;
- **length**: cut the ideas the reader does not need; a comment that replaces a shorter one stays longer only if the user asked for more. Keep the reason the **why** check asked for, the words that link the remaining ideas, and any step the reader needs to check a value or an outcome the comment states. A value the comment states keeps the operation that produces it, with its operands, not only its name;
- **reading**: a step comment starts from what its lines do, a declaration from its contract; read each sentence alone, once: if it needs a second reading, or if a connector, a verb or the antecedent of a reference went missing, or a noun phrase stands for a clause, rewrite it as a full sentence.

Then revise the comment, and read it against each bullet of "Code comments", as someone who sees only the file, not the diff nor the conversation.

## When the user critiques a comment

Find the bullet the critique falls under, fix that trait, then check the whole comment again: a fix often brings a new term or a new claim that breaks another bullet. Rewrite from what the lines do rather than by editing the rejected wording, whose terms tend to survive.

## Examples

`examples.md`, next to this file, holds rejected comments and their accepted rewrites, grouped by the bullet they break, each with the trait that was wrong. Read it after a critique, or when unsure how a bullet applies to the comment at hand. Take the trait they show, never their wording or their domain.
