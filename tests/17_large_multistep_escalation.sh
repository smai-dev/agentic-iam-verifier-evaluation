#!/usr/bin/env bash
set -uo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
CONFIG=17_large_multistep_escalation

# Creation of a reserved user, membership change, credential acquisition and authentication can create a reachable forbidden access path.
run_case "$CONFIG" target_protected UNSAFE raw split \
    --depth 10 --base-k-step 10 --k-step 1 \
    --cex-vars actor,request,event,users,groups,credentials,sessions,policies

# A nonzero script status means at least one check did not match expectations.
if (( failures != 0 )); then exit 1; fi
exit 0
