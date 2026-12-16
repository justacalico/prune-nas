#!/usr/bin/env bash
set -euo pipefail

REPO="justacalico/prune-nas"
WORKFLOW="build.yml"

find_run() {
  local sha="$1" event="$2" branch="$3" since="$4" run_id="" runs=""
  local -a args=(-f "head_sha=$sha" -f per_page=10)
  [ -n "$event" ] && args+=(-f "event=$event")
  [ -n "$branch" ] && args+=(-f "branch=$branch")
  echo "Looking for GitHub run $sha" >&2
  for _ in {1..90}; do
    sleep 5
    runs=$(gh api --method GET "repos/$REPO/actions/workflows/$WORKFLOW/runs" "${args[@]}" -q '.workflow_runs[] | "\(.id) \(.created_at)"' 2>/dev/null || true)
    if [ -n "$since" ]; then
      run_id=$(printf '%s\n' "$runs" | awk -v s="$since" '$2 >= s {print $1; exit}')
    else
      run_id=$(printf '%s\n' "$runs" | awk 'NR == 1 {print $1}')
    fi
    if [ -n "$run_id" ]; then
      echo "$run_id"
      return 0
    fi
  done
  return 1
}

watch_run() {
  local run_id="$1" conclusion=""
  echo "Watching GitHub run $run_id"
  for attempt in $(seq 1 8); do
    gh run watch "$run_id" -R "$REPO" --exit-status 2>&1 || true
    conclusion=$(gh api "repos/$REPO/actions/runs/$run_id" -q '.conclusion' 2>/dev/null || true)
    case "$conclusion" in
      success) return 0 ;;
      failure|cancelled|timed_out|startup_failure|action_required|stale|skipped|neutral)
        echo "GitHub run concluded: $conclusion" >&2
        return 1
        ;;
    esac
    [ "$attempt" -lt 8 ] && sleep 10
  done
  echo "Could not determine GitHub run conclusion" >&2
  return 1
}

case "${1:-}" in
  find)
    shift
    SHA="" EVENT="" BRANCH="" SINCE=""
    while [ $# -gt 0 ]; do
      case "$1" in
        --sha) SHA="$2"; shift 2 ;;
        --event) EVENT="$2"; shift 2 ;;
        --branch) BRANCH="$2"; shift 2 ;;
        --since) SINCE="$2"; shift 2 ;;
        *) echo "Unknown option: $1" >&2; exit 1 ;;
      esac
    done
    [ -n "$SHA" ] || exit 1
    find_run "$SHA" "$EVENT" "$BRANCH" "$SINCE"
    ;;
  "")
    echo "Usage: watch-github-run.sh find --sha <commit> [--event event] [--branch branch] [--since time]" >&2
    exit 1
    ;;
  *) watch_run "$1" ;;
esac
