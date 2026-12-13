#!/usr/bin/env bash
set -euo pipefail

usage() {
    echo "Usage: git done [--no-pull] [target-branch]" >&2
    echo "  Checks out target-branch, pulls it, and deletes local branches squash-merged into it." >&2
    echo "  If target-branch is omitted, the remote's default branch is used." >&2
    echo "  --no-pull  skip checkout and pull; only prune." >&2
    exit 1
}

pull=1
target=
while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help) usage ;;
        --no-pull) pull=0 ;;
        -*) usage ;;
        *)
            [[ -n $target ]] && usage
            target=$1
            ;;
    esac
    shift
done

if [[ -n $target ]]; then
    :
elif ref=$(git symbolic-ref --quiet refs/remotes/origin/HEAD 2>/dev/null); then
    target=${ref#refs/remotes/origin/}
elif git show-ref --verify --quiet refs/heads/main; then
    target=main
elif git show-ref --verify --quiet refs/heads/master; then
    target=master
else
    echo "error: could not determine default branch; pass it explicitly" >&2
    exit 1
fi

if ! git show-ref --verify --quiet "refs/heads/$target"; then
    echo "error: target branch '$target' does not exist locally" >&2
    exit 1
fi

if [[ $pull -eq 1 ]]; then
    git checkout "$target"
    git pull --ff-only
fi

echo "Pruning branches squash-merged into '$target'..."

current=$(git branch --show-current)
while IFS= read -r branch; do
    [[ $branch == "$target" ]] && continue
    merge_base=$(git merge-base "$target" "$branch")
    tree=$(git rev-parse "$branch^{tree}")
    squashed=$(git commit-tree "$tree" -p "$merge_base" -m _)
    if [[ $(git cherry "$target" "$squashed") == "-"* ]]; then
        if [[ $branch == "$current" ]]; then
            echo "skipping '$branch': currently checked out" >&2
            continue
        fi
        git branch -D "$branch"
    fi
done < <(git for-each-ref --format='%(refname:short)' refs/heads/)
