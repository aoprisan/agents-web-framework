# AGENTS.md: agent-contract

You are working on the language-neutral contract shared by bifrost (Zig), galdr (Roc) and
lawspeaker (Lean 4). This repo has no server code. Its job is to make the contract precise
enough that three independent implementations behave identically.

## Ground rules

1. `docs/agent-contract.md` is normative. Every change to it needs a matching change in
   `schemas/` or `tests/`, or a note in the PR explaining why neither is affected.
2. Schemas are JSON Schema draft 2020-12 and must compile (`just schemas`).
3. Tests are Hurl files. One file per contract section, numbered to match the spec
   (subsections may get their own file, e.g. `02-mcp.hurl` for 2.3).
   Each test must be runnable against a fresh server with only `base` and `run_id` set.
4. Tests only use the reference app's operations (`reference-app/invoicing.md`).
   Files run in parallel, so each one creates the data it needs.
   Use `contains`, not `includes`: a `[*]` path that matches one item yields a scalar.
5. Prefer precise, checkable statements over prose. If a rule cannot be tested, say so in
   the spec next to it.
6. Version with git tags `v0.x.y`. Bump minor for breaking changes, patch otherwise, and
   add a line to `CHANGELOG.md`.

## Commands

| Command | Does |
| --- | --- |
| `just schemas` | Compiles every schema with ajv (via npx). |
| `just examples` | Validates `examples/<schema>/valid` (must pass) and `invalid` (must fail). |
| `just lint` | Checks Hurl syntax with `hurlfmt --check`. |
| `just conformance <base>` | Runs the suite against a live server. |
| `just check` | `schemas` + `examples` + `lint`; must pass before every commit. |

## Milestones

- [x] **M0: green CI.** `just check` passes locally and in GitHub Actions.
- [x] **M1: complete schemas.** Add `trace.schema.json`, `job.schema.json`,
      `approval.schema.json`; reference them from the spec.
- [x] **M2: complete suite.** Cover every row of spec sections 2 to 9 with at least one
      test, including `plan_stale` (two plans, one commit, then the second commit).
- [x] **M3: MCP checks.** Add tests that `tools/list` on `/mcp` returns one tool per
      operation with the same input schema as the op descriptor.
- [x] **M4: v0.1.0 tag** once bifrost passes the suite.
- [x] **M5: v0.2.0 tag**: jobs in the reference app and suite (`02-jobs.hurl`), cost
      and external-call rules, `job_started` trace outcome, once bifrost passes.
- [ ] **M6: v0.3.0 tag**: approvals (`invoice.delete`), cost (`invoice.export`) and
      outside calls (`invoice.send`) in the reference app and suite, once bifrost passes.

## Definition of done

A change is done when `just check` passes, the spec, schemas and tests agree, and
CHANGELOG.md has a line for it.
