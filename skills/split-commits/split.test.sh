#!/usr/bin/env bash
# What each action of split.sh, next to this file, does: one function per
# behavior, named after it. Each starts from a repository holding a.c, and
# foo.c of lines 1 to 20, and a change in two commits:
#   the first commit  edits a.c;
#   the rest          edits line 20 of foo.c and adds new.c.
# Running this file tests them.
set -u

main() {
  script=$(cd "$(dirname "$0")" && pwd)/split.sh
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

test_save_takes_the_untracked_files() {
  split_saved
  expect_in_state todo new.c
}

test_save_prints_the_change() {
  split_saved
  expect_printed ' a.c '
  expect_printed ' foo.c '
}

test_save_refuses_while_the_rest_is_on_the_shelf() {
  split_on_shelf
  split save
  expect_refused
}

test_save_records_a_resolution() {
  split_on_shelf
  user_changes_the_rest_s_line
  split unshelve
  line_20_of_foo "the resolution"
  git add foo.c
  split save
  expect_in_state todo foo.c "the resolution"
  expect_phase none
}

test_show_writes_nothing() {
  split_on_shelf
  local before
  before=$(git for-each-ref refs/split)
  split show
  expect [ "$(git for-each-ref refs/split)" = "$before" ]
}

test_show_reports_a_carve_cut_short() {
  split_saved
  carve_the_first_commit
  split show
  expect_printed 'carve cut short'
  expect_printed ' foo.c '
}

test_shelve_prints_the_place_of_the_commit_in_the_plan() {
  split_saved
  carve_the_first_commit
  split shelve
  expect_printed 'commit 1 of 2, 1 to follow: [ ] the first commit'
}

test_shelve_lists_the_new_files_to_git_add() {
  split_on_shelf_with_a_new_file
  expect_printed 'new files to git add:'
  expect_printed 'new.c'
}

test_shelve_prints_the_rest() {
  split_on_shelf
  expect_printed ' foo.c '
  expect_printed ' new.c '
  expect_not_printed ' a.c '
}

test_a_fix_made_before_shelve_is_undone_by_unshelve() {
  split_saved
  carve_the_first_commit
  echo "a fix" > a.c
  split shelve
  split unshelve
  expect_file_holds a.c "the first commit"
  expect_not_file_holds a.c "a fix"
}

test_done_marks_the_first_open_line_of_the_plan() {
  split_on_shelf
  commit_the_prepared_commit
  split done
  expect_plan_line '^\[x\] [0-9a-f]* the first commit$'
  expect_plan_line '^\[ \] the rest$'
}

test_done_refuses_before_a_commit() {
  split_on_shelf
  split done
  expect_refused
}

test_done_refuses_a_head_that_changes_none_of_the_prepared_files() {
  split_on_shelf
  echo "someone else's work" > other.c
  git add other.c
  git commit -qm "someone else's work"
  split done
  expect_refused
}

test_done_prints_the_user_edits_since_shelve() {
  split_on_shelf
  user_edits_the_prepared_commit
  commit_the_prepared_commit
  split done
  expect_printed ' a.c '
}

test_done_reports_a_new_file_left_out_of_the_commit() {
  split_on_shelf_with_a_new_file
  git commit -qam "the first commit"
  split done
  expect_printed 'left untracked'
  expect_printed 'new.c'
}

test_done_reports_staged_changes() {
  split_on_shelf
  commit_the_prepared_commit
  user_edits_the_prepared_commit
  git add a.c
  split done
  expect_printed 'staged changes'
}

test_unshelve_keeps_the_user_edits() {
  split_on_shelf
  user_edits_the_prepared_commit
  split unshelve
  expect_file_holds a.c "the user's fix"
  expect_file_holds foo.c "the rest's line"
  expect_file_holds new.c "a new file of the rest"
}

test_unshelve_saves_the_working_tree_in_backup() {
  split_on_shelf
  user_edits_the_prepared_commit
  split unshelve
  expect_in_state backup a.c "the user's fix"
}

test_unshelve_unstages_everything() {
  split_on_shelf
  user_edits_the_prepared_commit
  git add a.c
  split unshelve
  expect [ -z "$(git diff --cached --name-only)" ]
}

test_unshelve_stops_on_a_conflict() {
  split_on_shelf
  user_changes_the_rest_s_line
  split unshelve
  expect_phase merging
  expect [ -n "$(git ls-files --unmerged foo.c)" ]
}

test_unshelve_applies_nothing_when_a_file_of_the_rest_is_missing() {
  split_on_shelf
  rm foo.c
  split unshelve
  expect_refused
  expect_phase shelved
}

test_unshelve_refuses_to_exclude_the_old_path_of_a_renamed_file() {
  split_renaming_foo_on_shelf
  rm foo.c
  split unshelve --exclude foo.c
  expect_refused
  expect_printed 'exclude bar.c'
}

test_unshelve_excludes_a_renamed_file_by_its_new_path() {
  split_renaming_foo_on_shelf
  rm foo.c
  split unshelve --exclude bar.c
  expect_phase merging
}

test_unshelve_refuses_to_exclude_a_path_the_rest_does_not_change() {
  split_on_shelf
  split unshelve --exclude a.c
  expect_refused
}

test_unshelve_completes_the_split_when_the_rest_is_empty() {
  split_saved
  split shelve
  commit_the_prepared_commit
  split unshelve
  expect_printed 'the split is complete'
}

test_unshelve_warns_when_the_plan_outlives_the_rest() {
  split_saved
  split shelve
  commit_the_prepared_commit
  split done
  split unshelve
  expect_printed 'still has [ ] lines'
}

test_unshelve_warns_when_the_rest_outlives_the_plan() {
  split_saved
  record_plan "[ ] the first commit"
  carve_the_first_commit
  split shelve
  commit_the_prepared_commit
  split done
  split unshelve
  expect_printed 'no [ ] line left'
}

test_drop_refuses_while_the_rest_is_on_the_shelf() {
  split_on_shelf
  split drop
  expect_refused
}

test_drop_discard_deletes_the_split_and_leaves_the_working_tree() {
  split_on_shelf
  user_edits_the_prepared_commit
  local before
  before=$(working_tree_digest)
  split drop --discard
  expect [ -z "$(git for-each-ref refs/split)" ]
  expect [ "$(working_tree_digest)" = "$before" ]
}

test_options_go_only_with_their_action() {
  split_saved
  split save --discard
  expect_usage_error
  split drop --exclude a.c
  expect_usage_error
}

# The states of the split.

split_saved() {
  repository
  echo "the first commit" > a.c
  line_20_of_foo "the rest's line"
  echo "a new file of the rest" > new.c
  split save
  record_plan "[ ] the first commit" "[ ] the rest"
}

split_on_shelf() {
  split_saved
  carve_the_first_commit
  split shelve
}

# A split whose first commit also adds new.c, on the shelf.
split_on_shelf_with_a_new_file() {
  split_saved
  git checkout HEAD -- foo.c
  split shelve
}

# A split whose rest renames foo.c to bar.c, on the shelf.
split_renaming_foo_on_shelf() {
  repository
  echo "the first commit" > a.c
  mv foo.c bar.c
  split save
  git checkout HEAD -- foo.c
  rm bar.c
  split shelve
}

repository() {
  cd "$(mktemp -d "$workdir/repository.XXXXXX")"
  git init -q
  echo a > a.c
  seq 1 20 > foo.c
  git add a.c foo.c
  git commit -qm base
}

# The steps of the protocol.

carve_the_first_commit() {
  git checkout HEAD -- foo.c
  rm new.c
}

record_plan() {
  printf '%s\n' "$@" | "$script" plan t >/dev/null
}

commit_the_prepared_commit() {
  git add -A
  git commit -qm "the first commit"
}

user_edits_the_prepared_commit() {
  echo "the user's fix" >> a.c
}

user_changes_the_rest_s_line() {
  line_20_of_foo "the user's line"
}

line_20_of_foo() {
  { seq 1 19; echo "$1"; } > foo.c
}

# Run split.sh's action `$1` on the split `t`, keeping its exit status and
# its output, standard error included.
split() {
  output=$("$script" "$1" t "${@:2}" 2>&1)
  status=$?
}

# The expectations.

expect_refused() {
  expect [ "$status" = 1 ]
}

expect_usage_error() {
  expect [ "$status" = 2 ]
}

expect_printed() {
  expect grep -qF -- "$1" <<<"$output"
}

expect_not_printed() {
  expect_not grep -qF -- "$1" <<<"$output"
}

# Expect the phase `$1`: shelved, merging or none.
expect_phase() {
  case $1 in
    shelved | merging)
      expect is_set "refs/split/t/$1"
      ;;
    none)
      expect_not is_set refs/split/t/shelved
      expect_not is_set refs/split/t/merging
      ;;
    *)
      echo "unknown phase: $1" >&2
      exit 2
      ;;
  esac
}

# Expect the state `$1` to hold the file `$2`, with the line `$3` if given.
expect_in_state() {
  if [ $# -eq 3 ]; then
    expect grep -qxF -- "$3" <<<"$(git show "refs/split/t/$1:$2")"
  else
    expect git cat-file -e "refs/split/t/$1:$2"
  fi
}

expect_file_holds() {
  expect grep -qxF -- "$2" "$1"
}

expect_not_file_holds() {
  expect_not grep -qxF -- "$2" "$1"
}

expect_plan_line() {
  expect grep -q -- "$1" <<<"$(git log -1 --format=%b refs/split/t/todo)"
}

is_set() {
  git rev-parse --verify --quiet "$1" >/dev/null
}

working_tree_digest() {
  git status --porcelain
  cat a.c foo.c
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
