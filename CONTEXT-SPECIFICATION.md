# Phase 5 — Context management specification

Date: 2026-12-09  
Status: Implemented for the local rollout. See [Phase 6 closeout](PHASE-6.md) for the runtime configuration and [Phase 7 checks](#10-operational-metrics-and-validation).
Authority: [ARCHITECTURE.md](ARCHITECTURE.md) and the owner-approved Phase 6 context policy.

## 1. Purpose and limits

Project size, conversation length and active working context must remain independent. Optimize for reliable local Qwen3.5-2B management, selective retrieval, minimal unnecessary online tokens, and recovery without dependence on a continuous chat.

- Normal local server capacity: 131,072 tokens (128K).
- Manager capacity follows the active llama.cpp context. Use 64K as a workflow review point for formatted input and reserved output/reasoning.
- Routine target: about 16–32K tokens, not an obligation to fill the budget.
- At approximately 32–48K, proactively remove stale context. At approximately 48K, consider a checkpoint, manual compaction, or handoff.
- The launcher also offers an experimental 256K window. A normal 128K session can use available space beyond 64K when the task warrants it.
- Future online specialists will have model-appropriate budgets and explicit authorization limits.

## 2. Illustrative routine budget

| Component | Approximate tokens |
| --- | ---: |
| System instructions and tool definitions | 6,000 |
| Global and project memory | 6,500 |
| Skill discovery and loaded skills | 3,500 |
| Current task and conversation | 6,000 |
| Tool results and specialist outputs | 6,000 |
| Response and reasoning reserve | 4,000 |
| Total | 32,000 |

Flexible allocations, not individually enforced quotas or measured usage. Include all system messages, chat formatting, tool schemas, injected skills/memory, conversation, tool outputs, reasoning and response reservation. Count each component once. Preserve Phase 1 file splitting and selective-retrieval rules, and Phase 3 role-specific skill visibility. Avoid loading unnecessary toolsets, MCP definitions or project documentation.

## 3. Measurement and enforcement

The manager must not be responsible for estimating its own token usage by intuition. Prefer native Hermes accounting for observation and native compression/pruning. Investigate llama.cpp tokenizer and chat-template support to measure actual serialized input including tool schemas and special tokens; confirm against observed server accounting. Raw file tokens or character counts alone do not measure the formatted model request.

Use the active runtime window when sizing formatted prompts and reserving output. Phase 7 will measure accounting accuracy and behavior near that limit. Keep the 64K review point advisory. If a request approaches the runtime limit, split the work, checkpoint and compact, or move to a fresh session.

## 4. Reduction sequence

Prefer deterministic, low-loss reduction before AI summarization:

1. Prevent unnecessary loading through relevant profiles, tools, memory indexes and skills.
2. Bound incoming information; use search, targeted file ranges, filtered logs, concise structured results and evidence pointers.
3. Prune stale tool results using verified native mechanisms; retain important evidence in its authoritative location.
4. Persist task progress, decisions, risks, approval references and recovery state before compaction/reset.
5. Compact useful conversation context; do not treat summaries as durable memory.
6. Transition to a fresh session if compaction is insufficient or unreliable; restore only relevant project/task context.

Keep large artifacts in workspace or approved runtime evidence storage. Return references and concise summaries instead of silently dropping necessary information. Tool/file size limits are targets to guide chunking and filtering, not authority to delete records or conceal omissions.

## 5. Initial tuning targets

| Setting | Proposed starting value |
| --- | ---: |
| Server model context | 131,072 tokens |
| Workflow review point | 65,536 tokens |
| Compression trigger | 48,000 tokens |
| Proactive pruning trigger | 24,000 tokens |
| Normal output/reasoning reserve | 4,096 tokens |
| Individual file-read target | 16,000 characters |
| Individual tool-result target | 12,000 bytes |
| Context-file size target | 8,000 characters |
| Specialist summary target | 1,000 tokens |
| Compression tail | Lean |

These are approved design starting targets, not validated native YAML keys or immutable runtime values. Verify installed Hermes and llama.cpp support, threshold semantics, ordering, token accounting and actual performance before configuring. Reconcile token-based triggers with the 128K server window; use deterministic wrappers only for verified gaps. Allow task-appropriate output reservation rather than assume 4,096 is always sufficient. Tune against actual measurements while preserving access to the configured runtime window. Keep byte/character targets distinct from token limits.

## 6. Compression and persistent memory

Approved decisions, requirements, progress, unresolved issues and relevant instructions must remain available from canonical project records, not solely a compressed transcript. Persist checkpoints before compression and preserve evidence pointers. Retrieve source code and detailed documents again only when relevant. After compaction reload project index, status and relevant active task, and reconcile evidence as needed. Avoid redundant full memory rereads.

Benchmark local 2B compression for loss of facts, constraints, task identity and approval boundaries. If unreliable, prefer a fresh session recovered from persistent memory. Online auxiliary summarization or reasoning requires authorization. Never rely on a successful final model response to save critical state.

## 7. Specialist context and provider usage

Send scoped assignment, acceptance criteria, relevant decision/file references, project instructions and skills, authorized workspace and recovery checkpoint. Do not send full manager transcript or inject the entire project by default. Specialists retrieve necessary sources in their independent contexts; return concise structured results and evidence references. Use larger context only when justified.

Context optimization is distinct from aggregate provider quota/cost optimization. Repeated compaction and restart can increase cumulative token usage; preserve native continuation and caching where beneficial and authorized. External agents such as Codex may own their context independently; Hermes compression does not necessarily alter their conversation. Adapters must respect their native context behavior and approved usage bounds. Do not force all specialists to the local manager budget.

## 8. Single-slot local inference and background operations

LocalAI.ps1 currently launches llama.cpp with --parallel 1. This is one local inference slot, not a restriction to one client interface or one conversation. Hermes, Llama Chat and other compatible API clients may connect to the same server; simultaneous local generation requests contend for the slot and are generally queued or otherwise handled by the server. Multiple independent online specialist invocations do not consume that local slot. The manager still needs local inference to coordinate them.

Retain one slot initially. Additional slots may change context allocation, KV/cache requirements, throughput and latency; do not change launcher concurrency without benchmarking per-slot capacity and hardware resource behavior.

| Operation | Policy |
| --- | --- |
| Local compression | Sequential |
| Title generation | Local or disabled |
| Background memory review | Avoid concurrent local inference |
| Skill improvement | On demand, changes require approval |
| Periodic checkpoint | Deterministic scripts, not AI summarization |
| Token accounting | Deterministic where feasible |
| Online auxiliary inference | Explicit authorization or covered task approval |

Disable unnecessary speculative/background AI operations initially. Verify native scheduling behavior and avoid deadlocks or re-entrant local calls on the single slot. No claim that every client operation can run simultaneously.

## 9. Session transitions

Prefer a fresh session at major task/phase completion, when switching projects, when compaction is ineffective, or when safely remaining below the working ceiling requires it. Continue useful small conversations when appropriate. A provider change is a task/attempt transition for the specialist and need not reset the manager's conversation.

Before transition persist current state, task IDs, valid authorization references, verified evidence, unresolved issues and next safe action. Restore the relevant project/task via the approved memory initialization/adoption/recovery procedure. Do not automatically run unrelated unfinished tasks or resume without valid authorization. Respect Phase 4 native-session/attempt recovery semantics. Conversation history is optional supporting evidence; project state is authoritative for continuity.

## 10. Operational metrics and validation

Measure initial context, peak manager context, tokens per completed task, compression frequency, online token usage where available, post-compression errors, recovery accuracy and local inference latency. These are bounded operational evidence, not a third AI memory system. Avoid logging private prompts or secrets unnecessarily.

During Phase 7 validation:
- Measure actual formatted request usage and compare native accounting/tokenizer estimates against observed runtime behavior.
- Exercise realistic 16/32/48/64K manager workloads and large tool results; verify the admission invariant, output reserve, threshold behavior and safe handling of oversized inputs.
- Demonstrate selective retrieval and role-scoped skills/tools on representative large projects; quantify permanent overhead and summary/result size.
- Verify checkpoint-before-compaction, correct fresh-session restore, preserved decisions/authorization, and failure recovery with missing transcripts.
- Compare local compression and fresh-session recovery accuracy; tune based on evidence.
- Test competing local clients, background operation scheduling and concurrent authorized online specialists without assuming local parallel generation.
- Verify external provider context/usage monitoring and that no auxiliary online operation bypasses authorization.

The local configuration keeps automatic compaction disabled and requires a local evidence snapshot before manual compaction. Use `hermes handoff` to save durable project progress before a fresh session. See [Phase 6 closeout](PHASE-6.md) for verification and deferred online work.
