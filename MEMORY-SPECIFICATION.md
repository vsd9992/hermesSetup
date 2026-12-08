# Phase 1 — Global and project memory specification

Date: 2026-12-08  
Status: Approved — Option B (adaptive minimum scaffold with modular expansion).  
Authority: Detailed memory specification under [ARCHITECTURE.md](ARCHITECTURE.md). This document governs Phase 1 decisions; implementation is pending. Later phases must preserve its approved boundaries or explicitly record approved changes.

## 1. Scope and principles

Exactly two durable knowledge scopes: global and project. Each includes instructions, knowledge and skills. Markdown is the canonical format (structured frontmatter permitted). No additional durable agent-specific memory, custom database, embeddings, memory daemon or external memory provider. Hermes native runtime/session storage, ignored operational evidence and Git history are supporting infrastructure, not competing semantic memory.

Store knowledge that cannot be cheaply reconstructed or must survive a conversation/task interruption. Do not duplicate source code, existing documentation, tests, logs or Git history. Durable requirements describe intent; source files/configuration/schema/tests establish implementation reality. A discrepancy is a deviation to investigate, not permission to change approved intent. Keep plans living, distinguish proposals from approvals, and distinguish baseline from current facts.

The local manager owns memory coordination; online specialists provide detailed knowledge and proposed changes, not separate durable project records. Scripts handle deterministic mechanics. Skills are on-demand procedures, not another memory scope.

## 2. Global memory

Use native Hermes home/configuration. Logical layout (verify actual paths in the installed release):

    HERMES_HOME/
      config.yaml
      SOUL.md
      memories/
        USER.md
        MEMORY.md
      profiles/
        architect/
        developer/
        reviewer/
        researcher/
        strategist/
        writer/
    shared-global-skills/
      <skill>/SKILL.md
      <skill>/references/
      <skill>/scripts/
      <skill>/templates/

| Item | Purpose | Initial size target |
| --- | --- | --- |
| SOUL.md | Minimal mandatory manager rules, authority, memory lifecycle, verification and escalation | 1,000 tokens |
| USER.md | Stable preferences and working style | 1,375 characters |
| MEMORY.md | Stable environment facts and pointers | 2,200 characters |
| Specialist profile instructions | Role and boundaries; no independent project history | 1,000 tokens per profile |
| Skills | Reusable procedures and supporting assets | Loaded on demand |

Native character limits are previous documented defaults, to be confirmed on the installed release. Keep global memory bounded and concise, and treat it as a startup snapshot unless runtime refresh has been verified. Global memory changes may be proposed automatically but require owner approval. No project progress, temporary tasks, secrets, duplicate instructions or full chat records in global memory. Profiles maintain distinct homes/configurations; share approved role-filtered skills and project workspace knowledge, not the same HERMES_HOME. Disable independent specialist durable memory where supported. Detailed skill and profile specifications follow in later phases.

## 3. Option B: adaptive project structure

The following is the default minimum scaffold for new projects:

    project-root/
      AGENTS.md
      .ai/
        00-index.md
        project-brief.md
        project-status.md
        risks.md
        tasks/
          active/
          archive/
        decisions/

Directories can be created on first use when empty; initialization must establish the logical capabilities and index pointers. Do not create placeholder records for decisions/tasks that do not exist. Git does not track empty directories; scripts must tolerate this.

Extend only as justified:

    .ai/
      requirements/
      architecture/
      workflows/
      planning/
      testing/
      deployment/
      feedback/
      handoffs/
      archive/
    .agents/skills/
      <project-skill>/SKILL.md
      <project-skill>/references/
      <project-skill>/scripts/

These are default locations, not mandatory duplicate documentation. Prefer references to canonical project docs already present. Existing .ai/ structures (including previous numbered layouts) must be adopted, not destructively migrated or renamed. Record their equivalent paths in the index and create only missing capabilities. Preserve existing AGENTS.md and other instruction files; append or propose minimal compatible changes rather than overwrite or weaken existing rules. Flag conflicting instructions. Git is optional; non-software and non-Git projects use the same logical scaffold in a known, explicit workspace. For non-Git projects use available file evidence rather than fictitious commit/worktree metadata.

## 4. Required records and budgets

| Record | Required content | Initial splitting target |
| --- | --- | --- |
| AGENTS.md | Project rules, memory entry point, scope/verification constraints | 1,000 tokens |
| 00-index.md | Stable project identity, canonical record pointers, navigation, module and archive pointers | 1,000 tokens |
| project-brief.md | Objective, scope, constraints, success criteria; proposal/approval distinction | 2,000 tokens |
| project-status.md | Current phase, active task IDs, pending decisions, blockers, next actions | 1,500 tokens |
| risks.md | Unresolved risks, impact, mitigation, status and references | 1,500 tokens |
| Individual task | Scope, progress, evidence, recovery and verification | 1,000 tokens |
| Individual decision | Decision, rationale, alternatives, impact and references | 800 tokens |
| Module index | Scoped navigation and cross-module dependencies | 800 tokens (baseline target) |

Targets are splitting/review triggers, not truncation rules or measured token counts. Preserve knowledge when splitting; keep concise indexes and link overflow. No fixed total project memory cap. For larger projects split records by module/domain and maintain cross-module decision and dependency pointers. Each fact has a canonical home; indexes reference rather than duplicate. Module-specific AGENTS.md files are permissible if supported, and must not weaken root/global authority. The status/index should remain concise even with many active tasks; point to further task lists when necessary.

Authority by information type:
- Approved requirements/decisions establish intended behavior.
- Current source, configuration, schema and verified tests establish observed implementation.
- Task records and execution evidence establish progress (reconcile if stale).
- Approved plan and current status establish next actions.
- Archives, prior records and Git history establish historical context.

## 5. Retrieval and context

Load progressively, not all levels unconditionally:
0. Global instructions and native memory at session start.
1. Root project instructions, index and status when working in the project.
2. Relevant active task and module index for the current request.
3. Only relevant decisions, requirements, project brief, constraints and skills.
4. Detailed source/docs/evidence as needed to verify or execute.
5. Archived records and prior conversation search only for exceptional recovery.

The manager need not read specialist source material merely to assign or consolidate the work. Specialists retrieve the relevant scoped sources in their own context. Use search and bounded reads. Re-read index/status and relevant task state after compaction; avoid redundant re-reading when verified current. Root index + status should identify where to investigate uncertainty, not contain all knowledge.

Initial memory allowance about 6.5K tokens: global instructions/native memory 2K, project AGENTS 1K, index 1K, status 1.5K, one relevant task 1K. Excludes system/tool prompts, skills, conversation and results. This is an illustrative budget, subject to measurement, not a hard token cap. Preserve 64K normal manager working ceiling and 128K server capacity. Detailed context enforcement is Phase 5.

## 6. Automatic initialization, adoption and recovery

The global project-memory skill specifies how. Minimal mandatory SOUL.md rules and a verified startup hook/wrapper enforce when. An observational hook alone must not be treated as guaranteed enforcement. Do not initialize arbitrary home folders or ordinary non-project chats.

On entering an identified project, starting a fresh chat, switching workspace or recovering after interruption:
1. Resolve canonical workspace/project identity and relevant branch/worktree when applicable. If ambiguous, avoid writes until identified. Do not confuse clones or sibling projects.
2. Inspect instructions and existing memory. Initialize missing essentials idempotently, or adopt existing records and establish canonical pointers without overwriting.
3. Validate required capabilities, index links, schema, incomplete writes, conflicts and outstanding task references. Distinguish missing records from empty/unneeded directories.
4. Read root instructions/index/status; identify relevant open tasks and outstanding decisions.
5. Reconcile with actual files, Git state where available, execution evidence and recorded authorization; mark uncertainties rather than fabricate progress.
6. Continue the requested work from the last safe checkpoint; report blockers and relevant unfinished tasks. Do not automatically run an unrelated pending task or online work lacking valid authorization.

No manual per-project memory setup. The skill may load only the relevant initialization/resume/maintenance/checkpoint/archive references. A fresh conversation must be sufficient to continue work without relying on the prior conversation transcript. Compaction is temporary continuity, not a replacement for persistent memory.

## 7. Continuous maintenance and task promotion

Promote work to a persistent task when delegated, multi-milestone, significantly modifying the project, causing external side effects, or needing to survive a session boundary/compaction. Trivial requests do not need task records.

| Event | Durable action |
| --- | --- |
| Substantial task created | Stable ID, objective, scope, acceptance criteria |
| Before delegation | Scope, authorization reference, starting state and checkpoint |
| Specialist starts | Attempt and execution references as soon as available |
| Meaningful milestone | Verified progress, remaining work and evidence |
| Decision approved | Create/supersede decision, link affected records |
| Requirements changed | Update approved canonical requirement; distinguish proposal |
| Interruption or quota exhaustion | Record last known state, reason, recovery pointers and next action |
| Before compaction/reset | Checkpoint current state; reload essential records afterward |
| Verification finished | Evidence and outcome; close only if verified |
| New session/startup | Reconcile and recover from persisted state |

Record updates during execution, not only at final response/shutdown. A hard crash may prevent final hooks; pre-execution durable records and intermediate checkpoints must be sufficient to start reconciliation. A claim of successful work without evidence is not verification.

## 8. Task record contract

Default path .ai/tasks/active/T-0042.md (stable ID; optional descriptive suffix). Archived records retain their IDs. Allocate unique IDs safely under concurrent activity. A task record may use YAML frontmatter plus readable Markdown. Logical required fields, conditional where inapplicable:

- ID, title, module/domain, objective, approved scope, acceptance criteria.
- Current state, assigned profile, authorization reference, attempt/checkpoint references, timestamps.
- Completed/remaining work, verification status and evidence pointers, blockers and next safe action.
- Recovery context: interruption class, provider reset time if known, workspace/worktree/base revision and native session/attempt references or pointers to local runtime records.
- Record unknowns explicitly and omit inapplicable Git/provider fields.

Illustrative format (not a real task):

    ---
    id: T-0042
    status: waiting_for_provider
    module: inventory
    assigned_profile: developer
    approval_ref: AUTH-0042
    attempt: 1
    checkpoint: CP-003
    verification: pending
    ---
    # Inventory reservation
    ## Objective
    Implement inventory reservation workflow.
    ## Acceptance criteria
    Prevent duplicate stock allocation.
    ## Completed
    Reservation schema and allocation service (evidence linked).
    ## Remaining
    Concurrency tests and API integration.
    ## Blocker
    Online provider usage limit.
    ## Recovery
    Resume existing execution if available and authorized.
    ## Next action
    Verify the workspace and continue tests.

Task ID persists across conversations, specialist switches and retry attempts. The delegation/recovery phase will finalize the exact state machine, attempt/authorization format and provider adapter contract. Never store credentials or raw private transcripts in tracked memory. Sensitive local paths, session handles, raw events/logs and other operational evidence belong in ignored, access-restricted local runtime storage with references and bounded retention. Runtime evidence is not a new durable semantic memory layer. Recovery must degrade safely if the native session/handle is missing, using persistent task state and actual project evidence.

## 9. Decision and archive contract

Use atomic records, e.g. .ai/decisions/D-001-inventory-reservation.md:
- ID, title, status (proposal or approved; superseded where relevant), approval reference/date when applicable, links to supersedes/superseded-by.
- Decision statement, rationale, alternatives considered, impact and related requirement/task pointers.

When changed, create a superseding record; retain historical rationale. Do not present proposals as decisions. Record implementation deviation separately. Maintain archive/index pointers after moving verified completed tasks or superseded detail; preserve stable IDs, relevant evidence, outstanding risks and links. Archive does not mean delete. Significant historical deletion requires approval. Archive details need not load during ordinary sessions.

## 10. Ownership, reliability and permissions

The manager coordinates canonical updates; specialists can draft precise semantic changes or produce task evidence. Do not have parallel agents overwrite shared root status or compete for the same canonical records. Scripts serialize writes/ID allocation, use atomic replacement, validate state and reconcile incomplete multi-file operations at startup. Treat locks/atomic file writes as per-operation safety, not automatic multi-file transactional guarantees. Preserve existing user edits; detect conflicts and avoid destructive overwrite.

| Operation | Permission |
| --- | --- |
| Initialize/adopt missing project memory | Automatic within identified workspace |
| Update progress, evidence, risks, blockers and indexes | Automatic |
| Record approved decisions | Automatic |
| Split oversized records and archive verified completed tasks | Automatic |
| Change approved requirements, architecture or scope | Owner approval |
| Change global memory, rules or skills | Owner approval |
| Significant historical deletion | Owner approval |
| Git commit/push, external disclosure or online model invocation | Separate authorization as applicable; not implied by routine memory maintenance |

Use minimal native facilities plus deterministic scripts/templates for initialization, validation, checkpoints and recovery. Keep semantic judgment in the local manager or authorized specialist, rather than claiming a deterministic script can assess every contradiction. No secrets in tracked memory. Project scripts and skills are untrusted until verified; mandatory rules and approval boundaries cannot be weakened by project overrides.

## 11. Acceptance tests and phase boundary

Before calling memory implementation reliable:
- Initialize a new small project twice without duplicate/overwritten records; adopt a populated legacy .ai/ structure and a non-Git workspace.
- Recover a large project using bounded root/index/status and relevant records, not full project injection.
- Start a fresh chat, compact a chat, switch workspace and resume an interrupted task without losing approved decisions or redoing verified work.
- Terminate an online specialist and kill the manager before final output; validate last persisted checkpoint and reconcile actual files/evidence on restart.
- Simulate simultaneous updates, stale pointers, interrupted writes and archive moves; validate no corruption, lost decisions or silent overwrite.
- Confirm unapproved online execution, destructive memory changes and remote pushes do not occur through automatic maintenance.

Phase 1 design is approved. Exact installed Hermes paths/defaults, skill discovery, startup/compaction hook semantics, runtime state locations and script mechanisms remain to be validated before implementation. No code/configuration changes are implied. Phase 2 (agent profiles) is next; Phase 3 defines the skills, Phase 4 finalizes delegation/recovery and Phase 5 finalizes context enforcement. Preserve this specification in all later phases.
