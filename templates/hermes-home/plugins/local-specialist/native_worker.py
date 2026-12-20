"""Run one approved assignment in an isolated Hermes child-agent process."""

import importlib.util
import hashlib
import json
import os
import re
import subprocess
import sys
from contextlib import redirect_stdout
from datetime import datetime, timezone
from pathlib import Path
from tempfile import NamedTemporaryFile


HOME = Path(__file__).resolve().parents[2]
ROOT = HOME.parent
LOCAL_URL = "http://127.0.0.1:18080/v1"


def run(request):
    os.environ["HERMES_HOME"] = str(HOME)
    os.environ["NO_PROXY"] = "127.0.0.1,localhost"
    sys.path.insert(0, str(ROOT / "hermes-agent"))
    if runtime_site := os.environ.get("LOCAL_SPECIALIST_RUNTIME_SITE"):
        sys.path.insert(1, runtime_site)
    from agent.delegation_registry import register_provider
    from agent.subagents.routes import resolve_task_routes
    from agent.subagents.spawn import delegate_task
    from hermes_cli.config import load_config
    from run_agent import AIAgent

    approval_id, task_id, attempt = (request[key] for key in ("approval_id", "task_id", "attempt"))
    role = request["role"]
    if (not re.fullmatch(r"AUTH-[A-Za-z0-9-]{1,64}", approval_id)
            or not re.fullmatch(r"T-[A-Za-z0-9]+", task_id) or type(attempt) is not int or attempt < 1
            or role not in {"architect", "developer", "reviewer", "researcher", "strategist", "writer"}):
        raise ValueError("Invalid native attempt identity.")
    delegation = HOME / "delegation"
    approval = json.loads((delegation / "approvals" / f"{approval_id}.json").read_text(encoding="utf-8-sig"))
    attempt_dir = delegation / "attempts" / approval_id
    receipt = json.loads((attempt_dir / f"{attempt}.started.json").read_text(encoding="utf-8-sig"))
    expires = datetime.fromisoformat(approval["expires_at"])
    if expires <= datetime.now(timezone.utc):
        raise ValueError("Approval expired before native dispatch.")
    workspace = Path(request["workspace"]).resolve(strict=True)
    assignment = Path(request["assignment_path"]).resolve(strict=True)
    with assignment.open("rb") as file:
        data = file.read(65537)
    digest = hashlib.sha256(data).hexdigest().upper()
    scope = {"task_id": task_id, "role": role, "workspace": str(workspace), "assignment_sha256": digest}
    if (not data or len(data) > 65536 or approval["id"] != approval_id or approval["state"] != "approved"
            or approval["provider"] != "local-llama" or approval["model"] != "local-ai"
            or type(approval["max_attempts"]) is not int or attempt > approval["max_attempts"]
            or any(approval.get(key) != value or receipt.get(key) != value for key, value in scope.items())):
        raise ValueError("Approval, assignment, or receipt changed before native dispatch.")
    task_path = workspace / ".ai" / "tasks" / "active" / f"{task_id}.md"
    if f"## Specialist attempt {approval_id}/{attempt}" not in task_path.read_text(encoding="utf-8-sig").splitlines():
        raise ValueError("The pre-dispatch checkpoint is missing.")
    provider_file = HOME / "plugins" / "advanced-delegation" / "profile_routes.py"
    spec = importlib.util.spec_from_file_location("approved_profile_routes", provider_file)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    register_provider(module.ProfilesDelegationProvider())

    os.chdir(request["workspace"])
    parent = AIAgent(provider="custom", base_url=LOCAL_URL, model="local-ai",
                     api_key="local", enabled_toolsets=[], max_iterations=2, quiet_mode=True)
    parent._delegation_backend = "profile_routes"
    task = {"profile": role, "goal": data.decode("utf-8-sig")}
    config = load_config()["delegation"]
    routes, error = resolve_task_routes([task], config, parent)
    if error or len(routes) != 1:
        raise RuntimeError("The approved specialist route is unavailable.")
    route = routes[0]
    if (route.error or route.profile_home != HOME / "profiles" / role
            or route.creds.get("base_url") != LOCAL_URL or route.creds.get("model") != "local-ai"
            or route.routing_cfg.get("fallback_providers")):
        raise RuntimeError("The specialist route must use the approved local model.")
    with (attempt_dir / f"{attempt}.native-launch").open("x", encoding="utf-8") as launch:
        launch.write(datetime.now(timezone.utc).isoformat())
        launch.flush()
        os.fsync(launch.fileno())
    reply = json.loads(delegate_task(tasks=[task], background=False, parent_agent=parent))
    rows = reply.get("results", [])
    if len(rows) != 1 or rows[0].get("status") != "completed" or rows[0].get("tool_trace"):
        raise RuntimeError("The native child did not return a complete text-only result.")
    row = rows[0]
    if (row.get("route", {}).get("label") != role or row.get("model") != "local-ai"
            or row.get("truncated") or not str(row.get("summary") or "").strip()):
        raise RuntimeError("The native child result did not match the approved route.")
    result = {
        "approval_id": request["approval_id"], "task_id": request["task_id"],
        "attempt": request["attempt"], "role": role, "model": "local-ai",
        "status": "awaiting_verification", "finished_at": datetime.now(timezone.utc).isoformat(),
        "reply": row["summary"], "backend": "profile_routes", "subagent_id": row.get("subagent_id"),
        "recorded_actions": ["Appended the specialist attempt reference to the task.", "Saved the text result for owner review."],
        "reporting_note": "Treat the reply as specialist-reported text. Use recorded_actions when stating what changed on disk.",
    }
    destination = attempt_dir / f"{attempt}.result.json"
    with NamedTemporaryFile(mode="w", encoding="utf-8", dir=destination.parent, delete=False) as file:
        temp = Path(file.name)
        json.dump(result, file, ensure_ascii=False)
        file.flush()
        os.fsync(file.fileno())
    try:
        # Windows rename refuses an existing destination.
        temp.rename(destination)
    finally:
        temp.unlink(missing_ok=True)
    powershell = Path(os.environ["SystemRoot"]) / "System32/WindowsPowerShell/v1.0/powershell.exe"
    try:
        checkpoint = subprocess.run(
            [str(powershell), "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass",
             "-File", str(ROOT / "Project-Memory.ps1"), "-Action", "RecordResult",
             "-ProjectPath", str(workspace), "-TaskId", task_id,
             "-DispatchApprovalId", approval_id, "-DispatchAttempt", str(attempt)],
            stdin=subprocess.DEVNULL, capture_output=True, timeout=15, check=False,
        )
        saved = checkpoint.returncode == 0
    except (OSError, subprocess.TimeoutExpired):
        saved = False
    result["project_result_checkpoint"] = "saved" if saved else "pending"
    if saved:
        result["recorded_actions"].append("Appended the result reference to the project task.")
    return result


if __name__ == "__main__":
    request = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    with redirect_stdout(sys.stderr):
        result = run(request)
    print(json.dumps(result, ensure_ascii=True))
