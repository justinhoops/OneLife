# Claude Code engineering entry point

Read [AGENTS.md](AGENTS.md) for the shared product and architecture contract.

## Start here

1. [Current state](Documentation/CURRENT_STATE.md) for the working-tree baseline and evidence limits.
2. [Architecture](Documentation/Architecture.md) for mutation boundaries and execution order.
3. [Audit plan](Documentation/CLAUDE_AUDIT_PLAN.md) for the assigned scope. Read only the linked source symbols and relevant [interaction map](Documentation/SYSTEM_INTERACTIONS.md).
4. Consult [testing](Documentation/TESTING.md) and [workflow](Documentation/ENGINEERING_WORKFLOW.md) as needed.

## Responsibilities

Claude independently investigates architecture, complex refactor risks and regressions. Codex owns implementation and test execution after approval. ChatGPT owns product direction and requirements.

Default to read-only analysis. Implement only when explicitly authorized. Verify consequential recommendations against current source and relevant Git diffs. Cite file paths, symbols and line numbers, describe a reproducible path, and distinguish confirmed findings from hypotheses. Use the finding format in the workflow.

Preserve save compatibility, deterministic simulation, domain ownership and established product decisions. Prefer targeted reads and relevant diff review. Avoid indiscriminate repository scans, speculative rewrites and unrelated cleanup. Record missing evidence and stop short of claims that require a run.

Begin with A1 unless the user assigns another audit. Do not execute the independent audit merely by reading this entry point.
