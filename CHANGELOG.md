# Changelog

## Unreleased

- CLAUDE.md: drop references to `just test` and `docs/DECISIONS.md`, which this repo does
  not have.

## v0.2.0

Breaking: the reference app gains a seventh operation, so servers built for v0.1 fail
`02-discovery` and `02-mcp` until they add it.

- Reference app: `invoice.totals` (`read`, `job: true`) sums a customer's invoices as a
  job. New `tests/02-jobs.hurl` covers spec 2.1: 202 `job_started`, polling the job
  document until `succeeded`, its `response`, the replay with the same key, the event
  stream of an ended job, plan mode answering at once, and input errors answered
  synchronously. Discovery and MCP tests now expect 7 operations.
- Spec 2.1: a domain error may come back at once or as a `failed` job's `response`; a
  retry after `cancelled` starts a new job; `progress` is optional; no HTTP cancel in
  this version.
- Spec 3.1 (new): the `cost` envelope member and 429 `budget_exceeded`. `units` is 0 for
  replays and refusals, and `remaining` appears only under a budget; who a caller is and
  how budgets renew are up to the server.
- Spec 5: committing a plan with `external` effects makes the outside calls, so its
  `data` may differ from the plan's where it depends on their responses.
- Traces: `decision.outcome` gains `job_started`; a job's run has its own trace.

## v0.1.0

- Initial draft of the v0.1 contract, schemas and conformance tests.
- Format Hurl tests with `hurlfmt` so `just check` passes (M0).
- CI: install Hurl 8.1.0 from its `.deb` on Ubuntu 24.04; `gacts/install-hurl@v1` fails on the
  8.x layout and the bare tarball lacks `libxml2.so.2`.
- Add `trace`, `job` and `approval` schemas and reference them from the spec (M1).
  Traces gain `id` and `mode`; `reads` and `decision` now have a fixed shape.
- Move the plan effect shape to `envelope.schema.json#/$defs/effect` for reuse.
- Add `examples/` with valid and invalid documents per schema, checked by `just check`.
- Complete the conformance suite for spec sections 2 to 9 (M2): new `03-envelope`,
  `07-token-budget` and `09-traces`; `08` now covers untrusted text only. Adds
  `plan_stale`, every reference-app domain error and more `invalid_input` paths.
- Spec: replays get their own trace (outcome `replayed`); `invalid_input` points at a
  missing required field; framework error `type` is `urn:agent-contract:{code}`; rows the
  suite cannot cover are marked.
- Tests use `contains` instead of `includes`, which mis-handles one-item matches and is
  deprecated in Hurl 8.
- Add spec section 2.3 (MCP) and `tests/02-mcp.hurl` (M3): `tools/list` returns one tool
  per operation whose `description` and `inputSchema` equal the descriptor's. Pins
  protocol version `2025-11-25`, JSON (not SSE) replies to single requests, a required
  `Mcp-Session-Id`, and tool names with `.` replaced by `_`.
- Spec 2.1: how a call starts a job. Ops declared `job: true` (descriptor `"job": true`)
  answer 202 `job_started` with a `job` URL (new envelope member); retries with the same
  Idempotency-Key return the same job, then its response. Not covered by the suite.
