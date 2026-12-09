# Phase 4 — Delegation and recovery specification

Date: 2026-12-09  
Status: Approved — Option B (native delegation, deterministic checkpoints and persistent project-level recovery).  
Authority: [ARCHITECTURE.md](ARCHITECTURE.md), [MEMORY-SPECIFICATION.md](MEMORY-SPECIFICATION.md), [PROFILE-SPECIFICATION.md](PROFILE-SPECIFICATION.md), [SKILL-SPECIFICATION.md](SKILL-SPECIFICATION.md). This document governs delegation/recovery design. Runtime implementation and installed-version verification remain pending.

## 1. Execution architecture

Local manager -> classify and select profile -> prepare scoped assignment -> validate owner authorization -> persist pre-execution checkpoint -> invoke native Hermes profile delegation or controlled external CLI adapter -> monitor and checkpoint -> verify/consolidate/close or persist interruption and recover.

Use native profile_routes as primary mechanism, with all online paths subject to the same authorization, task, attempt, checkpoint and result contracts. Support controlled Codex CLI execution as a distinct adapter; add other agents only when required. Prefer native capabilities and lightweight deterministic wrappers over a custom orchestration server. Consider Codex SDK/app-server only if verified CLI limitations justify it. The local manager coordinates; it does not duplicate complex specialist reasoning.

## 2. Authorization envelope

Use bounded task-level authorization, not approval for every model call or unrestricted online permission. Automatic classification, route selection, prompt preparation and local task initialization are allowed. First online execution requires explicit owner authorization. Subsequent calls, retries, recovery and additional roles/providers are allowed without repeat approval only when covered by valid authorization.

Each authorization has a stable ID and records owner approval evidence, task/project, objective and scope, allowed profiles/providers/models (including alternatives if explicitly authorized), data disclosure boundary, workspace, allowed tools/actions, prohibited actions, cost/usage and execution/attempt limits, validity period, retry/resume rights and cancellation/revocation state. Persist authorization independently of conversation. The model cannot grant, extend or change its own authority. Use trusted, access-controlled local authorization records; task Markdown references the ID, not secrets or sensitive raw approval evidence. Validate against current state immediately before each invocation/resumption and relevant external action. Expired, missing, revoked or ambiguous authorization blocks execution. A 48-hour validity was an example only, not a global default.

Approval for specialist work does not automatically authorize deployment, destructive changes, credential access, remote pushes, purchases, unrelated data access or wider scope. Require separate approval where applicable. Switching model/provider or adding a specialist requires coverage by the existing envelope or renewed approval. No automatic cloud fallback.

Enforce via verified native pre-execution hooks or controlled wrappers and actual tool/workspace restrictions. A prompt is not an authorization gate. Protect the gate against direct provider/CLI/tool/skill invocation bypass; validate whether native retries and resumes can honor it. Disable any automatic path that cannot be gated reliably. Specific implementation of credentials, isolation and gate mechanism is deferred to implementation and testing.

## 3. Assignment and result contract

A deterministic template prepares each assignment with task ID, project, selected profile, objective, approved scope, acceptance criteria, relevant memory/decision/file references, working directory/worktree, allowed/prohibited actions, checkpoint requirements, deliverables and result format. Wrapper validates required fields, authorization and workspace before invocation. Send only necessary data; do not send secrets, unrelated project data or full manager history.

Logical structured result (not asserted as native API schema):

    {
      "task_id": "T-0042",
      "status": "completed",
      "summary": "...",
      "changed_files": [],
      "completed_items": [],
      "remaining_items": [],
      "verification": [],
      "proposed_decisions": [],
      "memory_updates": [],
      "blockers": [],
      "next_action": "..."
    }

Correlate output with task/attempt and verify actual workspace and evidence. Invalid, missing or partial result must not silently close work. Store long artifacts in project files; return concise summary and evidence pointers to manager. Specialists propose precise decision/memory changes; manager coordinates canonical memory and records approvals, not invented semantic conclusions. Deterministic checks and independent review as authorized establish completion.

## 4. Task versus execution identity

| Record | Example | Purpose |
| --- | --- | --- |
| Task | T-0042 | Persistent objective and scope |
| Authorization | AUTH-0042 | Approved rights and limits |
| Attempt | A-001 | Individual invocation or continuation attempt, correlated to task |
| Checkpoint | CP-003 | Recoverable progress and evidence |
| Provider session | Native handle | Native conversation continuation where available |

Task identity survives conversations, specialist/provider changes, quotas and retries. Attempt/checkpoint IDs must be unique in task scope and allocated safely. Native resume handles and private operational records remain access-restricted and ignored by Git, with durable task references in existing project memory. No new semantic memory layer.

Logical states: created -> awaiting_approval -> ready -> running -> awaiting_verification -> closed. Interruption branches include interrupted, waiting_for_provider and blocked, with reconciliation and valid authorization required before returning to ready/running. Cancelled is distinct and terminal for automatic execution; do not auto-resume it. A completed specialist attempt is not a closed task. Verify outcome and persist final memory before closure. Verification failures leave work open with remaining actions. An uncertain execution result is not proof of either success or failure. Prevent duplicate active attempts for the same work via locks/leases and reconcile uncertain prior execution before starting a new attempt. Exact state encoding and adapter implementation to be validated; these are the logical lifecycle constraints.

## 5. Checkpoint contract

Persist task, approval reference, starting state, workspace and recovery plan BEFORE invoking online specialists. Capture native session IDs and attempt metadata as soon as available. Monitor events and meaningful milestones during work. Record interruption reason, last verified progress, remaining work, next safe action and reset information when available. Before verification record deliverables and reported results; before closure persist verified evidence and memory update.

Initial proposed tuning: maximum five-minute interval between lightweight operational checkpoints while delegated work is running, in addition to event-driven checkpoints. Do not issue an online AI summarization call every five minutes. Checkpoints record known evidence, not imagined semantic progress inferred from timestamps. Periodic metadata checkpoints are not a guarantee that every unsaved edit or internal model thought survives a crash.

Use atomic durable writes, safe ID allocation, bounded event/log retention, locks/leases, startup reconciliation and idempotent operations. A crash can prevent shutdown hooks and a final response. Pre-execution state and intermediate events must remain recoverable independently. Do not mark an unverified milestone complete. Retain workspace changes and evidence on interruption; never blindly reset, discard or overwrite user work. Do not blindly repeat non-idempotent actions after an uncertain outcome.

## 6. Failure classes and recovery

| Failure | Policy |
| --- | --- |
| Temporary usage limit | Persist waiting state and known reset time; resume when available within approval |
| Request rate limit | Respect provider retry-after, bounded backoff |
| Network/transient provider failure | Controlled bounded retry |
| Auth expired or invalid | Block pending manual resolution |
| Credits exhausted | Block pending manual resolution |
| Context exhausted | Compact safely or reconstruct scoped context |
| Hermes/process terminated or PC restarted | Reconcile persistent task, native state, files and evidence at startup |
| Native session unavailable | Continue remaining work using checkpoint and project state |
| Unknown failure/side-effect outcome | Block or reconcile before retry |
| User cancellation | Persist cancellation; never automatically resume |

No aggressive polling, quota circumvention or indefinite retry loops. If reset time is unknown use conservative bounded backoff or manual continuation. Automatic retries must respect task authorization, attempt/usage limits, expiry, cancellation and provider restrictions. If a retry limit or recovery window is exhausted, keep the task recoverable and report status; do not close it or erase history.

Initial proposed configuration values (tunable after measurement; verify actual native support):
- Maximum 3 concurrent online specialists.
- Maximum delegation depth 1; no recursive spawning initially.
- Automatic recovery enabled only within valid authorization and proven enforcement.
- Automatic recovery window: 24 hours.
- Native resumable session retention: 7 days.
- Retained native resume handles: 32.
- Persistent project task retention: until resolved or archived, independent of native handle expiry.

Native resumable subagent/gateway capabilities are preferred where installed release supports them. Gateway may need to remain running or be restarted; parent reset/closure and CLI mode may affect native recovery. Do not promise unattended recovery until validated. Preserve project recovery even when automatic retry window or native session expires. Revocation/cancellation must stop further scheduled/automatic work; verify actual stop behavior and reconcile partial effects. If native auto-resume cannot enforce authorization, disable it and use controlled/manual recovery.

## 7. Three recovery levels

1. Native continuation: resume original specialist session and workspace/worktree if available and authorized.
2. Checkpoint continuation: start a new authorized attempt using the same task ID, last verified checkpoint, scoped project context and actual workspace.
3. State reconstruction: if checkpoint incomplete, inspect actual files, Git changes where applicable, operational logs and test evidence; distinguish verified completion, uncertain changes and remaining work. Continue only the remaining safe scope.

The original conversation is optional supporting evidence. A new Hermes conversation or PC restart must recover relevant pending tasks from project memory, respect current request and not automatically execute unrelated work. Revalidate authorization; preserve same task ID, new attempt record and evidence. Never redo verified work merely because native session is unavailable. Switching provider requires explicit coverage.

## 8. Adapters and parallel work

Native Hermes profile delegation is the primary execution mechanism. External CLI agents are separate adapters. Each supported adapter implements equivalent logical start, monitor, checkpoint, stop, resume and collect-result operations. Capture structured events, session ID, exit status, error class, workspace and output/evidence references. Verify Codex CLI non-interactive execution, JSONL event streaming and resume syntax against installed version. Do not assume all adapters provide identical features or that a CLI can be a native model route. Bound output, protect secrets, enforce sandbox/permissions and do not let an adapter bypass authorization.

Parallel independent read/research tasks are permitted within limits. Parallel write tasks require verified isolated Git worktrees or equivalent scoped isolation; if unavailable serialize or block writes. Multiple agents editing same files execute sequentially. Review operates on a known implementation snapshot. Manager coordinates canonical memory updates. Worktree alone is not OS-level security isolation. Do not merge/push/deploy without appropriate authorization and verification.

## 9. Validation and phase boundary

Test provider exhaustion mid-task, rate/network failures, unknown reset, auth failure, missing session, incomplete checkpoint, process termination before final response, PC/gateway restart, new conversation and parent reset, expiry/revocation/cancellation, authorized model switch, parallel write conflicts, duplicate execution prevention and incomplete side effects. Verify recovery does not lose approved decisions, redo verified work or execute outside scope. Confirm checkpoints are written independently of specialist completion, actual native hooks/adapters and authorization enforcement operate on installed release, and manager receives compact structured results. Measure checkpoint overhead and tune intervals/retention/retries.

Phase 4 design approved. Initial values are proposed tuning settings, not tested configuration. No runtime code, provider credentials, hooks, wrappers or integrations implemented. Phase 5 context management is next. Preserve approved Phases 1–3 and all baseline constraints.
