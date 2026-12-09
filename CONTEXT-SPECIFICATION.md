# Phase 5 — Context management specification

Date: 2026-12-09  
Status: Approved — Option B (native context management, deterministic budget enforcement and memory-based session transitions).  
Authority: [ARCHITECTURE.md](ARCHITECTURE.md), [MEMORY-SPECIFICATION.md](MEMORY-SPECIFICATION.md), [PROFILE-SPECIFICATION.md](PROFILE-SPECIFICATION.md), [SKILL-SPECIFICATION.md](SKILL-SPECIFICATION.md), [DELEGATION-SPECIFICATION.md](DELEGATION-SPECIFICATION.md). This document governs context policy. Runtime implementation and installed-version validation remain pending.

## 1. Purpose and limits

Project size, conversation length and active working context must remain independent. Optimize for reliable local Qwen3.5-2B management, selective retrieval, minimal unnecessary online tokens, and recovery without dependence on a continuous chat.

- Normal local server capacity: 131,072 tokens (128K).
- Normal manager working ceiling: 65,536 tokens (64K), including formatted input and reserved output/reasoning.
- Routine target: about 16–32K tokens, not an obligation to fill the budget.
- At approximately 32–48K, proactively reduce context; at approximately 48K begin checkpoint/compaction or transition; do not knowingly exceed the 64K working ceiling.
- The remaining server capacity is technical safety headroom, not routine working space. The 256K launcher option remains experimental.
- The 64K ceiling is an operational design choice, not a proven hallucination threshold.
- Online specialists have independent model-appropriate context budgets and authorization/usage limits; the manager's 64K ceiling does not automatically apply to them.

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

Admission invariant for normal manager inference:

    projected_formatted_input_tokens + reserved_output_tokens <= 65536

Account for generated reasoning/tool calls as appropriate to the actual model/runtime. If exact preflight accounting is unavailable, use a conservative estimate and safety margin validated against actual usage; do not label it exact. Bound oversized inputs before model admission, and re-evaluate after tool output, new user input, context injection or compression. If the request cannot fit safely, split the work, checkpoint and compact or transition; stop/report rather than knowingly exceed the ceiling. A native compression threshold alone is not a hard cap. Verify enforcement covers applicable local auxiliary calls as well as normal manager calls. Do not claim an enforced invariant until request-level behavior is tested.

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
| Working ceiling | 65,536 tokens |
| Compression trigger | 48,000 tokens |
| Proactive pruning trigger | 24,000 tokens |
| Normal output/reasoning reserve | 4,096 tokens |
| Individual file-read target | 16,000 characters |
| Individual tool-result target | 12,000 bytes |
| Context-file size target | 8,000 characters |
| Specialist summary target | 1,000 tokens |
| Compression tail | Lean |

These are approved design starting targets, not validated native YAML keys or immutable runtime values. Verify installed Hermes and llama.cpp support, threshold semantics, ordering, token accounting and actual performance before configuring. Reconcile token-based triggers with the 128K server window; use deterministic wrappers only for verified gaps. Allow task-appropriate output reservation rather than assume 4,096 is always sufficient. Tune against actual measurements without silently changing the approved 64K ceiling. Keep byte/character targets distinct from token limits.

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

Before implementation acceptance:
- Measure actual formatted request usage and compare native accounting/tokenizer estimates against observed runtime behavior.
- Exercise realistic 16/32/48/64K manager workloads and large tool results; verify the admission invariant, output reserve, threshold behavior and safe handling of oversized inputs.
- Demonstrate selective retrieval and role-scoped skills/tools on representative large projects; quantify permanent overhead and summary/result size.
- Verify checkpoint-before-compaction, correct fresh-session restore, preserved decisions/authorization, and failure recovery with missing transcripts.
- Compare local compression and fresh-session recovery accuracy; tune based on evidence.
- Test competing local clients, background operation scheduling and concurrent authorized online specialists without assuming local parallel generation.
- Verify external provider context/usage monitoring and that no auxiliary online operation bypasses authorization.

Phase 5 design approved. Actual configuration, wrappers, runtime enforcement and benchmarks remain pending. All five conceptual planning phases are complete. Before implementation, perform the recommended consolidated specification review for contradictions, missing boundaries, unnecessary complexity and implementation dependencies. Phase 6 is implementation, followed by Phase 7 validation and optimization. No runtime code/configuration or inference concurrency changes are made by this document.
