# Engineering workflow

1. ChatGPT defines product requirements, constraints and intended player outcomes.
2. Claude independently investigates architectural concerns using the assigned scope.
3. Claude returns evidence-based findings and recommendations with uncertainty labeled.
4. Codex converts approved recommendations into bounded implementation phases.
5. Codex implements and tests each approved phase, preserving unrelated working-tree changes.
6. Claude reviews the relevant Git diff and regression evidence. Review staged and unstaged changes separately when needed.
7. Codex addresses approved review findings and updates shared documentation incrementally.

## Finding format

Use one entry per finding.

- **Finding ID** — Stable ID such as A1-001.
- **Severity** — Critical, high, medium or low, with rationale.
- **Confidence** — High, medium or low. State what remains unverified.
- **Source evidence** — File, symbol, line range, execution path and reproduction or test result.
- **Affected systems** — State owners and integration seams.
- **Player-facing consequences** — Observable behavior or a clearly labeled potential effect.
- **Recommended remediation** — Smallest change that addresses the evidence.
- **Implementation acceptance criteria** — Observable conditions for completion.
- **Required regression tests** — Specific fixtures, routes, save versions or replay checks.

Record the commit, working-tree status and commands used. Distinguish observed failures from static concerns. Do not change files during a read-only review. Preserve unrelated changes and avoid modifying save schemas or game rules without an approved implementation scope.

## Paste-ready onboarding prompt

> Read CLAUDE.md, Documentation/CURRENT_STATE.md and Documentation/Architecture.md. Perform A1 from Documentation/CLAUDE_AUDIT_PLAN.md as a read-only independent review. Follow targeted source paths, verify findings against current code and relevant diffs, and use the finding format in Documentation/ENGINEERING_WORKFLOW.md. Preserve save compatibility, deterministic simulation and product decisions. Report evidence gaps and do not modify files.
