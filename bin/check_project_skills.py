"""Check project skill names using the installed Hermes scanner and parser."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "hermes-agent"))

import hermes_bootstrap  # Configure the managed Hermes runtime.
from agent.skill_utils import (
    PROJECT_SKILLS_SUBDIRS,
    find_project_root,
    iter_skill_index_files,
    parse_frontmatter,
)


PROTECTED_SKILLS = {
    "project-memory",
    "task-management",
    "context-management",
    "delegation-and-recovery",
}


def main(workspace: Path) -> int:
    # Check both the selected workspace and the Git root Hermes discovers.
    for root in dict.fromkeys((workspace, find_project_root(workspace))):
        if root is None:
            continue
        for subdir in PROJECT_SKILLS_SUBDIRS:
            for file in iter_skill_index_files(root / subdir, "SKILL.md"):
                frontmatter, _ = parse_frontmatter(file.read_text(encoding="utf-8-sig"))
                name = str(frontmatter.get("name") or file.parent.name)
                if {name.casefold(), file.parent.name.casefold()} & PROTECTED_SKILLS:
                    print(
                        f"Project skill '{file}' collides with a protected Hermes "
                        "manager skill. Rename the project skill before opening a session."
                    )
                    return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(Path(sys.argv[1]).resolve()))
