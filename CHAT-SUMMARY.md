# Hermes hybrid AI setup — discussion summary

> Historical planning record. For the current accepted architecture and further planning, use [ARCHITECTURE.md](ARCHITECTURE.md). For measured local inference startup results, use [README.md](README.md). The original notes below are preserved; later decisions take precedence.

Date: 2026-12-08
Status: Qwen3.5-2B approved as primary local model; implementation and benchmarking pending.

## Objective
Use Hermes Agent as the primary interface, with a local AI model by default and online specialist agents available for selected tasks. Prioritize reasoning, instruction following, tool calling, delegation, and long-context comprehension over local coding performance alone. Target 128K context or higher where practical, without unnecessarily sacrificing intelligence. Hardware constraint: NVIDIA RTX 4060 with 8 GB physical VRAM; assume only 6.5 GB usable for inference (conservatively treat as a 6.5 GiB planning ceiling). Local model handles routine tasks and orchestration; main complex tasks are delegated to online specialists.

## Proposed architecture
- Hermes: agent orchestration, tools, conversation/context management and delegation.
- Local Qwen model served through llama.cpp with CUDA: default reasoning and routine tasks.
- Codex CLI: online specialist for complex coding, debugging and architecture reviews, invoked through a controlled terminal tool (e.g. `codex exec`). Other online models may be integrated via supported providers or tools.
- Shared project memory: Markdown, AGENTS.md and relevant .ai/ documents. Code, configuration, schemas and tests remain authoritative. Avoid duplicate agent-specific project records and unnecessary external memory infrastructure.

## Approved model decision
- Primary: Qwen3.5-2B, GGUF Q8_0 weights as the initial test configuration.
- Existing Qwen3.5-4B Q6_K retained as a comparison baseline and fallback.
- Qwen3.5-9B no longer the default candidate because the realistic VRAM budget is 6.5 GB and complex work will be delegated.
- Other candidates discussed but not selected: LFM2.5-2.6B, Granite 4.1 3B, Gemma 4 E2B. Qwen3.5-0.8B considered too limited for primary orchestration.
- Prioritize reliable tool calls, routing, instruction following, basic reasoning, speed and available memory over standalone specialist performance.

## Initial configuration and context targets
| Setting | Proposed default |
|---|---|
| Model | Qwen3.5-2B |
| Weight quantization | Q8_0 |
| Inference engine | llama.cpp CUDA |
| Initial context target | 131,072 tokens (128K) |
| Experimental upper target | 262,144 tokens (256K) |
| Key/value cache | Q8_0 initially |
| Flash Attention | Enabled where supported |
| Usable VRAM budget | 6.5 GB assumed |

The advertised 256K-class context is not a guarantee that the target fits in VRAM or remains useful. Verify official model limits, GGUF metadata, backend compatibility and actual allocation. Begin at 64K if needed for a stable baseline, then test 128K; attempt 256K only after passing memory, speed, retrieval and tool-call checks. Context includes system instructions, tool definitions, history, tool results and generated output. Do not assume the entire window is available for user documents.

### Previous memory estimates (4B/9B only; illustrative)
| Context | FP16 KV cache | Q8_0 KV cache | Q4_0 KV cache |
|---|---:|---:|---:|
| 64K | 2 GiB | 1.06 GiB | 0.56 GiB |
| 128K | 4 GiB | 2.13 GiB | 1.13 GiB |
| 256K | 8 GiB | 4.25 GiB | 2.25 GiB |

These estimates were discussed for the 4B/9B hybrid-attention architecture, not measured on the 2B model. Do not extrapolate them directly to 2B. Weights, recurrent state, runtime buffers, vision components and display allocations also matter. Higher weight precision does not compensate automatically for fewer parameters. Neither 128K nor 256K is validated on this machine; no lossless quantization or full-GPU fit is guaranteed. Prefer stable 128K (or 64K if necessary) to unreliable 256K. Consider Q6_K weights or lower-precision cache only if measurements justify the trade-off.

## Workload split
Local: routine conversation, basic summarization, file management, memory maintenance, routine tool calls, task classification and delegation.
Online: complex reasoning, advanced research, architecture, strategic planning, complex debugging and software development (Codex CLI). Escalate ambiguous or high-risk tasks rather than relying on the 2B model to reliably self-assess every limitation.

## Proposed delegation policy
- Use local inference by default; start with explicit user-directed delegation before introducing autonomous routing.
- Delegate difficult software engineering tasks to Codex CLI; use online reasoning models for tasks that exceed local capability.
- Require approval for online invocation unless a task class is pre-authorized. Do not send secrets or sensitive project data without authorization.
- Pass a scoped task, project working directory and relevant instructions to each specialist. Respect AGENTS.md, sandbox restrictions, and approval boundaries.
- Verify delegated changes and test results before claiming completion. Avoid concurrent edits to the same project files.

## Next steps / open questions
1. Verify installed Hermes and llama.cpp versions, supported delegation mechanisms, CLI authentication and model/tool-call compatibility.
2. Check free VRAM and available system RAM; benchmark the approved 2B and existing 4B baseline at realistic context lengths (64K, 128K, optionally 256K).
3. Measure prompt ingestion speed, generation speed, peak VRAM/RAM, long-context retrieval accuracy, structured tool-call reliability and delegation success. Compare Q8 and Q4 cache quality.
4. Configure controlled Codex delegation and shared Markdown project memory, then test representative workflows end-to-end.
5. Validate the approved 2B model and select runtime defaults based on measured reliability, not advertised context length alone; revisit model selection if tool-call or routing reliability fails. Verify any Hermes minimum-context requirements against the installed release.

## Reference links discussed
- https://hermes-agent.nousresearch.com/docs/user-guide/configuration
- https://hermes-agent.nousresearch.com/marketplace/advanced-delegation
- https://learn.chatgpt.com/docs/non-interactive-mode
- https://huggingface.co/Qwen/Qwen3.5-2B
- https://huggingface.co/unsloth/Qwen3.5-2B-GGUF
- https://unsloth.ai/docs/models/qwen3.5

References and technical claims are recorded from the conversation; compatibility and availability should be checked before implementation. This document is a planning summary, not a tested installation guide.
