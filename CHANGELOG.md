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
