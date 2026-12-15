# agent-contract

The shared wire contract and conformance suite for three agent-native web frameworks:

- [bifrost](https://github.com/aoprisan/bifrost) for Zig
- [galdr](https://github.com/aoprisan/galdr) for Roc
- [lawspeaker](https://github.com/aoprisan/lawspeaker) for Lean 4

The frameworks are built for agents on both sides: coding agents that write the
application, and LLM agents that call it.

## What is here

| Path | Contents |
| --- | --- |
| `docs/agent-contract.md` | The normative spec (v0.1). |
| `schemas/` | JSON Schemas (draft 2020-12) for the envelope, errors, op descriptors, traces, jobs and approvals. |
| `examples/` | Valid and invalid documents per schema, checked by `just examples`. |
| `reference-app/invoicing.md` | The small API every framework implements as its demo. |
| `tests/*.hurl` | Conformance tests, run against any server with [Hurl](https://hurl.dev). |

## Running the conformance suite

Needs [Hurl](https://hurl.dev) 8.1 or later (CI pins 8.1.0).

```sh
# start a framework's reference app on :8080, then
just conformance http://localhost:8080
```

Each framework pins this repo by tag in its CI and must pass every test in `tests/`.

## Status

v0.1, draft. Breaking changes are expected until v1.0.
