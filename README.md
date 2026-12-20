# Hermes local inference setup

This setup runs Qwen3.5-2B Q8_0 in a headless Windows llama.cpp CUDA server. 

## Architecture and planning

- [ARCHITECTURE.md](ARCHITECTURE.md) is the canonical accepted starting concept for the Hermes hybrid AI system: profiles, skills, automated global/project memory, delegation, interruption recovery, context control and next planning stages.
- [MEMORY-SPECIFICATION.md](MEMORY-SPECIFICATION.md) records the approved Phase 1 memory design (Option B: adaptive scaffold and modular expansion). 
- [PROFILE-SPECIFICATION.md](PROFILE-SPECIFICATION.md) records the approved Phase 2 agent profile design (Option B: global profiles with justified project-specific specialization). 
- [SKILL-SPECIFICATION.md](SKILL-SPECIFICATION.md) records the approved Phase 3 skills design (Option B: selective native skills, custom core skills and adaptive project skills). 
- [DELEGATION-SPECIFICATION.md](DELEGATION-SPECIFICATION.md) records the approved Phase 4 delegation/recovery design (Option B: native delegation, deterministic checkpoints and persistent recovery). 
- [CONTEXT-SPECIFICATION.md](CONTEXT-SPECIFICATION.md) records the approved Phase 5 context design (Option B: native management, deterministic budget enforcement and memory-based transitions). 
- [PHASE-6.md](PHASE-6.md) records the local implementation closeout, test evidence, and Phase 7 scope.
- [CHAT-SUMMARY.md](CHAT-SUMMARY.md) preserves the original inference/model-selection discussion.

The Windows rollout uses the local model for the manager and all six specialist profiles. Hermes follows the llama.cpp context window, with 64K as workflow guidance. Cloud profiles are deferred.

## System reference

| Component | Tested setup |
| --- | --- |
| OS | Windows x64 |
| CPU | AMD Ryzen 7 7840HS, 16 logical processors |
| RAM | About 15 GiB visible to Windows |
| GPU | NVIDIA GeForce RTX 4060 Laptop GPU, 8 GiB VRAM |
| NVIDIA driver | 621.47 |
| Runtime | llama.cpp b12977, Windows x64 CUDA 13.5 build |
| Model | Qwen3.5-2B Q8_0 GGUF |
| KV cache | Q8_0 keys and values on CUDA with Flash Attention |
| Context | 131,072 tokens by default, selectable 262,144 tokens, one slot |

Both context sizes loaded with 25 of 25 layers and the KV cache on CUDA and passed a short chat request. During the check, total GPU use reported by NVIDIA was 3,149 MiB at 128K and 4,253 MiB at 256K. Full-window prompt throughput and retrieval accuracy are unmeasured.

The single inference slot (`--parallel 1`) limits simultaneous local generation, not client interfaces or conversations. Online specialist calls are separate from local inference. Keep the current slot configuration initially.

## Run locally

1. Download the Windows x64 CUDA 13.5 server and matching CUDA runtime archives from [llama.cpp b12977](https://github.com/ggml-org/llama.cpp/releases/tag/b12977). Extract both into the `llama` directory alongside the launcher so `llama/llama-server.exe` and its DLLs share a directory.
2. Put [Qwen3.5-2B-Q8_0.gguf](https://huggingface.co/unsloth/Qwen3.5-2B-GGUF/blob/main/Qwen3.5-2B-Q8_0.gguf) in `models/`.
3. Open PowerShell in the repo and run:

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\LocalAI.ps1
   ```

The menu starts, stops, and restarts the server, selects and remembers a context size, checks API health, follows the log, and opens Llama Chat. Server logs are in `logs/server.log`. For scripting, use `-Action Start`, `Stop`, `Restart`, or `Status`. Pass `-Context 128` or `-Context 256` to select a context explicitly.

| Interface | Address |
| --- | --- |
| Llama Chat | `http://127.0.0.1:18080/` |
| OpenAI-compatible API | `http://127.0.0.1:18080/v1` |
| Health | `http://127.0.0.1:18080/health` |
| API model alias | `local-ai` |

The server binds to IPv4 loopback and is accessible from this PC.

## Start Hermes in a project

Install the native Windows build of Hermes Agent with its home set to `hermes-home` under this checkout and its source in `hermes-agent`. The launchers expect `hermes-home/bin/hermes.exe`. The stock installer has `-HermesHome` and `-InstallDir` parameters. Use the [Hermes Windows guide](https://hermesagent.com/docs/user-guide/windows-native) for installation.

On a new installation, merge the files in [templates/hermes-home](templates/hermes-home) into the Hermes home. Keep any existing credentials or runtime state in your local installation. Put the checkout's `bin` directory first on your Windows user PATH and set your user `HERMES_HOME` to the absolute Hermes home path. Reopen Windows Terminal after updating the environment.

1. Open `LocalAI.cmd` and choose Start. The menu can rediscover a server it can verify on port 18080 when reopened.
2. Open a normal terminal in your project directory and type `hermes`. The launcher initializes or loads project memory and connects to the running server.
3. Use `hermes -c` to resume that project's latest session or `hermes -p reviewer` to open the local reviewer profile.

The project launcher supplies the latest checkpoint and next action. Run `hermes handoff` from the project to record progress and a next action for an active task, then open a fresh session. `Project-Memory.ps1` provides explicit checkpoint and archive commands. The manager skills are project-memory, task-management, context-management, and delegation-and-recovery. Startup rejects project skills that collide with those names.

## Local specialist workflow

1. Draft an assignment with `New-LocalSpecialistAssignment.ps1`. Review its scope and evidence, then issue an approval with `New-LocalSpecialistApproval.ps1`.
2. Run `Invoke-LocalSpecialist.ps1` with the approval ID and matching task, role, workspace, and assignment file. To dispatch from Hermes, open `hermes chat --toolsets local-specialist` and give it the approval ID and generated assignment filename.
3. Run `Get-LocalSpecialistAttempts.ps1 -Workspace <path>` to find attempts awaiting verification or reconciliation. Add `-TaskId <id>` to narrow the list.
4. Inspect an attempt with `Review-LocalSpecialistAttempt.ps1`. Record `-Decision Verified` or `NeedsWork` with `-Notes`.
5. Link a verified attempt by passing `-ReviewedApprovalId` and, when needed, `-ReviewedAttempt` to `Project-Memory.ps1 -Action Checkpoint`. Use `-Action Close` with the verified approval and closure notes to archive the task.

Approval and attempt evidence stays under the local Hermes home. The specialist command sends the approved text to the local model and supplies the selected role's instructions.

## MCP

In Llama Chat, use **Settings → MCP → Add New Server** for a URL-based server. The launcher passes `--ui-mcp-proxy` for public endpoints that need a CORS proxy. Confirm the setting with `GET /props`, which should report `cors_proxy_enabled: true`. A private HTTP endpoint can be accessed directly if it allows the UI origin through CORS. Proxying private HTTP endpoints requires `--ui-mcp-proxy-allow-private-urls`.

For a local stdio server, create a git-ignored `mcp.json` beside the launcher. Use a top-level `mcpServers` object, with an entry containing `command` and optional `args` for each server. Restart to load it. [llama.cpp MCP documentation](https://github.com/ggml-org/llama.cpp/blob/b12977/tools/server/README.md#mcp-servers)
