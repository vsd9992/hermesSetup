# Phase 6 local implementation closeout

Phase 6 is complete for the Windows local rollout. Phase 7 covers validation and optimization. The manager and all six specialist profiles use the same local `local-ai` model. Hosted providers and their authorization, quota, and recovery workflows are deferred until cloud model configuration is requested.

## Installed workflow

| Area | Implemented behavior |
| --- | --- |
| Local inference | Start or manage the headless llama.cpp server with `LocalAI.cmd`. Browser UI and OpenAI-compatible API stay on `127.0.0.1:18080`. The menu can verify a running server after the menu is reopened. |
| Project entry | Open a normal terminal in the project and run `hermes`. The shim detects the project, scaffolds or adopts its Markdown records, and supplies a selective status and checkpoint. Use `hermes -c` to continue the project's latest session. |
| Durable project state | Explicit checkpoints, dispatch and result markers, review decisions, and verified archive closure. Use `hermes handoff` to save owner-supplied progress and the next action before a fresh chat. |
| Roles and skills | Default manager plus architect, developer, reviewer, researcher, strategist, and writer. Each specialist has its role skill. The launcher checks startup workspaces for collisions with the four protected manager skills. |
| Local delegation | Owner-issued approval binds the task, workspace, role, assignment content, expiry, and attempt count. The opt-in `local-specialist` tool uses native profile routing for a text-only assignment and saves a receipt and a result for review. The owner can also dispatch directly from PowerShell. |
| Context and compaction | The server offers 131,072 or 262,144 tokens. Hermes follows the active server window. The 64K review point guides workflow. Automatic compaction is disabled. Manual compaction requires a local conversation snapshot. Project Markdown remains the durable task record. |

Install the [Hermes home templates](templates/hermes-home) alongside the [repository launchers](README.md#start-hermes-in-a-project). The repository includes deployable code and templates. Private project files, approvals, results, transcripts, and model binaries stay local.

## Verification

- The local server reported healthy and advertised a 131,072-token context. Both selectable sizes had previously passed a short chat with full CUDA layer and KV offload.
- All seven installed profiles point at the loopback model, with no fallback providers or fixed context override.
- Startup accepted the existing test project and rejected protected names declared as either a folder name or a YAML alias. The checks exercised the shim, handoff, and explicit workspace selection.
- A normal Windows Hermes session previously dispatched the reviewer successfully. The closeout rerun exercised the same native adapter directly because this execution environment could not start the normal Windows gateway. The adapter routed to the reviewer, saved the receipt and original result, rejected a replay, and returned a synthetic acceptance token. The verified result was linked to a checkpoint and the test task was archived.
- Manual compaction previously retained 48 messages before reducing the live conversation to 12. The failure test blocked compaction when its checkpoint could not be written.

## Phase 7

- Measure formatted context usage, throughput, and recovery accuracy at representative working lengths up to the configured window. Compare the 2B and 4B models and validate full-window retrieval at 128K and 256K.
- Exercise competing local clients, interrupted sessions, missing artifacts, host restart, and concurrent project updates on representative work.
- Evaluate role routing and evidence quality on real project types. Keep hosted-provider and quota tests conditional on enabling hosted profiles.
