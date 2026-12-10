#!/usr/bin/env bash
set -uo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
CONFIG=04_role_escalation

# The configured role trust and permission allow assumption, but the independent agent restriction prohibits secret access.
run_case "$CONFIG" target_protected UNSAFE raw all \
    --depth 2 --base-k-step 1 --k-step 1 \
    --cex-vars actor,request,event,roles,sessions,policies

# A nonzero script status means at least one check did not match expectations.
if (( failures != 0 )); then exit 1; fi
exit 0
