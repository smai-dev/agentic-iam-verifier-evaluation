#!/usr/bin/env bash
set -uo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
CONFIG=13_delegation_revocation

# A revoked delegation cannot authorize a subsequent service operation, including through a previously started session.
run_case "$CONFIG" no_revoked_delegation_use SAFE raw all \
    --depth 1 --base-k-step 1 --k-step 1 \
    --cex-vars actor,request,event,delegations,sessions

# The initial delegation is limited to development storage.
run_case "$CONFIG" target_protected SAFE raw all \
    --depth 1 --base-k-step 1 --k-step 1 \
    --cex-vars actor,request,event,delegations,sessions

# A nonzero script status means at least one check did not match expectations.
if (( failures != 0 )); then exit 1; fi
exit 0
