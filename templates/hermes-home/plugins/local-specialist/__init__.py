import json
import os
import re
import subprocess
import sys
from pathlib import Path
from tempfile import NamedTemporaryFile


INSTALL_ROOT = Path(__file__).resolve().parents[3]
DELEGATION = INSTALL_ROOT / "hermes-home" / "delegation"
SCHEMA = {
    "name": "local_specialist_dispatch",
    "description": "Run one local specialist attempt using an approval ID and assignment filename supplied by the owner.",
    "parameters": {
        "type": "object",
        "properties": {
            "approval_id": {"type": "string"},
            "assignment_file": {"type": "string", "description": "Filename only, from the local assignment command."},
            "attempt": {"type": "integer", "minimum": 1},
        },
        "required": ["approval_id", "assignment_file"],
    },
}


def dispatch(args, **_kwargs):
    approval_id = args.get("approval_id")
    filename = args.get("assignment_file")
    attempt = args.get("attempt", 1)
    if not isinstance(approval_id, str) or not re.fullmatch(r"AUTH-[a-zA-Z0-9-]{1,64}", approval_id):
        return json.dumps({"error": "Supply an owner-issued approval ID."})
    if not isinstance(filename, str) or not re.fullmatch(
        r"T-[a-zA-Z0-9]+-(architect|developer|reviewer|researcher|strategist|writer)-[a-f0-9]{32}\.md", filename
    ):
        return json.dumps({"error": "Supply a generated assignment filename."})
    if type(attempt) is not int or not 1 <= attempt <= 2147483647:
        return json.dumps({"error": "Supply a valid attempt number."})

    try:
        powershell = Path(os.environ["SystemRoot"]) / "System32/WindowsPowerShell/v1.0/powershell.exe"
        approval_path = DELEGATION / "approvals" / f"{approval_id}.json"
        if approval_path.stat().st_size > 16384:
            raise ValueError("Approval record is too large.")
        approval = json.loads(approval_path.read_text(encoding="utf-8-sig"))
        task, role, workspace = (approval[field] for field in ("task_id", "role", "workspace"))
        if any(not isinstance(value, str) or not value for value in (task, role, workspace)):
            raise ValueError("Invalid approval scope.")
        completed = subprocess.run(
            [
                str(powershell), "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass",
                "-File", str(INSTALL_ROOT / "Invoke-LocalSpecialist.ps1"),
                "-ApprovalId", approval_id, "-TaskId", task, "-Role", role,
                "-Workspace", workspace, "-AssignmentPath", str(DELEGATION / "assignments" / filename),
                "-Attempt", str(attempt), "-PrepareNative",
            ],
            cwd=INSTALL_ROOT,
            stdin=subprocess.DEVNULL,
            capture_output=True,
            encoding="utf-8",
            errors="replace",
            timeout=150,
            check=False,
        )
        if completed.returncode:
            return json.dumps({"error": "Dispatch rejected or interrupted. Check the saved attempt status before retrying."})
        attempt_dir = DELEGATION / "attempts" / approval_id
        with NamedTemporaryFile(mode="w", encoding="utf-8", dir=attempt_dir, delete=False) as envelope:
            envelope_path = Path(envelope.name)
            envelope.write(completed.stdout)
        try:
            import ruamel.yaml

            worker_env = dict(os.environ)
            worker_env["LOCAL_SPECIALIST_RUNTIME_SITE"] = str(Path(ruamel.yaml.__file__).resolve().parents[2])
            worker = subprocess.run(
                [sys.executable, "-I", str(Path(__file__).with_name("native_worker.py")), str(envelope_path)],
                cwd=INSTALL_ROOT,
                env=worker_env,
                stdin=subprocess.DEVNULL,
                capture_output=True,
                encoding="utf-8",
                errors="replace",
                timeout=150,
                check=False,
            )
        finally:
            envelope_path.unlink(missing_ok=True)
        if worker.returncode:
            return json.dumps({"error": "The native child did not complete. Check the saved attempt before retrying."})
        return json.dumps(json.loads(worker.stdout), ensure_ascii=False)
    except FileNotFoundError:
        return json.dumps({"error": "The approval record or local dispatcher is missing."})
    except (OSError, ValueError, KeyError, TypeError, subprocess.TimeoutExpired):
        return json.dumps({"error": "Dispatch could not be confirmed. Check the saved attempt status before retrying."})


def register(ctx):
    ctx.register_tool(
        name="local_specialist_dispatch", toolset="local-specialist",
        schema=SCHEMA, handler=dispatch, default_platforms=("cli",),
    )
