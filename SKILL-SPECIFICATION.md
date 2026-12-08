# Phase 3 — Skills specification

Date: 2026-12-08  
Status: Approved — Option B (selective native skills, custom core skills and adaptive project skills).  
Authority: [ARCHITECTURE.md](ARCHITECTURE.md), [MEMORY-SPECIFICATION.md](MEMORY-SPECIFICATION.md), [PROFILE-SPECIFICATION.md](PROFILE-SPECIFICATION.md). This document governs skills design. Implementation and installed-version validation remain pending.

## 1. Purpose and constraints

Skills are procedural knowledge within the existing global and project scopes, not a third memory layer. Use native Hermes features first; develop custom procedures where native skills cannot satisfy our specific operating contract; introduce project skills only where justified. Do not install hundreds of skills or expose the entire library to every profile.

Use progressive disclosure: concise discovery names/descriptions, load SKILL.md when relevant, then only relevant supporting references/templates/scripts. Discovery and loaded skills consume context. Instructions enforce mandatory rules; skills describe how; scripts perform deterministic operations; hooks or controlled wrappers ensure mandatory procedures actually run. Skills cannot grant permissions.

## 2. Approved logical global library

Ten logical core skills, with native components reused where suitable rather than duplicated:

| Skill | Primary profile | Procedures |
| --- | --- | --- |
| project-memory | manager | Initialize/adopt, resume, retrieve, maintain, validate, checkpoint and archive project memory |
| task-management | manager | Task IDs, scope, dependencies, milestones, progress and blockers |
| delegation-and-recovery | manager | Select route, prepare scoped prompts, enforce authorization, capture execution, checkpoint and resume |
| context-management | manager | Selective loading, token budgets, pruning, compaction and session handoff |
| planning-and-design | architect | Requirements, design, feasibility, workflows and task decomposition |
| software-engineering | developer | Implementation, debugging, integration, Git, tests and scoped deployment |
| independent-review | reviewer | Independent review, gaps, security, contradictions, evidence and verification |
| evidence-based-research | researcher | Research methods, source validation, citations and synthesis |
| business-and-operations | strategist | Strategy, manufacturing, commercial evaluation, costing and process improvement |
| professional-writing | writer | Articles, proposals, documentation and communication |

The first four are protected core manager procedures. The six specialist skills primarily define the owner's working methodology and expected outcomes; avoid generic tutorials that strong online models already know. Expose only role-relevant skills by default. Specialists also load scoped project skills. Shared mandatory rules apply regardless of skill visibility. Profiles remain separate; global skill sharing uses approved directories without sharing HERMES_HOME.

## 3. Native skill candidates

Inventory the installed release before writing or installing anything. Review the official [bundled skill catalogue](https://github.com/NousResearch/hermes-agent/blob/main/website/docs/reference/skills-catalog.md) and verify names, availability, prerequisites, content, permissions and compatibility.

| Candidate from prior review | Intended profile | Purpose |
| --- | --- | --- |
| codex | manager | Controlled Codex CLI invocation |
| hermes-agent | manager | Hermes configuration and diagnostics |
| github | developer | Scoped repository operations |
| codebase-inspection | architect, reviewer | Existing software assessment |
| github-code-review | reviewer | Pull request review |
| architecture-diagram | architect | System diagrams |
| docx | writer | Document creation |
| llama-cpp | developer | Local inference configuration |
| hermes-agent-skill-authoring | manager | Skill maintenance |

These are candidates, not confirmed installed or automatically authorized capabilities. Reuse only when they comply with the approved architecture and delegation boundaries. Other skills (Docker, spreadsheets, presentations, MCP development, etc.) may be proposed when needed. Prefer lean profile-specific catalogs and native external skill directories where supported. Verify discovery and any bundle functionality in the installed release. Do not assume a skill enables a missing tool or grants authority.

## 4. Skill format and budgets

Prefer Agent Skills-compatible layout:

    skill-name/
      SKILL.md
      references/
        procedure.md
        validation-rules.md
      templates/
        task-template.md
        output-template.md
      scripts/
        execute.py
        validate.py

Only SKILL.md is mandatory; other directories are optional. Names and script language are illustrative. Include a concise discovery description, clear activation conditions, inputs, preconditions, workflow, output/acceptance criteria, failure handling and references to applicable instructions. Avoid copying mandatory rules or project facts into many skills; point to canonical sources.

| Component | Initial splitting/size target |
| --- | --- |
| Discovery description | 30–60 tokens |
| Manager SKILL.md | 500–1,000 tokens |
| Specialist SKILL.md | 1,000–2,000 tokens |
| Supporting reference | Around 2,000 tokens per file |
| Script | Not a model-context cost when executed directly without source injection; bound stdout/stderr and result size |

These are review/splitting targets, not truncation limits. Preserve necessary procedures by moving details to linked references. The Phase 5 context specification governs overall accounting.

## 5. Project-specific skills

Default location .agents/skills/<skill-name>/SKILL.md in the identified project workspace, subject to verified native discovery and trust support. For non-Git projects or unsupported discovery, use an explicitly approved compatible local loading mechanism rather than inventing another memory scope.

Examples (not required scaffolding):
- Large software: database migrations, API conventions, integration/release verification.
- ERPNext: custom integrations, document workflows, accounting validation.
- Product commerce: catalogue configuration, order lifecycle and policy testing.
- Manufacturing consulting: factory layout, machine selection and process mapping.
- Technical writing: editorial methodology and publication workflow.
- Local AI infrastructure: model benchmarking, inference validation and diagnostics.

Create a project skill for a recurring procedure, costly failure mode or genuine capability gap, not every one-off task. Reuse the global library before creating local equivalents. Store facts and decisions in canonical project memory, procedural steps in skills. Do not duplicate a global skill unless an intentional, approved specialization is needed.

## 6. Lifecycle and ownership

1. Identify recurring workflow or gap.
2. Search existing native/global/project skills before proposing a new one.
3. Propose scope, activation conditions, relevant roles, expected value and risks.
4. Obtain owner approval before creation or material modification, installation or retirement.
5. Author/reuse, validate dependencies and scripts, and test in a controlled workspace.
6. Automatically select and load relevant approved skills within existing task authorization.
7. Record failures and propose refinements; do not silently rewrite operational rules.
8. Retire obsolete skills from active discovery, retaining necessary history and pointers.

Routine skill invocation does not require separate permission unless the action itself does. Skill authoring/installation is not implied by automatic memory maintenance. Use source control/version references for changes where appropriate; approval to edit a skill is not approval to push remotely. Manager coordinates the catalog; specialists may propose role-relevant improvements. Keep skill metadata/discovery concise and avoid unnecessary permanent prompt injection.

## 7. Precedence, trust and enforcement

Distinguish protected core system skills (the four manager skills) from operational skills that may be customized at global/project scope. Native Hermes may prioritize project skills with matching names and external directories may not be read-only; verify exact resolution behavior.

Prevent a project override or untrusted skill from replacing protected memory, delegation, recovery or context procedures. Enforce trusted paths/identities, collision checks and actual access restrictions for core procedures and their scripts; do not rely on naming alone. Reject ambiguous or unapproved protected-name collisions. Project instructions cannot weaken global authority, task authorization or approved memory rules. Validate skill content and scripts before trust; treat external content as untrusted. No skill can grant filesystem, network, provider, deployment, credential or other external permissions beyond the existing authorization. Do not let native CLI/provider skills bypass the approved delegation wrapper.

## 8. Deterministic execution

| Core skill | Deterministic functions |
| --- | --- |
| project-memory | Idempotent initialization/adoption, validation, checkpoint, archive/index maintenance |
| task-management | Unique ID allocation, legal state updates, dependency/status tracking |
| delegation-and-recovery | Render scoped assignment/resume templates, validate authorization, persist events/results and reconcile interrupted attempts |
| context-management | Token measurement/estimates, bounded tool outputs, budget checks and handoff preparation |

Do not equate deterministic mechanics with semantic judgment. Local manager chooses the procedure and interprets routine context; online specialists handle complex reasoning and provide structured evidence. Mandatory checks run via verified hooks or wrappers even if the model forgets the skill. Reuse common script functions instead of multiple competing implementations. Capture checkpoints before execution and during progress; never depend on a final specialist response to persist task state.

## 9. Validation and phase boundary

- Inventory installed native skills, verify role-specific discovery, external directories, project discovery, priority and trusted-path behavior.
- Demonstrate progressive loading and measure discovery/SKILL.md/reference overhead.
- Verify protected skill collisions fail safely and unapproved changes cannot become active.
- Test core procedures against new/existing projects, task interruption, fresh conversations and compaction; confirm authorization gates cannot be bypassed through skills.
- Test specialist skill selection, reuse across projects and non-Git workspace behavior.
- Verify bounded script output, input validation, deterministic behavior, error handling and recovery.

Phase 3 design approved. Actual skill files, runtime paths, scripts and native installations remain pending. Phase 4 defines delegation and recovery including approval/state/adapter contracts; Phase 5 defines context enforcement. No changes to runtime code/configuration are made by this document.
