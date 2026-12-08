# Phase 2 — Agent profile specification

Date: 2026-12-08
Status: Approved — Option B (global profiles by default, additional project-specific profiles only when justified and approved).
Authority: [ARCHITECTURE.md](ARCHITECTURE.md) and [MEMORY-SPECIFICATION.md](MEMORY-SPECIFICATION.md). This specification governs the profile design. Runtime implementation and compatibility validation remain pending.

## 1. Organization and responsibilities

Use the native advanced-delegation plugin with role-based profile_routes from day one, subject to verification on the installed release. Seven reusable global profiles are approved, including one local manager and six online specialists. Profiles represent roles, not model names or individual conversations.

| Profile | Runtime | Primary responsibilities | Boundaries |
| --- | --- | --- | --- |
| manager | Local Qwen3.5-2B Q8_0 | Understand intent; resolve project; select profile/skill; prepare assignment; obtain approval; track execution; coordinate verification, memory and recovery | Do not duplicate complex specialist reasoning; escalate uncertainty; no unapproved cloud invocation or material changes |
| architect | Online | Requirements, feasibility of technical designs, system/process design, workflows, architecture, task decomposition and implementation planning | Propose rather than approve fundamental decisions; no unapproved design changes |
| developer | Online | Implementation, debugging, integration, tests and scoped deployment preparation | No independent redesign of approved architecture or unauthorized deployment |
| reviewer | Online | Independent review, evidence validation, quality/security, gaps, contradictions, verification | Report findings; do not silently fix or self-approve them |
| researcher | Online | Technical, regulatory, product, market and other external research; evaluate sources | Do not invent evidence or make business decisions |
| strategist | Online | Business strategy, manufacturing, consulting, operations, commercial feasibility and analysis | Advisory; no unauthorized implementation of decisions |
| writer | Online | Technical articles, proposals, documentation, communication and editing | Do not invent facts or change approved requirements |

Complex analytical/document tasks can route to the appropriate role with relevant skills. Do not add separate global profiles for every framework, topic, debugging, testing, deployment or domain. The approved role count is the initial baseline, not a prohibition on approved future changes.

## 2. Model selection and provider boundaries

Separate route/profile identity from provider/model identity. Select models based on actual capability, cost/usage constraints, reliable tool use, context and provider availability, not brand alone.

| Profile | Desired model capability |
| --- | --- |
| manager | Reliable local tool calls, fast inference, routing and instruction following |
| architect | Advanced reasoning, requirements and long-context comprehension |
| developer | Agentic coding, debugging, tool execution |
| reviewer | Analytical rigor and independent verification |
| researcher | Web research, source evaluation and synthesis |
| strategist | Commercial and complex reasoning |
| writer | Instruction following, language and writing quality |

Profiles may share an online provider/model. Each specialist has a configurable primary model and optional alternative. Exact provider/model IDs, API/CLI authentication, quotas and integration methods are not selected by this phase. Changing to an alternative at runtime requires coverage by the owner's approved authorization; otherwise wait or request permission. No automatic unapproved cloud fallback. Changing persistent profile configuration, credentials, model assignments or authority requires owner approval. The local manager remains Qwen3.5-2B Q8_0; the 4B model is a comparison/fallback candidate, not automatic.

Native Hermes provider/model delegation and external Codex CLI execution are different integration mechanisms; do not assume a CLI can be used as a native profile model. Phase 4 specifies controlled adapters.

## 3. Automatic routing

Classify by requested outcome and task state rather than keyword matching. Use concise distinguishable route descriptions, fixed routing examples and native profile_routes where supported. No separate intelligent routing engine unless demonstrated necessary. Local classification/route proposal is allowed before online authorization; online invocation is not.

| Intent | Route |
| --- | --- |
| Routine local operation, memory, recovery | manager |
| Plan an ERP or design a system/workflow | architect |
| Evaluate commercial feasibility or manufacturing operations | strategist |
| Implement approved module or debug code | developer |
| Independently find defects, gaps or security issues | reviewer |
| Verify current external information/regulations | researcher |
| Draft or revise an article or communication | writer |
| Resume interrupted assignment | manager, then existing specialist/session if authorized |

The manager may propose a sequence of specialists, e.g. strategist (when necessary), architect, owner approval of material decisions, developer, reviewer, manager consolidation. Obtain online authorization before every invocation or through a valid scoped task-level authorization covering the sequence. Do not confuse approval of architecture with authorization of online execution. Avoid unnecessary multi-agent workflows. If ambiguity or complexity exceeds local judgment, escalate to owner or an authorized planning specialist rather than inventing a decomposition. Independent review is distinct from implementation; no mandatory multi-agent consensus for trivial tasks.

## 4. Permission model

Default capabilities are upper bounds, not blanket permission. Restrict per task, workspace and approved purpose.

| Profile | Project read | Scoped write | Terminal | Web research |
| --- | --- | --- | --- | --- |
| manager | Relevant project | Routine local work and canonical memory | Restricted | Local tools by default; external calls only within authorization |
| architect | Relevant project | Assigned design documents/proposals | Restricted | If authorized |
| developer | Relevant project | Assigned implementation files | Authorized commands within scope | If authorized |
| reviewer | Relevant project | No source edits by default; return review output | Verification only, isolated where tests write | If authorized |
| researcher | Relevant files | Assigned research output only | Restricted | If authorized |
| strategist | Relevant files | Assigned analysis output only | Restricted | If authorized |
| writer | Relevant files | Assigned drafts/documents only | Restricted | If authorized |

No specialist has implicit authority to deploy, modify credentials, push remotely, delete important files, purchase or perform unrelated external actions. Reviewer findings do not constitute approval to implement changes. The manager retains canonical memory coordination; specialists can propose precise memory changes and supply task evidence. Preserve Phase 1 rules for owner approval of global memory/rules/skills and material project decisions.

Hermes profiles isolate configuration/state, not necessarily OS filesystem access. Enforce actual least-privilege tool restrictions, workspace and execution isolation, and authorization boundaries. A role prompt alone is not a sandbox. Separate Git worktrees for concurrent write tasks, verify isolation, serialize or block if unavailable. Non-Git projects require equivalent scoped isolation or serialized writes. Prevent access to unrelated projects, secret stores and manager approval controls. Phase 4 specifies the approval enforcement and recovery contracts; Phase 6 validates mechanisms.

## 5. Logical profile contract and skill visibility

Every profile has a role ID, concise route description, fixed role instructions, model primary/optional alternative, task-scoped capability defaults, relevant skills, memory policy, and explicit external execution boundary. This is a conceptual contract, not native Hermes YAML syntax. Keep profile instructions within the Phase 1 target of approximately 1,000 tokens.

| Profile | Initial global skill visibility |
| --- | --- |
| manager | project-memory, task-management, delegation-and-recovery, context-management |
| architect | planning-and-design |
| developer | software-engineering |
| reviewer | independent-review |
| researcher | evidence-based-research |
| strategist | business-and-operations |
| writer | professional-writing |

These are the planned logical skills; Phase 3 inventories native equivalents and finalizes the actual catalog. Expose only relevant global/project skills and tools. All profiles receive mandatory shared instructions appropriate to their role, task and approved project, but do not inject every detailed management procedure into every specialist.

Profiles have separate homes/configurations and fixed role instructions. Do not share HERMES_HOME across profiles. Disable independent durable specialist knowledge where supported; share canonical project memory via the workspace and approved global skills via shared directories. Session transcripts and execution logs are supporting runtime evidence only. Load only scoped project records and instructions, not the manager's full transcript or unrelated user memory.

## 6. Option B: adaptive project-specific specialization

Global profiles are the default. Reuse role instructions, project context and project-specific skills before introducing another profile. A project-specific profile may be proposed only when a recurring responsibility, capability requirement, tool/credential separation or specialization cannot be adequately met by existing profiles plus skills.

Examples: ERP integration, database specialist, dedicated deployment or production engineering. These are examples, not mandatory profiles. Automatically recommend a justified role if needed; creation and material configuration changes require owner approval. Do not generate a full agent team for every project. Project-specific profiles must obey the same authorization, memory, skill and permission rules; they do not introduce another durable memory scope.

## 7. Lifecycle and continuity

Profile = reusable persistent role configuration; execution = task-specific attempt; native conversation = resumable supporting state where available; task ID = persistent project identity; project knowledge = shared Markdown; permissions = scoped authorization.

On quota exhaustion or interruption preserve the task, profile, checkpoint and last verified progress. Resume original native session/workspace when supported and within valid authorization. If unavailable, reconstruct only remaining work from persistent task record and actual project state, with a newly authorized attempt as needed. Provider switch does not create a new task. Do not retry completed side effects blindly. Phase 4 governs exact state transitions, approval envelope, retry limits, resume and adapters.

## 8. Validation and phase boundary

Before implementation is accepted:
- Confirm installed advanced-delegation/profile_routes support, profile configuration isolation, skill directories and actual model/provider capability.
- Verify representative routing across development, design, research, review, business and writing; test ambiguous requests and multi-stage tasks.
- Prove online invocation, fallback and profile changes cannot bypass authorization; verify access restrictions and actual workspace isolation.
- Test specialist skill visibility and scoped memory loading; prove no competing durable specialist knowledge.
- Verify same-task recovery after quota exhaustion, unavailable sessions and authorized provider change.
- Measure role instruction/tool overhead and local manager tool-call/routing reliability.

Phase 2 design is approved. No runtime profile files, provider assignments, credentials, permissions enforcement or code are implemented by this specification. Phase 3 (skills) is next; Phase 4 finalizes delegation/recovery and Phase 5 context limits. Preserve Phase 1 and all accepted baseline constraints.
