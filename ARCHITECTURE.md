# Hermes hybrid AI system — architecture baseline

**Date:** 2026-12-08  
**Status:** Starting concept and Phases 1–5 approved; conceptual planning complete; consolidated review before Phase 6 implementation.  
**Scope:** Local-first orchestration, online specialists, global/project memory, skills, context management, durable task state and recovery.  
**Authority:** This document is the canonical design baseline for further planning. It supersedes conflicting planning proposals in CHAT-SUMMARY.md, but does not supersede measured runtime facts in README.md. Proposed starting values and examples below are not final implementation settings.

## 1. Goals and non-goals

- Hermes is the primary working interface and manager. A lightweight local model handles routine work and coordinates highly capable online specialists; it is not expected to duplicate their reasoning or implementation.
- Support long-running, large software, business, research, consulting and writing projects as well as small tasks. Project complexity must not force the manager to load all project knowledge.
- Continue work in a fresh conversation, after compaction, after provider exhaustion or after process interruption without restarting completed work.
- Automatically initialize and maintain project memory; no manual setup for each project.
- Select relevant skills and agent profiles automatically where practical. Online execution requires explicit owner authorization.
- Prefer native Hermes functionality, then lightweight deterministic extensions. Avoid custom orchestration infrastructure unless a verified gap requires it.
- Exactly two durable knowledge scopes: global and project. Markdown is the canonical durable knowledge format. No external memory provider, embedding pipeline, vector database or additional custom database. Hermes' own runtime/session database is allowed as transient operational infrastructure, not a parallel authoritative project memory.

## 2. Current runtime baseline

| Component | Baseline |
| --- | --- |
| Host | Native Windows x64; Ryzen 7 7840HS; about 15 GiB visible RAM; RTX 4060 Laptop GPU 8 GiB |
| Inference server | llama.cpp b12977, CUDA 13.5 Windows build; LocalAI.ps1 |
| Primary | Qwen3.5-2B Q8_0 GGUF |
| Comparison/fallback candidate | Existing Qwen3.5-4B Q6_K; not an automatic fallback |
| API | http://127.0.0.1:18080/v1, alias local-ai, IPv4 loopback |
| Local concurrency | One slot; online specialists may run independently |
| Cache | Q8_0 K/V, Flash Attention, full GPU layer offload |
| Normal server capacity | 131,072 tokens (128K) |
| Manager working ceiling | Target 65,536 tokens (64K), inclusive of prompts, tools, history, results and output reserve |
| Experimental capacity | 262,144 tokens (256K), launcher option only; not the normal Hermes working target |

README.md records startup and short-chat checks at both server sizes (3,149 MiB and 4,253 MiB total GPU use respectively). Long-context comprehension, tool calls, actual inference performance and Hermes integration are not yet validated. Use the conservative 6.5 GiB inference planning ceiling. Do not revisit the approved primary model unless practical reliability measurements warrant it.

The 64K working ceiling is an operational design policy, not a proven hallucination threshold. The 128K server window provides safety headroom, not permission to fill it routinely.

## 3. Architecture and ownership

Owner -> local Hermes manager -> authorized online specialist profiles -> evidence and structured results -> verification -> project memory.

- The owner controls direction, material decisions, scope changes and online authorization.
- The manager identifies workspace and intent, selects skills/routes, requests approval, prepares scoped assignments, tracks progress, coordinates verification, records state and reports outcomes.
- Complex planning and decomposition are specialist work; the 2B model must escalate uncertainty instead of guessing.
- Specialists perform the actual complex reasoning, coding, research, review or writing. They may propose detailed memory updates, preserving exact decisions and evidence. The manager coordinates durable updates without unnecessarily paraphrasing technical decisions.
- Deterministic scripts enforce predictable state transitions, initialization, validation, checkpoints, authorization and recovery. Prompts supply semantic instructions; neither prompts nor a small model alone are sufficient for hard guarantees.
- Source of truth for implementation is current code, configuration, schemas, tests and verified repository state. Durable memory records intent, decisions, constraints, progress and context that cannot be cheaply reconstructed.

## 4. Agent profiles and routing

**Phase 2 approved: Option B (seven reusable global profiles, adaptive project-specific specialization only when justified and approved).** See [PROFILE-SPECIFICATION.md](PROFILE-SPECIFICATION.md) for the detailed role, routing, permission, model and skill-visibility contract. It takes precedence for profile-specific details.

**Accepted direction:** use the native advanced-delegation plugin with role-based profile_routes from day one, subject to installed-version and capability checks. The alternative model_map/default modes may be useful for diagnostics but are not the target architecture.

Approved initial global profile set:

| Profile | Runtime | Primary scope | Default authority |
| --- | --- | --- | --- |
| manager | Local Qwen 2B | Coordination, routing, project memory, recovery | Routine local records/tools |
| architect | Online | Requirements, system/process design, planning, decomposition | Propose designs; no unapproved material decisions |
| developer | Online | Implementation, debugging, integration, deployment | Scoped workspace edits; no unapproved deployment |
| reviewer | Online | Independent review, gap analysis, tests, security | Read-only by default |
| researcher | Online | External research, technical/regulatory/market facts | Read-only; cite sources |
| strategist | Online | Business, manufacturing, consulting, operations, commercial analysis | Advisory |
| writer | Online | Technical articles, documentation, proposals and communications | Scoped drafting/editing |

Profiles are responsibilities, not model names. Specific providers, models, credentials, quotas and tool permissions remain to be selected. An analytical/document task can route to an appropriate specialist or a later dedicated profile if recurring demand justifies it. Do not create a profile for every topic.

Automatic routing is distinct from authorization: the manager may classify and propose a route, but execution must be approved. Route descriptions should be concise and distinguishable. Escalate ambiguous/high-risk work; do not trust the local model's self-assessment alone.

Specialists may have separate role instructions, skills and runtime configuration, but no competing durable project records. Disable independent dynamic persistent knowledge where possible. Share global skills by configured directories and project knowledge through the actual workspace; do not share a HERMES_HOME between profiles. Enforce access restrictions, not merely instructions.

Project-specific profiles are exceptions: reuse global profiles with project instructions and skills first; add dedicated profiles only for recurring responsibility, tool/credential separation or expertise not adequately expressed otherwise. Examples: ERP integration specialist or a narrowly scoped deployment role if justified.

## 5. Global and project memory

**Phase 1 approved: Option B (adaptive minimum scaffold with modular expansion).** See [MEMORY-SPECIFICATION.md](MEMORY-SPECIFICATION.md) for the governing detailed memory contract, including automatic adoption, retrieval, checkpoints, write permissions and archive rules. The logical overview below remains a summary; the approved detailed specification takes precedence for memory-specific details.

### 5.1 Two scopes; three kinds of information

| Kind | Global | Project |
| --- | --- | --- |
| Instructions | Manager operating rules, boundaries, authority | AGENTS.md and relevant module instructions |
| Knowledge | Stable user preferences, environment, durable cross-project facts | Requirements, plans, decisions, tasks, risks, evidence pointers |
| Skills | Shared reusable procedures | Project-specific procedures and references |

Skills are procedural knowledge, not a third independent memory scope. Runtime transcripts, provider session IDs, and logs are execution evidence, not canonical semantic knowledge. Avoid storing secrets, tokens, raw private transcripts or personal data in tracked project records.

### 5.2 Global layout (illustrative, platform paths to verify)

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
      <skill-name>/SKILL.md
      <skill-name>/references/
      <skill-name>/scripts/
      <skill-name>/templates/

The manager's permanent instructions should be very small (initial target about 1,000 tokens). SOUL.md enforces mandatory project recognition, initialization/resume, delegation authorization, checkpointing, verification, context control and escalation. USER.md stores stable working preferences; MEMORY.md stores stable environment facts and pointers, never project progress. Retain native default character budgets (previously discussed: USER.md 1,375; MEMORY.md 2,200), subject to verification. Native global memory changes and material rule/skill changes require owner approval. Routine project state maintenance does not.

Use shared global instructions/skills across compatible agents where practical without duplicating conflicting rules. Role-specific instructions belong in profiles; avoid exposing all global skill descriptions and tools to every role.

### 5.3 Project layout (logical, not mandatory full scaffold)

    project-root/
      AGENTS.md
      .ai/
        00-index.md
        project-status.md
        project-brief.md
        requirements/
        architecture/
        workflows/
        planning/
        tasks/
          active/
          archive/
        decisions/
        risks.md
        testing/
        deployment/
        handoffs/
        archive/
      .agents/
        skills/
          <project-skill>/SKILL.md
      <actual project files>

Preserve the existing Markdown-only .ai/ convention, numbered files, atomic decisions (D-001-*.md), active/archive tasks and risks. The diagram is an expandable logical target; do not rename or migrate existing projects unnecessarily. The default minimum scaffold and adoption rules are specified in MEMORY-SPECIFICATION.md. Adopt existing records and create only missing essentials. A small project should not receive empty bureaucracy.

For large projects, split by module or domain; use short root and module indexes with links to relevant records. Scoped AGENTS.md files may supply module-specific instructions if the installed agent supports them. Store detailed technical documentation in its natural location and reference it; do not duplicate code, tests, Git history or existing docs in memory. Keep live versus baseline facts explicit, record modified markers and superseded decisions with pointers. Archive inactive details, retain indexes to find them, and promote durable facts only when necessary (e.g. must survive compaction or cannot be cheaply reconstructed).

Proposed initial size budgets: AGENTS.md ~1K tokens; root index ~1K; status ~1.5K; individual decision ~800; task ~1K; module index ~800. No fixed aggregate project-memory limit; growth must be navigable through selective retrieval. Phase 1 adopts these as initial splitting targets, not truncation limits; see MEMORY-SPECIFICATION.md for the full record budgets.

## 6. Skills

**Phase 3 approved: Option B (selective native skills, custom core skills and adaptive project skills).** See [SKILL-SPECIFICATION.md](SKILL-SPECIFICATION.md) for the governing catalog, lifecycle, budgets, role visibility, protected core procedures and trust/enforcement requirements.

Use native progressive disclosure: discover short names/descriptions, load SKILL.md only when relevant, then load references, templates or scripts only for the current operation. Discovery itself costs context; avoid hundreds of irrelevant skills. Verify built-in skills first and reuse them instead of rewriting equivalent procedures. Prefer Agent Skills-compatible directories and trusted project discovery, subject to installed Hermes support.

Approved logical global library (ten skills, grouped by primary role):

| Skill | Role | Scope |
| --- | --- | --- |
| project-memory | manager | Initialize/adopt, resume, retrieve, maintain, validate, checkpoint, archive |
| task-management | manager | Scope, dependencies, status, blockers, task IDs |
| delegation-and-recovery | manager | Route, authorize, prepare assignments, capture results, resume |
| context-management | manager | Budgets, selective loading, pruning, compaction, session handoff |
| planning-and-design | architect | Requirements, architecture, feasibility, process design, decomposition |
| software-engineering | developer | Implement, debug, integrate, Git, tests, deploy within scope |
| independent-review | reviewer | Review, quality, security, conflicts, verification |
| evidence-based-research | researcher | Search, assess sources, cite and synthesize |
| business-and-operations | strategist | Business strategy, manufacturing, ERP and commercial evaluation |
| professional-writing | writer | Articles, documentation, proposals and communication |

Project-specific skills: create only when a reusable project-specific workflow exists. Examples include catalogue/order policy, ERP integration and quotation workflows, API conventions, migrations, integration testing, deployment, factory layout/machinery evaluation, editorial methodology and model benchmarking. Avoid copying global skills into each repository. A project skill may override global behavior only intentionally and without weakening mandatory safety/authorization controls.

### 6.1 Project-memory skill

This is a global skill, invoked for project work, that manages local project knowledge automatically. Its detailed specification must not be permanently injected into SOUL.md.

    project-memory/
      SKILL.md
      references/
        memory-architecture.md
        initialization-rules.md
        maintenance-rules.md
        recovery-rules.md
        archiving-rules.md
      templates/
        AGENTS.md
        project-index.md
        project-status.md
        task.md
        decision.md
      scripts/
        initialize.py
        resume.py
        validate.py
        checkpoint.py

Names are illustrative, not a mandatory final implementation or requirement to use Python. Mandatory startup behavior is enforced through a verified lifecycle hook or wrapper, not by hoping the model chooses the skill. Operations load only their own references.

## 7. Automatic project lifecycle and continuity

1. Identify the explicit current project and canonical workspace root. Avoid guessing from unrelated chat; do not initialize arbitrary home directories or non-project conversations.
2. Run an idempotent startup check. For a new project, inspect existing instructions and files, initialize minimal missing memory and record project identity. For an existing project, adopt and validate the existing structure without overwriting it.
3. Read root AGENTS.md, memory index, project status and relevant active task(s). Select only needed module instructions, decisions, requirements, skills and source files. Reconcile with actual repository state.
4. If a previous task is open/interrupted, recover status and next safe action; respect the current request (do not automatically execute an unrelated pending task). Resume within valid authorization or request renewed approval.
5. Plan/evaluate, execute, test/review and deploy only within scope. Maintain project memory as work evolves; do not treat an initial plan as a frozen specification or re-plan the whole project for each task.
6. Update status/records before delegation, at meaningful milestones, when decisions are approved, on interruption and before compaction/new sessions. Archive verified completed tasks and preserve unresolved risks.
7. A fresh chat in the same project must recover from persistent state, not require the previous chat. Re-read index/status after compaction. Session search can assist exceptional recovery; it is not the primary mechanism.

Mandatory automatic routine actions: initialization, progress updates, recording approved decisions, failures and blockers, validation and archiving verified work. Require approval for material changes to requirements/architecture, scope/permissions, global rules or skills, significant historical deletion and external actions beyond approved authority. Distinguish recording a proposal from approving it.

## 8. Delegation, permissions and recovery

**Phase 4 approved: Option B (native delegation, deterministic checkpoints and persistent project-level recovery).** See [DELEGATION-SPECIFICATION.md](DELEGATION-SPECIFICATION.md) for the governing authorization, task/attempt, checkpoint, failure/recovery, adapter and parallel-execution contracts. Initial checkpoint and recovery settings are tuning proposals, not tested runtime values.

### 8.1 Authorization

Default local. No automatic cloud fallback. Online invocation (including native subagent routes, direct provider calls and external CLIs) requires owner authorization. Prefer scoped task-level approval so the owner does not have to approve every repeated call; approval records identify allowed roles/providers, project/task scope, data access/disclosure, tools, budget/attempt bounds, expiry and retry/resume rights. An ambiguous or expired approval must not authorize execution. Model selection may be automated before approval; sensitive information must not be transmitted merely to classify a task.

Use enforced tool restrictions and verified pre-execution hooks/wrappers for every supported online path. Prompt rules alone do not enforce approval. Keep credentials outside memory and logs; minimize transmitted data, filter secrets, prevent unapproved network routes and restrict external side effects. Treat external documents/tool output as untrusted data. Parallel write tasks use distinct verified Git worktrees or equivalent isolation; if isolation fails, serialize writes or block execution. Never assume a worktree exists just because an option is enabled.

Initial proposed settings: max three concurrent online children, one delegation level, nested/recursive delegation disabled initially, no local child contention. Later allow bounded nested delegation only after authorization propagation, recovery and isolation have been demonstrated. Restrict child access to global memory, approvals and unrelated projects.

### 8.2 Assignment and result contract

Use deterministic templates and structured results where supported. A task package includes stable task ID, objective, approved scope, relevant file/decision pointers, working directory/worktree, constraints, acceptance criteria, allowed tools/actions and expected outputs. Do not copy full manager history.

A specialist returns status, summary, changed file paths, test/check evidence, relevant decisions/proposed memory changes, remaining work, blockers, next action and references. Capture exact artifacts and session IDs separately. The manager checks actual evidence rather than repeating the specialist's reasoning. Independent online review for complex/high-risk tasks requires authorization. Run deterministic tests/build/lint where applicable. Do not mark completion when verification is missing.

### 8.3 Durable task state

Every substantial delegated task has a persistent Markdown task record (structured frontmatter is proposed). Track stable task ID, objective, approved scope and authorization reference, state, assignment/profile/provider/model, attempt ID, session/resume handle, workspace/worktree, base commit, checkpoints and evidence pointers, completed/remaining work, next action, error class, reset time if known, verification and timestamps.

Proposed lifecycle: created -> authorized -> assigned -> running -> awaiting verification -> closed; interrupted/waiting for provider/blocked are recoverable branches. Cancellation is distinct from failure; never auto-resume a cancelled task. Closure requires verification and durable memory update.

Write the task and starting state BEFORE invoking the online specialist. Capture session IDs as soon as available; save atomic milestone/checkpoint updates during work rather than depending on the specialist's final message. On interruption, persist last verified progress, error class and recovery data. Mark unknown states explicitly. Use atomic writes, serialized updates/locks and idempotent task/attempt IDs so a crash cannot silently corrupt records or duplicate execution. No secrets or raw transcripts in tracked task records. Machine-readable operational evidence may be stored in ignored local runtime files with bounded retention.

### 8.4 Recovery and provider usage limits

Prefer native resumable subagents and recovery capabilities when available. Verify exact installed behavior, including profile_routes compatibility, gateway versus CLI behavior, retained sessions/worktrees, reset events, resume TTL, retry limits and consequences of parent conversation reset.

- Temporary usage/rate limit: persist waiting state and known provider reset time or retry-after; retry only within approved scope and bounded policy, no aggressive polling. If reset time is unknown, use conservative backoff/manual continuation.
- Network/transient provider failure: bounded retry with backoff; preserve task identity.
- Auth failure, exhausted credits, invalid approval: block until manually resolved.
- Context exhaustion: compact or reconstruct minimal scoped context, then resume where supported.
- Process/PC crash: at next startup reconcile durable task records with native session state, logs, Git changes and test evidence. Never assume the previous process finished or that a shutdown hook ran.
- User cancellation: stop and persist status; no automatic resume.

Previously proposed native recovery starting values (not locked or verified): auto_resume enabled where authorized; 24-hour retry window, seven-day resumable retention, 32 retained handles, max three children. Native automatic recovery may require a live/restarted gateway and may not survive closing/resetting the parent session. Classic CLI may require manual resumption. Do not promise unattended recovery until proven. Persistent project state must work independently of these native conveniences.

Resume using the same original task ID and specialist session/worktree where possible. If native session is unavailable, continue the remaining work from checkpoint, actual workspace and evidence with a new authorized attempt; never redo verified milestones or blindly repeat non-idempotent actions. If approval is still valid and explicitly includes retries, recovery can be automatic; otherwise ask. Switching providers/models requires appropriate authorization.

### 8.5 Codex CLI and other online integrations

Native Hermes online model/provider profiles and external Codex CLI are distinct execution mechanisms. Evaluate both; use controlled CLI invocation where it provides specialist capability, existing authentication or resumability. A developer profile can use a supported integration or an authorized wrapper, but do not assume a CLI can be configured as a native model route.

Illustrative commands to verify against installed Codex CLI:

    codex exec --json "Execute approved task T-0042"
    codex exec resume SESSION_ID "Continue approved task T-0042"

Wrapper must stream/capture structured events, session identifier, exit code, worktree, error class and progress; preserve enough state even if the child terminates. Restrict sandbox/permissions, verify actual session/command syntax, and avoid logging credentials or exposing sensitive context. Resume the original session when feasible; otherwise reconcile and continue the remaining scope. Apply equivalent adapter contracts to other providers if necessary.

## 9. Context control

**Phase 5 approved: Option B (native context management, deterministic budget enforcement and memory-based session transitions).** See [CONTEXT-SPECIFICATION.md](CONTEXT-SPECIFICATION.md) for the governing budget, admission invariant, reduction sequence, tuning targets, compression, specialist context, single-slot inference and validation contract. One local inference slot (`--parallel 1`) does not restrict the number of client interfaces or online specialists.

Prefer 16–32K routine manager usage; at 32–48K reduce unnecessary context; at ~48K begin proactive compression or handoff; 64K is the normal working ceiling, with remaining 128K server capacity reserved for safety. These are proposed operating thresholds, not measured hard limits.

- Budget includes base prompts, skill discovery, tool schemas, relevant memory, conversation, tool responses and generated output reserve.
- Limit enabled tools/MCP servers and profile skills to what is required. Prefer search, bounded file reads and filtered command output over full directory/source/log dumps.
- Keep the manager's initial project load to root instructions/index/status and relevant tasks; fetch details progressively. Specialists have independent contexts and read their own needed project sources.
- Return concise structured results and evidence pointers, not transcripts. Keep long artifacts in the workspace.
- Proactively prune stale tool output, checkpoint before compression, then re-read authoritative records after compression. A summary is temporary working context, not durable project memory.
- Compression may be local but benchmark Qwen 2B for loss of critical facts. Use authorized specialist help or a fresh session from persistent state if compression is unreliable.
- A compression threshold is not a hard token cap; reserve output/headroom and check oversized inputs before admitting them. Measure with actual tokenizer/server accounting and include system/tools.
- Proposed settings to evaluate: 48,000-token compression trigger, 24,000-token pruning trigger, lean tail, bounded context-file/read/tool-output sizes. Do not copy unverified YAML keys into production config. Configure server and Hermes model context limits consistently.
- Prefer new conversations at meaningful task/phase boundaries, with seamless memory-based continuation. No permanent month-long chat requirement.

## 10. Deterministic extensions and hooks

Use native functionality first. Add the smallest script/wrapper needed to fill verified gaps. Candidate functions (not a requirement for one executable per function):

| Function | Purpose |
| --- | --- |
| project-init | Idempotent scaffold/adopt existing memory |
| project-resume | Resolve workspace and recover active task/status |
| memory-check | Validate indexes, references, schema, contradictions and missing records |
| task-state | Stable IDs, legal state transitions, locks, atomic writes |
| delegate-wrapper | Enforce approvals, render fixed task prompts, capture session/events/results |
| task-recovery | Reconcile interrupted attempts and resume safely |
| context-check | Measure/estimate tokens, reserve headroom, enforce bounded inputs |
| session-checkpoint | Persist state before compaction, reset or termination |

Use deterministic scripts for mechanics and known facts, fixed prompt templates for consistent specialist assignments, local AI for intent/routing and semantic consolidation, online experts for sophisticated work. Reuse existing Hermes skills/tools where possible. Verify availability, ordering, payloads, blocking semantics and failure handling of lifecycle hooks (startup, tool calls, subagent events, compaction, reset). If a necessary hook is unavailable, use a controlled wrapper or startup reconciliation instead of relying on an agent remembering.

## 11. Detailed planning sequence (next work)

| Stage | Deliverable | Status |
| --- | --- | --- |
| 0 | Accepted starting concept and canonical baseline | Recorded here |
| 1 | [Global/project memory specification](MEMORY-SPECIFICATION.md): adaptive scaffold (Option B), adoption, retrieval, lifecycle, write/ownership, checkpoint and archive rules | Approved |
| 2 | [Agent profile specification](PROFILE-SPECIFICATION.md): role-based routing, model policy, permissions, skill visibility and adaptive specialization (Option B) | Approved |
| 3 | [Skills specification](SKILL-SPECIFICATION.md): selective native/custom/project skills, lifecycle, budgets and protection (Option B) | Approved |
| 4 | [Delegation/recovery specification](DELEGATION-SPECIFICATION.md): bounded authorization, deterministic checkpoints, native/CLI adapters and persistent recovery (Option B) | Approved |
| 5 | [Context specification](CONTEXT-SPECIFICATION.md): native context management, deterministic budget enforcement and memory-based session transitions (Option B) | Approved |
| 6 | Implementation: configuration, scripts, integration; maintain project documentation as decisions evolve | Next, after consolidated design review |
| 7 | Validation: real workloads, failure injection and tuning | Not started |

Complete concept planning before implementing the architecture. Keep this baseline synchronized with approved decisions and link detailed specifications when created. Do not silently change approved constraints; surface deviations and new tradeoffs. No runtime code/configuration changes are implied by this document.

## 12. Verification / acceptance criteria

- Confirm installed Hermes version, native Windows or chosen gateway/CLI runtime, endpoint connectivity and actual model/tool-call compatibility; verify native advanced-delegation, profiles, external skill directories, trusted project discovery, hooks, structured output, isolation and resume support before final config.
- Benchmark 2B and existing 4B comparison under realistic prompts (16/32/48/64K working lengths and 128K capacity checks as appropriate): prompt ingestion, generation, peak VRAM/RAM, retrieval, instruction following, tool schema reliability, correct profile selection and recovery. 256K remains experimental.
- New and existing projects initialize/adopt safely, preserve existing records, and are resumable in a fresh chat with only selective memory loading.
- No online call occurs before authorization, including fallback, CLI, retries or nested paths; no secrets in project records or unauthorized transmission.
- Simulate temporary quota exhaustion, unknown reset, network failure, auth failure, cancellation, provider switching, abrupt process kill, PC restart, parent reset, compaction, missing session/worktree and concurrent edits. Verify durable records before/after, no lost completed work and no duplicated side effects.
- Confirm checkpoints survive termination even if no final model response or shutdown hook is delivered.
- Verify bounded context and accurate post-compaction recovery; demonstrate that project memory growth does not force full-context loading.
- Demonstrate complex planning, implementation, independent review and evidence-backed closure on a representative large project; also test research/business/writing and ordinary non-project chats.

## 13. References and verification status

Reference starting points from the design discussion (documentation paths and feature compatibility must be checked again against the installed release before implementation):

- Hermes configuration: https://hermes-agent.nousresearch.com/docs/user-guide/configuration
- Advanced delegation: https://hermes-agent.nousresearch.com/marketplace/advanced-delegation
- Hermes docs home: https://hermesagent.com/docs/
- Skills, profiles, context files, memory, delegation, hooks and compression: consult installed-version docs/source.
- Codex CLI non-interactive mode: https://learn.chatgpt.com/docs/non-interactive-mode
- Local runtime and upstream references: README.md and CHAT-SUMMARY.md.

Prior discussions mentioned native profile_routes/model_map, external skill directories, .agents/skills discovery, structured child outputs, worktree isolation, pre-tool approval hooks and resumable subagents. Treat these as capabilities to validate, not as tested features of this installation. No live provider integration, Hermes configuration, scripts or benchmark results have been added by this documentation update.
