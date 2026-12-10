#!/usr/bin/env bash
set -uo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
CONFIG=11_restricted_delegation

# The only grant template is within the independent recipient ceiling.
run_case "$CONFIG" no_unauthorized_delegation SAFE raw all \
    --depth 1 --base-k-step 1 --k-step 1 \
    --cex-vars actor,request,event,agents,delegations,sessions

# Delegated service authority excludes production secrets.
run_case "$CONFIG" target_protected SAFE raw all \
    --depth 1 --base-k-step 1 --k-step 1 \
    --cex-vars actor,request,event,agents,delegations,sessions

# A nonzero script status means at least one check did not match expectations.
if (( failures != 0 )); then exit 1; fi
exit 0
