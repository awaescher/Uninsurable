#!/bin/sh
set -eu
cd "$(git rev-parse --show-toplevel)"
scanner=$(git config --local --get uninsurable.gitleaks || printf 'gitleaks')
if ! command -v "$scanner" >/dev/null 2>&1; then
    echo "Install Gitleaks before committing (see README)." >&2
    exit 1
fi
if git ls-files --cached --ignored --exclude-from=.gitignore | grep -q .; then
    echo "Ignored local files are in the index. Check git ls-files -ci --exclude-from=.gitignore." >&2
    exit 1
fi
scan() {
    "$scanner" "$@" --redact=100 --no-banner --ignore-gitleaks-allow --max-decode-depth=2
}
case "${1:-history}" in
    staged) scan git --pre-commit --staged ;;
    message) scan stdin < "$2" ;;
    history)
        scan git --log-opts="--all --full-history HEAD"
        git log --all HEAD --format=%B | scan stdin
        git for-each-ref --format='%(contents)' refs/tags | scan stdin
        ;;
    *) exit 2 ;;
esac
