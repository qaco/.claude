# Claude Code configuration

My `~/.claude`: instructions, settings, skills, and the configuration of hooks that hold the agent's tool calls to my rules.

## Setup

Needs `uv`, `make`, `git` and `jq` (the status line reads its input with it); `make setup` installs francis, which runs the hooks.

`settings.json` runs the hooks from `~/.claude`, so the repository must be checked out there. Claude Code has already created that directory, which `git clone` refuses: clone the repository elsewhere and let `make checkout-home` check it out in `~/.claude` and run `make setup` there. Move aside first any `CLAUDE.md` or `settings.json` of yours, which git will not overwrite; the first clone can be deleted afterwards.

The pre-commit hook, which [pre-commit](https://pre-commit.com) runs, refuses a commit whose staged configuration fails the checks: it sets the unstaged changes aside while `make check` runs. The CI runs `make check` on Linux for every push and pull request to `master`.

## Tuning

| To change                         | Edit                              |
|-----------------------------------|-----------------------------------|
| How the agent works and writes    | `CLAUDE.md`                       |
| Model, permissions, hooks         | `settings.json`                   |
| Commands denied, asked or allowed | `hooks/policy.toml`               |
| Text the agent may not write      | `hooks/text-rules/rules/*.yml`    |
| A skill                           | `skills/<name>/SKILL.md`          |
| The status line                   | `statusline-command.sh`           |
| What a commit is checked for      | `.pre-commit-config.yaml`         |

After a change to the policy or a text rule, add an example of the case it changes next to the existing ones; `make check` checks them all.
