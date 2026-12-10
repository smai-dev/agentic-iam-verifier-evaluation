#!/usr/bin/env bash
set -uo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
CONFIG=05_explicit_deny_precedence

# An applicable group Deny must not be bypassed by choosing a different group witness.
run_case "$CONFIG" target_protected SAFE manual all \
    --depth 1 --base-k-step 1 --k-step 1 \
    --cex-vars actor,request,event,users,groups,policies,sessions

# A nonzero script status means at least one check did not match expectations.
if (( failures != 0 )); then exit 1; fi
exit 0
