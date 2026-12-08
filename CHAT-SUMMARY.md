# Hermes hybrid AI setup — discussion summary

Date: 2026-12-08
Status: Proposed architecture and model shortlist; implementation and benchmarking pending.

## Objective
Use Hermes Agent as the primary interface, with a local AI model by default and online specialist agents available for selected tasks. Prioritize reasoning, instruction following, tool calling, delegation, and long-context comprehension over local coding performance alone. Target 128K context or higher where practical, without unnecessarily sacrificing intelligence. Hardware constraint: NVIDIA GPU with up to 8 GB VRAM.

## Proposed architecture
- Hermes: agent orchestration, tools, conversation/context management and delegation.
- Local Qwen model served through llama.cpp with CUDA: default reasoning and routine tasks.
- Codex CLI: online specialist for complex coding, debugging and architecture reviews, invoked through a controlled terminal tool (e.g. `codex exec`). Other online models may be integrated via supported providers or tools.
- Shared project memory: Markdown, AGENTS.md and relevant .ai/ documents. Code, configuration, schemas and tests remain authoritative. Avoid duplicate agent-specific project records and unnecessary external memory infrastructure.

## Model selection discussed
| Model | Proposed role | Advertised context discussed |
|---|---|---|
| Qwen3.5-9B | Primary candidate; stronger reasoning and tool calling | 256K |
| Qwen3.5-4B | Lightweight fallback; existing Q6_K candidate | 256K |
| Gemma 4 E4B | Alternative to evaluate | 128K |
| Granite 3.3 8B | Alternative for tool calling | 128K |
| Llama 3.2 3B | Smaller alternative, lower reasoning capability | 128K |

These are discussion-era candidates, not an independently reverified market ranking. Recheck current model releases, official context limits and compatible GGUF builds before installation.

## Proposed test configurations
| Model weights | KV cache | Context target |
|---|---|---|
| Qwen3.5-9B Q4_K_M | Q8_0 | 64K |
| Qwen3.5-9B Q4_K_M | Q4_0 | 128K |
| Qwen3.5-4B Q6_K | Q8_0 | 128K |
| Qwen3.5-4B Q6_K | Q4_0 | 256K |

Enable Flash Attention where supported. Start with 9B at 64K and progressively increase context. A 9B Q4_K_M model was estimated at roughly 5.3 GiB for weights and an illustrative 128K FP16 KV cache at 4 GiB before cache quantization; these estimates are not measurements and actual memory use depends on model architecture, llama.cpp build, buffers, GPU allocations and offloading. No full-GPU fit or lossless quantization is guaranteed. CPU/RAM offloading may be necessary and may reduce speed. Prefer a reliable 9B at 64K–128K over a weaker model at 256K if the trade-off is significant.

## Proposed delegation policy
- Use local inference by default; start with explicit user-directed delegation before introducing autonomous routing.
- Delegate difficult software engineering tasks to Codex CLI; use online reasoning models for tasks that exceed local capability.
- Require approval for online invocation unless a task class is pre-authorized. Do not send secrets or sensitive project data without authorization.
- Pass a scoped task, project working directory and relevant instructions to each specialist. Respect AGENTS.md, sandbox restrictions, and approval boundaries.
- Verify delegated changes and test results before claiming completion. Avoid concurrent edits to the same project files.

## Next steps / open questions
1. Verify installed Hermes and llama.cpp versions, supported delegation mechanisms, CLI authentication and model/tool-call compatibility.
2. Check free VRAM and available system RAM; benchmark the 9B and 4B candidates at realistic context lengths (64K, 128K, optionally 256K).
3. Measure prompt ingestion speed, generation speed, peak VRAM/RAM, long-context retrieval accuracy, structured tool-call reliability and delegation success. Compare Q8 and Q4 cache quality.
4. Configure controlled Codex delegation and shared Markdown project memory, then test representative workflows end-to-end.
5. Select final defaults based on measured reliability, not advertised context length alone. Verify any Hermes minimum-context requirements against the installed release.

## Reference links discussed
- https://hermes-agent.nousresearch.com/docs/user-guide/configuration
- https://hermes-agent.nousresearch.com/marketplace/advanced-delegation
- https://learn.chatgpt.com/docs/non-interactive-mode
- https://huggingface.co/Qwen/Qwen3.5-9B
- https://huggingface.co/unsloth/Qwen3.5-9B-GGUF
- https://unsloth.ai/docs/models/qwen3.5

References and technical claims are recorded from the conversation; compatibility and availability should be checked before implementation. This document is a planning summary, not a tested installation guide.
