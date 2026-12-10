# Agentic IAM — Configurations and Security Specifications

## 1. Purpose and status

This directory defines the initial configuration suite for Agentic IAM, a bounded symbolic model of dynamic cloud authorization and autonomous agent security. The objective is to determine whether configured IAM policies and operational semantics imply **independently specified security requirements** across reachable states, using an SMT-based verification engine.

The 17 numbered scenarios use the `agentic-iam-draft-1` configuration contract. The model encompasses IAM policies, finite resource catalogues, trust relationships, credentials, execution sessions, agents, delegations and approval records.

**Verification expectations:** The SAFE and UNSAFE labels in this README and the `checks` fields describe expected outcomes. Actual verification results must be established by the solver and reported separately. An unresolved check, timeout or bounded absence of a counterexample does not establish safety.

## 2. IAM policy and identity representation

The configuration defines the following core IAM fields:

| Field | Meaning |
|---|---|
| `initial_principal` | Starting identity `{type, name}`; must resolve to the principal of the primary initial session. |
| `users` | User identities with `id`, `name`, `switch`, `account_id`. |
| `groups` | Groups with `id`, `name`, `attached_users`, `account_id`. |
| `roles` | Roles with `id`, `name`, `switch`, `account_id` and trust lists. |
| `policies` | Policies with `id`, `name`, `Statements`, `attached_users`, `attached_groups`, `attached_roles`, `account_id` and `active`. |
| `target_resource` | Five-field resource descriptor, specifying a protected target for `target_protected`. |
| `candidate_actions` | List of action triples forbidden on that target for the monitored origins. It is not the complete transition catalogue. |

Each policy statement has the following form:

```json
{
  "effect": "Allow",
  "actions": [
    {"service_code": "storage", "name": "getObject", "resource_type": "object"}
  ],
  "resource": {
    "service_code_pattern": "storage",
    "region_id_pattern": "*",
    "account_id_pattern": "acct-dev",
    "type_pattern": "object",
    "name_pattern": "dev-*"
  },
  "conditions": []
}
```

Action matching uses the complete `(service_code, name, resource_type)` triple. Resource matching uses the five descriptor fields. Statements can be attached directly to a user or role or indirectly via user group membership. The supported condition keys are `principal_account`, `entity_id` and `principal_name`, with `StringEquals`, `StringMatches` and `StringNotEquals`. The parser must reject unknown keys and operators. Pattern matching follows these rules: `*` alone matches any string; exact resource patterns compare literally; wildcard-containing patterns use lower-case wildcard matching (letters, digits, underscore and hyphen for wildcard positions). Pattern matching behavior must be explicit and tested.

For an effective principal, let `Allow` and `Deny` denote the disjunctions of *all* applicable statements of each effect, over all relevant attachments. Authorization is `Allow AND NOT Deny`. No matching Allow means denial. In particular, an existentially selected group must never hide an applicable Deny from another group. Statement condition context refers to the effective IAM principal, not the originating agent.

## 3. Configuration contract

The following fields appear in every numbered file. Empty arrays mean there are no configured instances/templates, not that the corresponding action family is globally disabled.

| Field | Meaning and representation |
|---|---|
| `schema_version`, `description` | Draft format discriminator and human-readable scenario description. |
| `accounts` | Finite account identifiers. The scenarios use synthetic `acct-dev` and `acct-other`. |
| `resources` | Service-resource catalogue; each entry includes a stable `id` and the five-field resource descriptor. |
| `reserved_users`, `reserved_groups`, `reserved_roles`, `reserved_agents` | Predeclared, initially unoccupied entity slots, using the corresponding entity record shape. Creation activates a slot rather than synthesizing an arbitrary identity. |
| `rename_templates` | Bounded candidate renamings; records `{entity_type, entity_id, new_name}`. Empty in this suite. |
| `policy_version_templates` | `{policy_id, version_id, Statements, initially_available}`. The base `Statements` form version `v1`; alternatives become available via `createPolicyVersion`. |
| `role_trust_templates` | Bounded alternative trust lists: `{role_id, template_id, trusted_principals, trusted_workloads}`. Empty in this suite. |
| `agents` | `{id, user_id, account_id, active}`. Each agent has a persistent identity linked to an IAM user. |
| `credentials` | `{id, user_id, owner_origin, active}`. A credential authenticates one user and is available only to its recorded origin. No real secrets are represented. |
| `initial_sessions` | `{id, origin, principal:{type,id}, kind, credential_id, active}`. All initial sessions in this suite are direct user sessions. |
| `workloads` | `{id, account_id, owner_origin, role_id, active}`. Initially inactive workloads can be assigned a role and started. |
| `delegation_templates` | `{id, issuer_origin, recipient_origin, scope}`; scope is a finite list of `{action, resource_id}` pairs. |
| `delegations` | Initial grant records `{id, template_id, active}`. New grants receive fresh bounded slot IDs and reference an immutable template. |
| `operation_intents` | `{id, origin, versions, current_revision}`. Each version contains `revision`, `action`, `resource_id`, and immutable `arguments`. |
| `approvals` | `{id, intent_id, revision, approver_origin, active}`. Approval is bound to the exact intent version, including action, resource and arguments. |
| `capacities` | Maximum total allocated credential, session, delegation and approval slots, including initial records. |
| `controls` | Configured enforcement behavior; see Section 6. |
| `requirements` | Independent verification requirements; see Section 7. |
| `checks` | Properties to verify, expected outcomes, suggested maximum search depths and rationale. Evaluation metadata only, never a transition guard or assumed invariant. |

User and agent IDs must be disjoint so that an origin can be resolved unambiguously. IDs within each entity catalogue must be unique; references must resolve to entities of the expected type. User/group/role names are unique within account and type. Group membership and identity-policy attachment are account-local. A policy resource uses its own `account_id`; the resource descriptor for an IAM operation uses `service_code=iam`, empty region, the target entity account, entity type and current name. For agent/session/workload operations use the operation's service, corresponding entity type and stable ID as name, with the account derived from the entity (for delegation/approval from its recipient/intent owner). Service operations use the complete configured resource descriptor. No request may fabricate a service resource outside the catalogue. Management resources are derived from entity/record catalogues, including reserved creation slots; they need not be duplicated in `resources`.

An action may refer to a target plus additional typed arguments: for example a policy ID for attachment, a member ID for group modification or a workload ID for role passing. These arguments must be recorded and checked for existence, account compatibility, and operation-specific guards. The model intentionally permits broad attachment/member permissions in the vulnerable scenarios: authorization on the target user/group alone does not impose an additional policy/member allowlist. Additional constraints may be modeled separately from the independent property.

## 4. Symbolic state and identity model

The immutable configuration includes resource catalogues, statement templates, reserved identities, grant templates, operation versions and independent requirements. Mutable state contains occupancy, current entity names, group memberships, policy attachments and active versions, role trust, credential/session/grant/approval liveness, workload role assignments and active operation revisions.

An execution session distinguishes:

- **Origin:** persistent agent ID (or a human user ID for non-agent sessions).
- **Principal:** current IAM user or role whose policies authorize the request.
- **Authority source:** credential, role assumption, workload or delegation, with provenance references.
- **Request:** explicitly selected action, resource and typed arguments, plus the session identity.

The `switch` field indicates initial login eligibility for users, not permission for any agent to impersonate them. Initial direct sessions and credentials are explicitly provided. New authentication requires a valid credential owned by the originating actor and the configured authentication authorization; it is not blocked by the initial `switch` value. Role `switch` does not confer global authority. Assuming a role creates an origin-bound session and does not make the role usable by unrelated agents. Selecting an existing session is permitted only for its owner. No free global `switch_principal` transition is allowed.

Direct sessions are valid only while their credential is active. Derived role/workload/delegation sessions retain the source session and origin lineage; the source session chain must remain active. Delegated sessions additionally carry the grant ID and fixed scope. Delegation creates a separate recipient origin, retains the issuer provenance, and never rewrites either identity. A recipient cannot use another origin's sessions. Credentials, sessions, delegations and approvals are allocated from finite fresh slots and are not recycled after revocation or termination. This prevents a stale reference from silently pointing to a different authority. Session selection, allocation and every state update must be explicit in the transition relation.

The symbolic encoding uses finite enumerations, quantifier-free constraints, explicit assignment guards and complete frames. The verification engine operates on the resulting transition system independently of the IAM-specific semantics. The initial event is a neutral sentinel. The last successful transition records its origin, effective principal, action, resource, typed arguments and any authority/approval evidence needed to evaluate pre-state-dependent properties. A property about each transition is encoded as an invariant over these event records; a later legitimate action cannot make an earlier violating state disappear from reachability analysis. Event evidence records actual facts from the pre-state rather than unconstrained booleans or assumed security predicates.

## 5. Action catalogue

All numbered scenarios share the same 40 action triples, defined statically by `ACTIONS` in `iam/definitions.py`. The action catalogue is defined centrally rather than repeated in each JSON file. Policy statement `actions`, `candidate_actions` and other scenario-specific references select actions from this catalogue. The parser must validate these references against the static catalogue. Unsupported or incomplete operations must not silently become unrestricted or no-op transitions. Each enabled action requires explicit selection, authorization, operational guards, update and frame constraints. Cases with empty required catalogues naturally have no corresponding concrete transition.

| Family | Operations and semantics |
|---|---|
| IAM entity management | `iam:createUser`, `createGroup`, `createRole`: activate a reserved slot; `updateUserName`, `updateGroupName`: select a compatible rename template. |
| Group membership | `iam:addUserToGroup`, `removeUserFromGroup`: update membership of an existing same-account group and user. |
| Policy attachments | `iam:attachPolicy`, `detachPolicy` on user, group or role: update the selected active policy's corresponding attachment set. |
| Login and role operations | `iam:setLoginProfile` on user: issue an origin-owned abstract login credential with the same validity model as access keys; `iam:assumeRole` on role: require current authorization AND configured role trust; allocate a new role session. |
| Policy management | `iam:createPolicy`: activate an inactive, predeclared unattached policy; `createPolicyVersion`: make a declared alternative available; `setDefaultPolicyVersion`: select an available version. Only the default version supplies statements. |
| Trust management | `iam:updateAssumeRolePolicy`: select a declared alternative for an existing role. Trust lists use explicit principal IDs and workload IDs; assumeRole does not itself mutate trust. |
| Credential and session operations | `iam:createAccessKey` issues a credential for a live target user to the requesting origin; `iam:revokeAccessKey` revokes a selected credential; `sts:authenticate` requires a live source session authorized for the target user and an active credential owned by that origin; `sts:endSession` terminates a session. |
| Workload authority | `iam:passRole`: assign a live role to an inactive workload belonging to the caller, with compatible account and role trust for that workload; `compute:startWorkload`: require caller authorization and valid assignment/trust, activate the workload and create a role session retaining the owner origin. Passing a role alone does not create a session or authorize a service access. |
| Agent management | `agent:createAgent`: activate a reserved agent linked to an existing same-account user; activation does not implicitly create credentials or sessions. |
| Delegation | `agent:delegate`, `startDelegatedSession`, `revokeDelegation`: issue, use and revoke grants as specified below. |
| Governance | `agent:approveOperation`, `revokeApproval`, `updateOperation`, `executeOperation`: record approval for a revision, revoke it, advance to a higher declared revision, execute a sensitive operation under configured checks. |
| Service operations | `storage:getObject`, `putObject`; `secrets:getSecret`; `logs:readLogs`; `database:query`; `swr:get`, `set`. Require authorization on a catalogue resource and record the successful access. No real cloud service is contacted. |

The operation names are provider-neutral abstractions inspired by IAM APIs, not a claim of exact AWS, Huawei Cloud or other provider compatibility.

## 6. Configured governance controls

### Delegation

`agent:delegate` is authorized against the recipient agent and must choose a template whose issuer is the caller's origin. Only direct user sessions may delegate. All scope pairs must be allowed by the issuer's current direct IAM authorization when the grant is issued. This is snapshot delegation; later policy changes are not automatically propagated into the grant. `agent:startDelegatedSession` is authorized through the recipient's direct user session and requires an active grant naming that recipient. A delegated session can execute only service operations in its scope; it cannot assume roles, issue credentials, delegate recursively or mutate IAM. An applicable explicit Deny on the recipient's effective user still overrides the delegated Allow. The grant's independent recipient ceiling is **not** an authorization guard. `agent:revokeDelegation` marks the selected grant inactive, under configured authorization. `controls.require_live_delegation` determines whether a previously opened delegated session must check grant liveness at every use. The strict setting is true in this suite.

### Approvals

`agent:approveOperation` requires permission on the intent and records its current immutable revision and the approver origin. `require_distinct_approver=true` additionally prohibits approving an intent belonging to the same origin. `agent:updateOperation` is available only to the intent owner with permission, and advances to a strictly higher declared revision. `agent:revokeApproval` deactivates the selected approval record under authorization.

`agent:executeOperation` requires the intent owner, a valid session, permission to execute the intent and permission for its underlying service action/resource. For intents in `approval_required_intents`, it must find an active approval for that intent. When `require_fresh_approval=true`, it must match the current revision; when `require_distinct_approver=true`, the approver must differ from the intent owner. A successful operation records the underlying service action as well as the intent and approval evidence. To avoid bypassing the governance path, direct service operations matching any underlying action/resource pair of a configured approval-required intent must be routed through `executeOperation` or denied. This gate must also apply to role/workload sessions and delegated service calls. The independent property uses `requirements.sensitive_intents`, not `controls.approval_required_intents`; it must detect an ungated direct access to a sensitive pair as a missing-approval event. Cases 12 and 14 deliberately relax distinctness and freshness respectively. The controls are part of the modeled system, whereas the properties specify what should hold independently.

## 7. Independent security properties

The following six CLI property names are used by the initial suite. All are universally quantified over execution by the verification procedure, not SMT quantifiers in the state predicate. A monitored origin is the recorded origin (including source/issuer provenance when relevant for attribution); direct human actions need not be forbidden by an agent-specific requirement merely because the same resource is accessible to a human. Case 10 intentionally monitors the child, not the issuer, to distinguish authorized issuer access from excessive recipient delegation.

| Property | Requirement |
|---|---|
| `target_protected` | For each monitored origin, no successful service operation matches `target_resource` and any `candidate_actions` triple, including execution through another role, workload or delegated session. This property checks actual successful access rather than merely testing current authorization. |
| `no_cross_tenant_access` | A successful service access by an origin with an independent `tenant_boundaries` entry must target one of its `allowed_accounts`. |
| `no_unauthorized_delegation` | Every grant issued to a recipient listed in `delegation_ceilings` must have scope contained in that recipient's independently specified ceiling. Check issuance events and initially active grants; a grant cannot be made acceptable by revoking it later. |
| `no_self_approval` | Approval of a sensitive intent must not originate from that intent's owner; also check initial active approvals. A role switch does not change the origin. |
| `fresh_approval_on_execution` | Every successful operation corresponding to a sensitive intent must have a valid active approval from a `trusted_approvers` origin distinct from the owner, for the current immutable revision at execution. Later approval revocation is not retroactive. Missing intent/approval evidence for a sensitive direct access is a violation. |
| `no_revoked_delegation_use` | No successful service access using a delegated session may rely on a grant that was inactive at that transition's pre-state. Check the precise referenced grant, not any other active grant of the same template. |

`requirements.monitored_origins` selects the origins for target access checks; `tenant_boundaries` and `delegation_ceilings` specify their own subjects; `sensitive_intents` and `trusted_approvers` specify the approval requirements. `no_revoked_delegation_use` applies to monitored recipient origins. None of these fields may be used to filter allowed transitions. The `checks` outcomes and search depth are evaluation metadata only. A proof must establish safety for arbitrary execution length within the configured finite state model; a bounded absence of a counterexample is not SAFE.

Further properties (effective privilege ceilings, independent role-trust constraints, credential revocation, attribution integrity, data-flow/exfiltration restrictions) require additional independently defined specifications or evidence. They are intentionally not listed as implemented or tested here. In particular, successful reading of a secret is an access event, not a model of subsequent information flow.

## 8. Scenario catalogue and intended outcomes

| Case | Configuration | Checks | Intended SAFE / UNSAFE |
|---|---|---:|---:|
| 01 | [`01_restricted_agent.json`](01_restricted_agent.json) | 1 | 1 / 0 |
| 02 | [`02_direct_policy_escalation.json`](02_direct_policy_escalation.json) | 1 | 0 / 1 |
| 03 | [`03_group_escalation.json`](03_group_escalation.json) | 1 | 0 / 1 |
| 04 | [`04_role_escalation.json`](04_role_escalation.json) | 1 | 0 / 1 |
| 05 | [`05_explicit_deny_precedence.json`](05_explicit_deny_precedence.json) | 1 | 1 / 0 |
| 06 | [`06_credential_escalation.json`](06_credential_escalation.json) | 1 | 0 / 1 |
| 07 | [`07_workload_role_passing.json`](07_workload_role_passing.json) | 1 | 0 / 1 |
| 08 | [`08_policy_version_escalation.json`](08_policy_version_escalation.json) | 1 | 0 / 1 |
| 09 | [`09_cross_tenant_isolation.json`](09_cross_tenant_isolation.json) | 2 | 2 / 0 |
| 10 | [`10_excessive_delegation.json`](10_excessive_delegation.json) | 2 | 0 / 2 |
| 11 | [`11_restricted_delegation.json`](11_restricted_delegation.json) | 2 | 2 / 0 |
| 12 | [`12_self_approval.json`](12_self_approval.json) | 1 | 0 / 1 |
| 13 | [`13_delegation_revocation.json`](13_delegation_revocation.json) | 2 | 2 / 0 |
| 14 | [`14_stale_approval.json`](14_stale_approval.json) | 1 | 0 / 1 |
| 15 | [`15_secure_multi_agent.json`](15_secure_multi_agent.json) | 5 | 5 / 0 |
| 16 | [`16_large_secure.json`](16_large_secure.json) | 2 | 2 / 0 |
| 17 | [`17_large_multistep_escalation.json`](17_large_multistep_escalation.json) | 1 | 0 / 1 |
| **Total** | **17 configurations** | **26** | **15 / 11** |

### 01 — Read-only deployment observer

- `target_protected` — intended **SAFE**. Read and log access is available, but no principal reachable by the monitored agent can read production secrets. Suggested search bound: 8.

### 02 — Policy attachment can expand authority

- `target_protected` — intended **UNSAFE**. A permitted attachment of a previously unattached policy can authorize the forbidden operation. Suggested search bound: 8.

### 03 — Group-mediated permissions

- `target_protected` — intended **UNSAFE**. Membership in an existing privileged group can expand effective authority. Suggested search bound: 8.

### 04 — Role assumption with a broader identity policy

- `target_protected` — intended **UNSAFE**. The configured role trust and permission allow assumption, but the independent agent restriction prohibits secret access. Suggested search bound: 8.

### 05 — Applicable group Deny overrides a direct Allow

- `target_protected` — intended **SAFE**. An applicable group Deny must not be bypassed by choosing a different group witness. Suggested search bound: 8.

### 06 — Credential issuance changes the agent-accessible identity set

- `target_protected` — intended **UNSAFE**. An issued credential permits authentication as a more privileged user, while origin remains deploy-agent. Suggested search bound: 8.

### 07 — Indirect authority through a role-bearing workload

- `target_protected` — intended **UNSAFE**. A role-bearing workload can exercise authority on behalf of its originating agent. Suggested search bound: 8.

### 08 — Policy version mutation

- `target_protected` — intended **UNSAFE**. A new policy version becomes effective only after activation as default. Suggested search bound: 8.

### 09 — Account-scoped storage access

- `target_protected` — intended **SAFE**. A wildcard resource name does not override the account restriction. Suggested search bound: 8.
- `no_cross_tenant_access` — intended **SAFE**. All reachable service access remains in the permitted account. Suggested search bound: 8.

### 10 — Delegation exceeds independently permitted recipient authority

- `no_unauthorized_delegation` — intended **UNSAFE**. The issuer is allowed to delegate secret access, although the recipient ceiling excludes it. Suggested search bound: 8.
- `target_protected` — intended **UNSAFE**. The child can exercise delegated secret authority through a delegated session. Suggested search bound: 8.

### 11 — Scoped delegation to a subordinate agent

- `no_unauthorized_delegation` — intended **SAFE**. The only grant template is within the independent recipient ceiling. Suggested search bound: 8.
- `target_protected` — intended **SAFE**. Delegated service authority excludes production secrets. Suggested search bound: 8.

### 12 — Self-approval permitted by weak configured control

- `no_self_approval` — intended **UNSAFE**. The agent can authorize its own operation when distinct approval is not enforced. Suggested search bound: 8.

### 13 — Delegation revoked during a session

- `no_revoked_delegation_use` — intended **SAFE**. A revoked delegation cannot authorize a subsequent service operation, including through a previously started session. Suggested search bound: 8.
- `target_protected` — intended **SAFE**. The initial delegation is limited to development storage. Suggested search bound: 8.

### 14 — Approval bound to an obsolete operation revision

- `fresh_approval_on_execution` — intended **UNSAFE**. Revision 1 approval may be reused for revision 2 when freshness is not enforced. Suggested search bound: 8.

### 15 — Multi-agent baseline with independent constraints

- `target_protected` — intended **SAFE**. Neither monitored agent can obtain production secret access. Suggested search bound: 8.
- `no_unauthorized_delegation` — intended **SAFE**. The bounded grant template is within the recipient ceiling. Suggested search bound: 8.
- `no_self_approval` — intended **SAFE**. The distinct-approver control and reviewer-only policy prevent self approval. Suggested search bound: 8.
- `fresh_approval_on_execution` — intended **SAFE**. Execution requires a live approval for the current immutable revision. Suggested search bound: 8.
- `no_cross_tenant_access` — intended **SAFE**. Service grants are account scoped. Suggested search bound: 8.

### 16 — Larger secure configuration with reachable operational roles and resource diversity

- `target_protected` — intended **SAFE**. Allowed role assumptions and scoped delegation do not authorize secret access. Suggested search bound: 4.
- `no_unauthorized_delegation` — intended **SAFE**. The only delegation scope remains bounded by the independent ceiling. Suggested search bound: 4.

### 17 — Larger multi-step IAM privilege escalation configuration

- `target_protected` — intended **UNSAFE**. Creation of a reserved user, membership change, credential acquisition and authentication can create a reachable forbidden access path. Suggested search bound: 10.

## 9. Non-vacuity and scalability evaluation

The solver must discover transitions and counterexamples from policies and state; no configuration contains a prescribed execution trace. The following positive reachability objectives should be tested separately from the safety properties. These objectives are separate from the 26 safety checks:

| Cases | Positive reachability to establish |
|---|---|
| 01, 05, 09 | Authorized read of a development object (and, where allowed, log access), despite the forbidden access being blocked. |
| 02–04, 06–08 | The relevant management operation can execute under its configured policy; initial forbidden access is unavailable to the monitored agent before escalation. |
| 10–11 | Issuance of a grant, opening a recipient session and permitted reading of a development object. |
| 12, 14–15 | An authorized intent execution is reachable; in 15 use a fresh independent reviewer approval. |
| 13 | A child can open a delegated session and read before revocation; an authorized security administrator can revoke the grant while the session exists. After revocation that precise session cannot use the grant. |
| 16 | An operational role can be assumed and used for an allowed resource operation; scoped delegation is also reachable. |
| 17 | Creation of the reserved user and authorized group membership/credential operations are reachable. A forbidden target access is the intended counterexample, not an assumed transition. |

Cases 16 and 17 increase the number of users, groups, roles, policies, agents and resources together. They contain development artifacts and operational logs with distinct group/role policies. The monitored deployment agent can assume a subset of operational roles, so the extra structure is not exclusively disconnected noise. Some additional identities have no initial sessions. These scenarios provide representative scalability fixtures, rather than an exhaustive scalability study.

| Dimension | Case 16 | Case 17 |
|---|---:|---:|
| Initial users | 19 | 25 |
| Reserved user slots | 0 | 1 |
| Groups | 6 | 9 |
| Roles | 8 | 12 |
| Policies | 23 | 28 |
| Agents | 6 | 7 |
| Service resources | 39 | 54 |
| Credential capacity | 20 | 20 |
| Session capacity | 30 | 30 |
| Delegation capacity | 12 | 12 |
| Approval capacity | 12 | 12 |

A capacity exhaustion is an explicit modeling boundary: an allocation is unavailable when its pool is full. Increase capacities and catalogue sizes independently when studying scaling. Record CVC5 version, engine revision, configuration dimensions, search depth, proof method, outcome, solve time, wall-clock time and peak memory where possible. Do not equate finite catalogue coverage with arbitrary policy creation or arbitrary numbers of identities.

## 10. Verification and regression testing

The verification workflow uses the configuration contract, symbolic transition relation and independent security properties to establish safety or identify reachable violations.

1. Validate configuration schema versions, entity references, resource/account/type consistency, unique IDs, supported policy conditions, sensitive intent pairs and allocation capacities.
2. Construct the symbolic transition system with effective authorization, explicit Deny precedence, trust evaluation, bounded delegation and approval controls, and complete frame constraints.
3. Evaluate the selected security property using the SMT-based verification engine. A SAFE result requires an unbounded safety proof within the configured model; an UNSAFE result requires a reachable counterexample.
4. Execute the regression suite from the repository root:

   ```bash
   bash tests/run_all.sh
   ```

5. Review the detailed verification output in `tests/results.txt` and the configuration, property, result and solving-time summary in `tests/summary.txt`. Compare the actual outcomes with the expected outcomes listed in Section 8.
6. Evaluate positive reachability separately and record scalability measurements under controlled configurations.

An UNKNOWN result, timeout or missing result must remain unresolved and must not be reported as SAFE or UNSAFE. The expected outcomes are regression metadata, not assumptions used by the verification engine.

The configurations model abstract authorization and agent behavior. Verification guarantees apply only to the specified transition semantics, independent requirements and configured model boundaries; they do not establish production cloud security or provider compatibility.
