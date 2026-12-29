#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export GITHUB_REPOSITORY=stephenlclarke/geo-tracker GITHUB_REF=refs/heads/main
export GITHUB_ACTOR=stephenlclarke GITHUB_EVENT_NAME=push
export GITHUB_WORKFLOW_REF="$GITHUB_REPOSITORY/.github/workflows/ci.yml@$GITHUB_REF"
./runner-guard.sh
GITHUB_WORKFLOW_REF="$GITHUB_REPOSITORY/.github/workflows/codeql.yml@$GITHUB_REF" \
    GITHUB_EVENT_NAME=workflow_dispatch ./runner-guard.sh

for override in GITHUB_EVENT_NAME=pull_request GITHUB_EVENT_NAME=pull_request_target \
    GITHUB_ACTOR=contributor GITHUB_REF=refs/heads/topic GITHUB_WORKFLOW_REF=other \
    GITHUB_REPOSITORY=other/project GITHUB_ACTOR=; do
    if env "$override" ./runner-guard.sh 2>/dev/null; then
        printf 'Unexpectedly allowed %s\n' "$override" >&2
        exit 1
    fi
done
printf '%s\n' 'Runner guard checks passed.'
