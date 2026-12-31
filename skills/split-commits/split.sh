#!/usr/bin/env bash
# Save the states of a change being split into commits, at refs/split/<name>/.
#
# Usage: split.sh save|plan|show|shelve|done|unshelve|drop <name>
#                 [--exclude <path>]... [--discard]
#
# split.test.sh, next to this script, shows what each action does, and
# recovery.test.sh how to read and recover the states with plain git.
set -eu

main() {
  [ $# -ge 2 ] || usage
  local action=$1 name=$2 ref=refs/split/$2 top
  shift 2
  git check-ref-format "$ref/todo" || {
    echo "invalid split name: $name" >&2
    exit 2
  }
  # Only `unshelve` takes more arguments, `--exclude <path>` pairs, and `drop`,
  # a single `--discard`.
  case $action in
    unshelve)
      local index=1
      while [ $index -le $# ]; do
        if [ "${!index}" != --exclude ] || [ $index -eq $# ]; then
          usage
        fi
        index=$((index + 2))
      done
      ;;
    drop)
      if [ $# -gt 1 ] || { [ $# -eq 1 ] && [ "$1" != --discard ]; }; then
        usage
      fi
      ;;
    *)
      if [ $# -gt 0 ]; then
        usage
      fi
      ;;
  esac

  # `git apply` ignores the paths outside the current directory, and `git
  # rev-parse --git-path` answers relative to it: work from the top level.
  top=$(git rev-parse --show-toplevel)
  cd "$top"

  # A state saved or a rest applied over an unresolved conflict would take
  # its markers as content.
  case $action in
    save | shelve | unshelve) require_resolved ;;
  esac

  case $action in
    save) save "$ref" "$name" ;;
    plan) set_plan "$ref" ;;
    show) show "$ref" "$name" ;;
    shelve) shelve "$ref" "$name" ;;
    done) mark_done "$ref" ;;
    unshelve) unshelve "$ref" "$name" "$@" ;;
    drop) drop "$ref" "$name" "${1-}" ;;
    *) usage ;;
  esac
}

usage() {
  echo "usage: $0 save|plan|show|shelve|done|unshelve|drop <name>" \
    "[--exclude <path>]... [--discard]" >&2
  exit 2
}

# Exit with an error while the index holds an unresolved conflict.
require_resolved() {
  if [ -n "$(git ls-files -u)" ]; then
    echo "unresolved conflicts: resolve each file and 'git add' it first" >&2
    exit 1
  fi
}

# Save the working tree as `todo` of the split `$1` named `$2`, keeping the
# plan, and print what it holds against HEAD. Refuse while the rest is on the
# shelf: the working tree lacks it.
save() {
  local ref=$1 name=$2
  if is_set "$ref/shelved"; then
    echo "the rest is on the shelf: run '$0 unshelve $name'" >&2
    exit 1
  fi
  save_state "$ref/todo" "$(plan_of "$ref")"
  echo "saved, against HEAD:"
  git diff --stat HEAD "$ref/todo"
  if is_set "$ref/merging"; then
    git reset -q
    delete_ref "$ref/merging"
    echo "the resolution is saved; the changes are unstaged"
  fi
}

# Save the working tree as `next` of the split `$1` named `$2`, put the rest
# on the shelf, and print the commit's place in the plan, its new files to
# `git add`, and what the rest holds. The working tree may hold no change, to
# rework a commit already made.
shelve() {
  local ref=$1 name=$2 tree made open untracked
  require "$ref/todo"
  if is_set "$ref/shelved" || is_set "$ref/merging"; then
    echo "the rest is not in the working tree: run '$0 unshelve $name' or" \
      "'$0 save $name' first" >&2
    exit 1
  fi
  tree=$(worktree_tree)
  commit_state "$ref/next" "$tree" HEAD ""
  git update-ref "$ref/shelved" "$ref/next"
  echo "the rest is on the shelf; the working tree holds the commit being" \
    "prepared"
  made=$(plan_lines "$ref" '^\[x\] ')
  open=$(plan_lines "$ref" '^\[ \] ')
  if [ "$open" -gt 0 ]; then
    echo "commit $((made + 1)) of $((made + open)), $((open - 1)) to follow:" \
      "$(plan_of "$ref" | grep -m 1 '^\[ \] ')"
  fi
  untracked=$(new_files_left_untracked "$ref")
  if [ -n "$untracked" ]; then
    echo "new files to git add:"
    printf '%s\n' "$untracked"
  fi
  echo "the rest:"
  git diff --stat "$ref/next" "$ref/todo"
}

# Print how many lines of the plan of the split `$1` match the pattern `$2`.
plan_lines() {
  plan_of "$1" | grep -c -- "$2" || true
}

# Bring the rest of the split `$1` named `$2` back into the working tree,
# three-way, then save everything as `todo`, keeping the plan, and say when the
# rest and the plan's `[ ]` lines disagree. Further arguments are `--exclude
# <path>` pairs, passed to `git apply`.
unshelve() {
  local ref=$1 name=$2 plan report tree index path new_path
  shift 2
  require "$ref/todo"
  if ! is_set "$ref/shelved"; then
    echo "nothing is on the shelf: run '$0 save $name'" >&2
    exit 1
  fi
  # `git apply` ignores an `--exclude` that names no path of the patch, and
  # the patch names a renamed file by its new path only.
  index=2
  while [ $index -le $# ]; do
    path=${!index}
    if ! rest_changes "$ref" "$path"; then
      new_path=$(renamed_to "$ref" "$path")
      if [ -n "$new_path" ]; then
        echo "the rest renames $path to $new_path: exclude $new_path" >&2
      else
        echo "the rest does not change $path: nothing to exclude" >&2
      fi
      exit 1
    fi
    index=$((index + 2))
  done
  tree=$(worktree_tree)
  commit_state "$ref/backup" "$tree" HEAD ""
  plan=$(plan_of "$ref")

  # An empty rest after the last commit ends the split.
  if git diff --quiet --no-ext-diff "$ref/next" "$ref/todo"; then
    delete_ref "$ref/shelved"
    if [ "$tree" = "$(git rev-parse 'HEAD^{tree}')" ]; then
      echo "the rest is empty: the split is complete"
    else
      commit_state "$ref/todo" "$tree" HEAD "$plan"
      echo "the rest is empty; the working tree's changes are saved"
    fi
    if [ "$(plan_lines "$ref" '^\[ \] ')" -gt 0 ]; then
      echo "but the plan still has [ ] lines: the rest lacks their commits"
    fi
    return
  fi

  # `git apply --3way` works on the index, so stage the working tree first.
  # The options keep the user's diff and apply settings out of the patch.
  git add -A
  if report=$(git diff --binary --no-color --no-ext-diff --no-textconv \
    --no-relative --submodule=short --unified=3 --find-renames \
    --src-prefix=a/ --dst-prefix=b/ "$ref/next" "$ref/todo" |
    git apply --3way --whitespace=nowarn "$@" 2>&1); then
    git reset -q
    delete_ref "$ref/shelved"
    if [ $# -gt 0 ]; then
      # Saving now would lose the rest's version of the excluded paths:
      # finish like a conflict, with `save` once they are handled.
      git update-ref "$ref/merging" "$ref/todo"
      echo "the rest is back but for the excluded paths: handle them, then" \
        "run '$0 save $name'"
      return
    fi
    save_state "$ref/todo" "$plan"
    echo "the rest is back; the changes are unstaged"
    if [ "$(plan_lines "$ref" '^\[ \] ')" -eq 0 ]; then
      echo "but the plan has no [ ] line left to describe it"
    fi
    return
  fi

  # Show only the lines that say what failed, not one line per file applied.
  local noise="^(Applied patch .* cleanly\.|Falling back to |Checking patch )"
  printf '%s\n' "$report" | grep -v -E "$noise" >&2 || true
  if [ -n "$(git ls-files -u)" ]; then
    delete_ref "$ref/shelved"
    git update-ref "$ref/merging" "$ref/todo"
    echo "conflicts: resolve and 'git add' each file, then run" \
      "'$0 save $name'" >&2
  else
    git reset -q
    echo "nothing applied: git rejected the whole patch; decide what the" \
      "file it names becomes, then run '$0 unshelve $name --exclude" \
      "<path>'" >&2
  fi
  exit 1
}

# Record standard input as the plan held by `todo` of the split `$1`.
set_plan() {
  local ref=$1 plan
  require "$ref/todo"
  if [ -t 0 ]; then
    echo "give the plan on standard input" >&2
    exit 2
  fi
  plan=$(cat)
  if [ -z "$plan" ]; then
    echo "the plan is empty: nothing recorded" >&2
    exit 2
  fi
  write_plan "$ref" "$plan"
}

# Print the plan of the split `$1` named `$2`, then its phase. When the working
# tree should hold the whole rest, print how it differs from `todo`.
show() {
  local ref=$1 name=$2 tree
  require "$ref/todo"
  # The substitution drops the plan's trailing blank lines.
  printf '%s\n\n' "$(plan_of "$ref")"
  if is_set "$ref/merging"; then
    echo "phase: bringing the rest back stopped: resolve, then run '$0 save" \
      "$name'"
  elif is_set "$ref/shelved"; then
    echo "phase: the first [ ] commit is prepared in the working tree; the" \
      "rest is on the shelf"
  else
    echo "phase: the working tree holds the whole rest"
    tree=$(worktree_tree)
    if [ "$tree" != "$(git rev-parse "$ref/todo^{tree}")" ]; then
      echo "but differs from it, maybe by a carve cut short:"
      git diff --stat "$ref/todo" "$tree"
    fi
  fi
}

# Replace the first line of the plan of the split `$1` whose commit is not made
# yet ("[ ] <subject>...") by HEAD's hash and subject ("[x] <hash> <subject>"):
# the user may have committed under another subject. Refuse when nothing was
# committed since `shelve`, when HEAD changes none of the prepared commit's
# files, or when HEAD is already in the plan. Then report what the commit and
# the working tree hold beyond the prepared commit.
mark_done() {
  local ref=$1 hash subject plan line marked="" found=false
  require "$ref/todo" "$ref/next"
  if [ "$(git rev-parse HEAD)" = "$(git rev-parse "$ref/next^1")" ]; then
    echo "nothing was committed since the commit was prepared" >&2
    exit 1
  fi
  if ! head_shares_a_file_with_next "$ref"; then
    echo "HEAD changes none of the prepared commit's files: a pull or a" \
      "rebase may have moved it" >&2
    exit 1
  fi
  hash=$(git rev-parse --short=12 HEAD)
  subject=$(git log -1 --format=%s HEAD)
  plan=$(plan_of "$ref")
  if [ "${plan#*"[x] $hash "}" != "$plan" ]; then
    echo "$hash is already marked made in the plan" >&2
    exit 1
  fi
  while IFS= read -r line; do
    if ! $found && [ "${line#"[ ] "}" != "$line" ]; then
      line="[x] $hash $subject"
      found=true
    fi
    marked+="$line"$'\n'
  done <<<"$plan"
  if ! $found; then
    echo "every commit of the plan is already marked made" >&2
    exit 1
  fi
  write_plan "$ref" "$marked"
  report_commit "$ref"
}

# Report what HEAD and the working tree hold beyond the prepared commit of the
# split `$1`: the edits made since `shelve` on its files, its new files left
# untracked, the staged changes, and any other change.
report_commit() {
  local ref=$1 untracked staged status
  echo "edits since shelve on the prepared commit's files:"
  git diff --no-renames --name-only -z "$ref/next^1" "$ref/next" |
    xargs -0 git diff --stat "$ref/next" HEAD --
  untracked=$(new_files_left_untracked "$ref")
  if [ -n "$untracked" ]; then
    echo "new files of the prepared commit left untracked, out of HEAD:"
    printf '%s\n' "$untracked"
  fi
  staged=$(git diff --cached --name-only)
  if [ -n "$staged" ]; then
    echo "staged changes, which unshelve unstages:"
    printf '%s\n' "$staged"
  fi
  status=$(git status --short)
  if [ -n "$status" ]; then
    echo "changes in the working tree:"
    printf '%s\n' "$status"
  fi
}

# Succeed when HEAD changes one of the files the prepared commit of the split
# `$1` changes, or when that commit changes none.
head_shares_a_file_with_next() {
  local ref=$1 next_files head_files path
  next_files=$(git diff --no-renames --name-only "$ref/next^1" "$ref/next")
  head_files=$(git diff --no-renames --name-only HEAD^ HEAD)
  if [ -z "$next_files" ]; then
    return 0
  fi
  while IFS= read -r path; do
    if grep -qxF -- "$path" <<<"$head_files"; then
      return 0
    fi
  done <<<"$next_files"
  return 1
}

# Print the files the prepared commit of the split `$1` adds that the index
# does not track: `git commit -a` leaves them out.
new_files_left_untracked() {
  local ref=$1 path
  while IFS= read -r -d '' path; do
    if ! git ls-files --error-unmatch -- "$path" >/dev/null 2>&1; then
      echo "$path"
    fi
  done < <(git diff --no-renames --name-only -z --diff-filter=A \
    "$ref/next^1" "$ref/next")
}

# Delete the states and markers of the split `$1` named `$2`. With `$3`
# `--discard`, and only then, delete them while the rest is on the shelf.
drop() {
  local ref=$1 name=$2 option=$3 state
  require "$ref/todo"
  if is_set "$ref/merging"; then
    echo "bringing the rest back stopped midway: handle it, then run" \
      "'$0 save $name' first" >&2
    exit 1
  elif is_set "$ref/shelved"; then
    if [ "$option" != --discard ]; then
      echo "the rest is on the shelf: run '$0 unshelve $name' first, or" \
        "'$0 drop $name --discard' to discard it" >&2
      exit 1
    fi
  elif [ "$option" = --discard ]; then
    echo "the rest is in the working tree, not on the shelf: --discard" \
      "would leave it there; discard it there, then run '$0 drop $name'" >&2
    exit 1
  fi
  for state in todo next backup shelved merging; do
    delete_ref "$ref/$state"
  done
  if [ "$option" = --discard ]; then
    echo "the split $name is deleted, and its rest discarded"
  else
    echo "the split $name is deleted"
  fi
}

# Save the working tree as a commit at `$1`, with `$2` as its message's body.
# Refuse when the working tree has no change.
save_state() {
  local ref=$1 body=$2 tree
  tree=$(worktree_tree)
  if [ "$tree" = "$(git rev-parse 'HEAD^{tree}')" ]; then
    echo "the working tree has no change to save" >&2
    exit 1
  fi
  commit_state "$ref" "$tree" HEAD "$body"
}

# Replace the plan held by `todo` of the split `$1` by `$2`, keeping its tree
# and parent.
write_plan() {
  commit_state "$1/todo" "$1/todo^{tree}" "$1/todo^1" "$2"
}

# Point the ref `$1` at a new commit of the tree `$2` whose parent is `$3` and
# whose message is "split state <ref>", then the body `$4` after a blank line
# when it is not empty. The ref's reflog keeps its former value.
commit_state() {
  local ref=$1 tree=$2 parent=$3 body=$4 message commit
  message="split state $ref"
  if [ -n "$body" ]; then
    message=$(printf '%s\n\n%s' "$message" "$body")
  fi
  commit=$(printf '%s\n' "$message" |
    git commit-tree --no-gpg-sign "$tree" -p "$parent")
  git update-ref --create-reflog -m "split.sh" "$ref" "$commit"
  echo "saved $ref = $commit"
}

# Print the tree of the whole working tree, untracked files included. Build it
# in a copy of the index: the real index stays untouched, and the copy's file
# stats let `git add -A` reread only the changed files. Callers run this in a
# command substitution, where `set -e` does not apply: each step exits on its
# own failure. `index_dir` is not local, so that the EXIT trap still sees it
# once the function has returned; the subshell keeps it from the rest of the
# script.
worktree_tree() {
  index_dir=$(mktemp -d) || exit 1
  trap 'rm -rf "$index_dir"' EXIT
  cp "$(git rev-parse --git-path index)" "$index_dir/index" || exit 1
  GIT_INDEX_FILE=$index_dir/index git add -A || exit 1
  GIT_INDEX_FILE=$index_dir/index git write-tree || exit 1
}

# Print the plan held by `todo` of the split `$1`, or nothing.
plan_of() {
  if is_set "$1/todo"; then
    git log -1 --format=%b "$1/todo"
  fi
}

# Succeed when the rest of the split `$1` changes the path `$2`, a renamed
# file being changed at its new path.
rest_changes() {
  local ref=$1 path=$2 changed
  while IFS= read -r -d '' changed; do
    if [ "$changed" = "$path" ]; then
      return 0
    fi
  done < <(git diff --name-only -z --find-renames "$ref/next" "$ref/todo")
  return 1
}

# Print the path the rest of the split `$1` renames `$2` to, if it does.
renamed_to() {
  local ref=$1 path=$2 status old new
  while IFS= read -r -d '' status && IFS= read -r -d '' old &&
    IFS= read -r -d '' new; do
    if [ "$old" = "$path" ]; then
      echo "$new"
    fi
  done < <(git diff --name-status -z --find-renames --diff-filter=R \
    "$ref/next" "$ref/todo")
}

# Delete the ref `$1` and its log when it exists.
delete_ref() {
  if is_set "$1"; then
    git update-ref -d "$1"
  fi
}

# Return whether the ref `$1` exists.
is_set() {
  git rev-parse --verify --quiet "$1" >/dev/null
}

# Exit with an error unless every ref given exists.
require() {
  local ref
  for ref in "$@"; do
    is_set "$ref" || {
      echo "missing $ref" >&2
      exit 1
    }
  done
}

main "$@"
