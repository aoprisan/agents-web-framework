# Changelog

## Unreleased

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
