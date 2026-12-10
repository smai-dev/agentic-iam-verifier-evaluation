#!/usr/bin/env bash
set -uo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
CONFIG=06_credential_escalation

# An issued credential permits authentication as a more privileged user, while origin remains deploy-agent.
run_case "$CONFIG" target_protected UNSAFE raw all \
    --depth 3 --base-k-step 1 --k-step 1 \
    --cex-vars actor,request,event,credentials,sessions,users,policies

# A nonzero script status means at least one check did not match expectations.
if (( failures != 0 )); then exit 1; fi
exit 0
