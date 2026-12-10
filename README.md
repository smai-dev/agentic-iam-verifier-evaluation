# Agentic IAM — Symbolic Verification of Cloud Authorization and Autonomous Agent Security

Agentic IAM is a research prototype for symbolic verification of dynamic cloud authorization, privilege escalation, delegated authority and autonomous agent security.

Its objective is to establish whether configured authorization policies and operational semantics imply independently specified security requirements across reachable system states.

The framework combines symbolic transition systems, SMT solving, bounded model checking, k-induction, structural induction, incremental reachability analysis and invariant learning to establish formal safety guarantees or automatically discover violating execution traces.

## Key Features

- **Dynamic authorization:** verification of evolving IAM policies, group memberships, role assumptions, trust relationships and policy versions.
- **Privilege escalation analysis:** automated discovery of direct and indirect paths to unauthorized resource access.
- **Agent-aware identity model:** explicit distinction between originating agents, effective IAM principals, credentials and execution sessions.
- **Delegated authority:** verification of scoped delegation, authority provenance and revocation enforcement.
- **Agent governance:** verification of independent approval, separation of duties and approval freshness for sensitive operations.
- **Multi-tenant security:** verification of account boundaries and cross-tenant access restrictions.
- **Inductive verification:** configuration-dependent invariant generation, invariant learning, structural proofs and unbounded safety guarantees within the configured model.
- **Counterexample generation:** automatic construction of reachable execution traces demonstrating security violations.

## Symbolic Model

The framework represents an authorization system as a symbolic transition system comprising:

- An initial state describing identities, policies, resources and authority relationships.
- A transition relation defining authorized operations and their effects.
- Independent security properties specifying the intended system guarantees.

The model uses quantifier-free SMT constraints, finite entity catalogues, explicit operational guards and complete frame conditions.

Agent identity remains distinct from effective authority throughout execution. An agent may acquire additional privileges through credentials, role assumptions, workloads or delegated sessions without losing its originating identity.

Security properties are defined independently of authorization decisions, enabling the verification engine to detect discrepancies between permitted operations and intended security requirements.

## Security Properties

| Property | Description |
|---|---|
| `target_protected` | Prevents unauthorized access to protected resources by monitored origins. |
| `no_cross_tenant_access` | Ensures service access respects independently specified account boundaries. |
| `no_unauthorized_delegation` | Ensures delegated authority remains within permitted recipient scopes. |
| `no_self_approval` | Prevents agents from approving their own sensitive operations. |
| `fresh_approval_on_execution` | Ensures sensitive operations rely on fresh, valid and trusted independent approvals. |
| `no_revoked_delegation_use` | Prevents service access through revoked delegated authority. |

## Verification Engine

The verification engine integrates the following techniques:

- SMT-based symbolic reasoning using CVC5.
- Incremental bounded model checking.
- K-induction with split proof obligations.
- Structural induction over transition alternatives.
- Incremental reachability analysis and transition factoring.
- Configuration-dependent preservation invariants.
- Houdini-style inductive invariant learning.
- Property-dependent invariant selection.

Verification produces one of the following principal outcomes:

- **SAFE:** the property is established for arbitrary execution lengths within the configured symbolic model.
- **UNSAFE:** a reachable counterexample demonstrates a property violation.
- **UNKNOWN:** the verification procedure has not established either safety or a reachable violation.

Resource limits and execution errors are reported separately.

## Experimental Evaluation

The configuration suite currently comprises 17 scenarios, 40 action triples, six security properties and 26 verification checks.

The scenarios cover policy attachment, group membership, role assumption, credential acquisition, workload authority, policy version mutation, tenant isolation, delegation and approval-based governance.

### Regression Results

| Metric | Result |
|---|---:|
| Configurations | 17 |
| Verification checks | 26 |
| SAFE | 15 |
| UNSAFE | 11 |
| UNKNOWN | 0 |
| TIMEOUT | 0 |
| ERROR | 0 |
| Successful regression checks | 26/26 |

All verification outcomes match their independently specified expectations.

### Selected Verification Results

| Scenario | Property | Result | Solving time (s) |
|---|---|---|---:|
| Restricted agent | Target protection | SAFE | 0.1376 |
| Direct policy escalation | Target protection | UNSAFE | 1.6215 |
| Explicit Deny precedence | Target protection | SAFE | 1.2327 |
| Excessive delegation | Delegation scope | UNSAFE | 0.6020 |
| Delegation revocation | Revocation enforcement | SAFE | 2.0172 |
| Secure multi-agent | Approval freshness | SAFE | 3.5602 |
| Large secure | Target protection | SAFE | 64.7310 |
| Large escalation | Target protection | UNSAFE | 123.1367 |

All 24 verification checks associated with configurations 01–15 complete in approximately 5.02 seconds or less per check in the reported run.

The reported times correspond to verification solving time and exclude symbolic specification construction and invariant learning.

## Getting Started

The framework requires Python 3 and the CVC5 Python bindings.

```bash
pip install cvc5
```

### Verify a Configuration

From the repository root:

```bash
python -u -m iam.verifier \
    iam/configurations/05_explicit_deny_precedence.json \
    --property target_protected \
    --depth 1 \
    --base-k-step 1 \
    --k-step 1 \
    --incremental-bmc \
    --split-induction \
    --structural-induction
```

### Run the Complete Regression Suite

```bash
cd tests
bash run_all.sh
```

The regression suite generates:

- `results.txt`: complete verification output, proof diagnostics and counterexamples.
- `summary.txt`: verification outcomes and solving times for each configuration and property.

## Configuration Documentation

The configuration contract, operational semantics, security specifications and individual verification scenarios are described in [Configurations and Security Specifications](iam/configurations/README.md).

## Scope and Limitations

Agentic IAM operates over explicitly configured symbolic models with finite entity catalogues and bounded allocation capacities. Inductive proofs establish safety for arbitrary execution lengths within these modeling boundaries.

The framework models provider-neutral authorization operations and does not directly interact with production cloud services. Its guarantees depend on the fidelity of the symbolic model, configured policies, operational semantics and independent security specifications.

## Research Directions

- Scalable symbolic verification of large and evolving authorization systems.
- Property-directed abstraction and automatic invariant generation.
- Long-horizon security verification of autonomous and multi-agent systems.
- Symbolic evaluation of agent actions, execution trajectories and outcomes.
- Verifier-guided agent development, evaluation and post-training.
- Integration of formal verification into agentic AI governance and runtime assurance.
