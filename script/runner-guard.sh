#!/usr/bin/env bash
# Install outside the checkout as ACTIONS_RUNNER_HOOK_JOB_STARTED.
set -euo pipefail

deny() {
    printf '%s\n' 'This Mac only runs trusted GeoTracker jobs on main.' >&2
    exit 1
}

[[ ${GITHUB_REPOSITORY:-} == stephenlclarke/geo-tracker ]] || deny
[[ ${GITHUB_REF:-} == refs/heads/main ]] || deny
[[ ${GITHUB_ACTOR:-} == stephenlclarke ]] || deny
case "${GITHUB_EVENT_NAME:-}" in
    push|workflow_dispatch) ;;
    *) deny ;;
esac
case "${GITHUB_WORKFLOW_REF:-}" in
    stephenlclarke/geo-tracker/.github/workflows/ci.yml@refs/heads/main|\
    stephenlclarke/geo-tracker/.github/workflows/codeql.yml@refs/heads/main) ;;
    *) deny ;;
esac
