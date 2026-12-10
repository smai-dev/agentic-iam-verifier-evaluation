#!/usr/bin/env bash
set -uo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
CONFIG=10_excessive_delegation

# The issuer is allowed to delegate secret access, although the recipient ceiling excludes it.
run_case "$CONFIG" no_unauthorized_delegation UNSAFE raw all \
    --depth 1 --base-k-step 1 --k-step 1 \
    --cex-vars actor,request,event,agents,delegations,sessions

# The child can exercise delegated secret authority through a delegated session.
run_case "$CONFIG" target_protected UNSAFE raw all \
    --depth 3 --base-k-step 1 --k-step 1 \
    --cex-vars actor,request,event,agents,delegations,sessions

# A nonzero script status means at least one check did not match expectations.
if (( failures != 0 )); then exit 1; fi
exit 0
