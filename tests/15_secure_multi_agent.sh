#!/usr/bin/env bash
set -uo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
CONFIG=15_secure_multi_agent

# Neither monitored agent can obtain production secret access.
run_case "$CONFIG" target_protected SAFE raw all \
    --depth 1 --base-k-step 1 --k-step 1 \
    --cex-vars actor,request,event,agents,sessions,delegations,intents,approvals

# The bounded grant template is within the recipient ceiling.
run_case "$CONFIG" no_unauthorized_delegation SAFE raw all \
    --depth 1 --base-k-step 1 --k-step 1 \
    --cex-vars actor,request,event,agents,delegations,sessions

# The distinct-approver control and reviewer-only policy prevent self approval.
run_case "$CONFIG" no_self_approval SAFE raw all \
    --depth 1 --base-k-step 1 --k-step 1 \
    --cex-vars actor,request,event,agents,intents,approvals

# Execution requires a live approval for the current immutable revision.
run_case "$CONFIG" fresh_approval_on_execution SAFE manual split \
    --depth 1 --base-k-step 1 --k-step 1 \
    --cex-vars actor,request,event,intents,approvals,sessions

# Service grants are account scoped.
run_case "$CONFIG" no_cross_tenant_access SAFE raw all \
    --depth 8 --base-k-step 1 --k-step 1 \
    --cex-vars actor,request,event,agents,sessions,policies

# A nonzero script status means at least one check did not match expectations.
if (( failures != 0 )); then exit 1; fi
exit 0
