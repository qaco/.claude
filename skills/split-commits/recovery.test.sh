#!/usr/bin/env bash
# Inspect and recover a split by hand, with plain git. Each recipe below holds
# the commands to type, from the top level of the repository, with `$split`
# standing for refs/split/<name> and `$1`, `$2` for what the recipe names.
# Running this file tests them on a repository holding a.c, and foo.c of lines
# 1 to 20, and a change in two commits:
#   the first commit  edits a.c;
#   the rest          edits line 20 of foo.c and adds new.c.
set -u

main() {
  script=$(cd "$(dirname "$0")" && pwd)/split.sh
  split=refs/split/t
  workdir=$(mktemp -d)
  trap 'rm -rf "$workdir"' EXIT
  unset $(git rev-parse --local-env-vars)
  export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
  export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.com
  export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.com
  local tests test failures
  tests=$(declare -F | cut -d ' ' -f 3 | grep '^test_')
  for test in $tests; do
    run_test "$test" >"$workdir/$test.out" 2>&1 &
  done
  wait
  for test in $tests; do
    cat "$workdir/$test.out"
  done
  failures=$(cat "$workdir"/*.out | grep -c '^FAIL')
  echo "$failures failure(s)"
  [ "$failures" -eq 0 ]
}

# Run the test `$1`, in the background subshell that runs it in parallel with
# the others, and print PASS when none of its expectations failed.
run_test() {
  failures=0
  "$1"
  if [ "$failures" = 0 ]; then
    echo "PASS $1"
  fi
}

# The recipes.

# List the splits; a `shelved` or `merging` ref gives the phase.
list_splits() {
  git for-each-ref refs/split
}

# Read the plan; its `[x]` lines are the commits made.
read_plan() {
  git log -1 --format=%b "$split/todo"
}

# Inspect the state `$1` (todo, next or backup): its files, its diff against
# HEAD, and its file `$2`.
inspect_state() {
  git show --stat "$split/$1"
  git diff HEAD "$split/$1"
  git show "$split/$1:$2"
}

# See the rest of the change.
show_rest() {
  git diff --stat "$split/next" "$split/todo"
}

# See the former values of the state `$1`, kept 30 days by default.
show_former_values() {
  git reflog show "$split/$1"
}

# Undo the last save of the state `$1`.
undo_last_save() {
  git update-ref "$split/$1" "$split/$1@{1}"
}

# Get the working tree back as it was before the last `unshelve`: restore it,
# then delete the files the rest added.
restore_backup() {
  git restore --source="$split/backup" --worktree -- .
  git diff -z --name-only --diff-filter=A "$split/backup" "$split/todo" |
    xargs -0 rm -f --
}

# Make the working tree `todo`, overwriting the edits made since.
restore_todo() {
  git restore --source="$split/todo" --worktree -- .
}

# Apply the rest, keeping the working tree's edits, as `unshelve` does. The
# options keep the user's git settings out of the patch.
apply_rest() {
  git add -A
  git diff --binary --no-color --no-ext-diff --no-textconv --no-relative \
    --submodule=short --unified=3 --find-renames --src-prefix=a/ \
    --dst-prefix=b/ "$split/next" "$split/todo" |
    git apply --3way --index --whitespace=nowarn
  git restore --staged -- .
}

# List the states `drop` deleted, with their message, until garbage collection
# removes them: by default, those saved more than two weeks earlier can go at
# any time.
list_deleted_states() {
  git fsck --connectivity-only --unreachable --no-reflogs |
    grep '^unreachable commit ' | cut -d ' ' -f 3 |
    xargs git log --no-walk --format='%H %s'
}

# Name the deleted state `$2`, found by `list_deleted_states`, as the state
# `$1` again.
name_state_again() {
  git update-ref "$split/$1" "$2"
}

# The tests.

test_list_splits() {
  split_on_shelf
  expect_listed "$split/todo" "$(list_splits)"
  expect_listed "$split/shelved" "$(list_splits)"
}

test_read_plan() {
  split_saved
  record_plan "[ ] the first commit" "[ ] the rest"
  expect [ "$(read_plan)" = "$(printf '[ ] the first commit\n[ ] the rest')" ]
}

test_inspect_state() {
  split_saved
  local inspection
  inspection=$(inspect_state todo new.c)
  expect_listed ' foo.c ' "$inspection"
  expect_listed "+the rest's line" "$inspection"
  expect_listed "a new file of the rest" "$inspection"
}

test_show_rest() {
  split_on_shelf
  expect_listed ' foo.c ' "$(show_rest)"
  expect_listed ' new.c ' "$(show_rest)"
  expect_not_listed ' a.c ' "$(show_rest)"
}

test_show_former_values() {
  split_saved
  record_plan "[ ] the first commit"
  expect [ "$(show_former_values todo | wc -l | tr -d ' ')" = 2 ]
}

test_undo_last_save() {
  split_saved
  record_plan "[ ] the first commit"
  undo_last_save todo
  expect [ -z "$(read_plan)" ]
}

test_restore_backup() {
  split_on_shelf
  user_edits_the_prepared_commit
  "$script" unshelve t >/dev/null
  restore_backup
  expect_file_holds a.c "the user's fix"
  expect_not_file_holds foo.c "the rest's line"
  expect [ ! -e new.c ]
}

test_restore_todo() {
  split_on_shelf
  user_edits_the_prepared_commit
  restore_todo
  expect_not_file_holds a.c "the user's fix"
  expect_file_holds foo.c "the rest's line"
  expect_file_holds new.c "a new file of the rest"
}

test_apply_rest_leaves_the_working_tree_as_unshelve_does() {
  local by_hand by_script
  split_on_shelf
  user_edits_the_prepared_commit
  apply_rest 2>/dev/null
  by_hand=$(working_tree_digest)
  split_on_shelf
  user_edits_the_prepared_commit
  "$script" unshelve t >/dev/null
  by_script=$(working_tree_digest)
  expect [ "$by_hand" = "$by_script" ]
}

test_find_deleted_state() {
  split_on_shelf
  local todo
  todo=$(git rev-parse "$split/todo")
  "$script" drop t --discard >/dev/null
  expect_listed "$todo split state $split/todo" "$(list_deleted_states 2>/dev/null)"
  name_state_again todo "$todo"
  expect [ "$(git rev-parse "$split/todo")" = "$todo" ]
}

# The states of the split.

split_saved() {
  cd "$(mktemp -d "$workdir/repository.XXXXXX")"
  git init -q
  echo a > a.c
  seq 1 20 > foo.c
  git add a.c foo.c
  git commit -qm base
  echo "the first commit" > a.c
  { seq 1 19; echo "the rest's line"; } > foo.c
  echo "a new file of the rest" > new.c
  "$script" save t >/dev/null
}

split_on_shelf() {
  split_saved
  git checkout HEAD -- foo.c
  rm new.c
  "$script" shelve t >/dev/null
}

record_plan() {
  printf '%s\n' "$@" | "$script" plan t >/dev/null
}

user_edits_the_prepared_commit() {
  echo "the user's fix" >> a.c
}

working_tree_digest() {
  git status --porcelain
  cat a.c foo.c new.c 2>/dev/null
}

# The expectations.

# Expect the text `$2` to hold the line part `$1`.
expect_listed() {
  expect grep -qF -- "$1" <<<"$2"
}

expect_not_listed() {
  expect_not grep -qF -- "$1" <<<"$2"
}

expect_file_holds() {
  expect grep -qxF -- "$2" "$1"
}

expect_not_file_holds() {
  expect_not grep -qxF -- "$2" "$1"
}

expect() {
  if ! "$@" >/dev/null 2>&1; then
    fail "$*"
  fi
}

expect_not() {
  if "$@" >/dev/null 2>&1; then
    fail "not $*"
  fi
}

# Report the failed expectation `$1` under the name of the test that made it.
fail() {
  local frame
  for frame in "${FUNCNAME[@]}"; do
    case $frame in
      test_*) break ;;
    esac
  done
  echo "FAIL $frame: $1"
  failures=$((failures + 1))
}

main "$@"
