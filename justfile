set shell := ["bash", "-euo", "pipefail", "-c"]

default: check

ajv := "npx --yes -p ajv-cli@5 -p ajv-formats@3 ajv --spec=draft2020 -c ajv-formats"

# Compile every JSON Schema (draft 2020-12), with the others loaded for $ref
schemas:
    #!/usr/bin/env bash
    set -euo pipefail
    for f in schemas/*.schema.json; do
      refs=(); for r in schemas/*.schema.json; do [ "$r" = "$f" ] || refs+=(-r "$r"); done
      {{ajv}} compile -s "$f" "${refs[@]}"
    done

# Validate examples/<schema>/{valid,invalid}/*.json against schemas/<schema>.schema.json
examples:
    #!/usr/bin/env bash
    set -euo pipefail
    for d in examples/*/; do
      name=$(basename "$d"); f="schemas/$name.schema.json"
      refs=(); for r in schemas/*.schema.json; do [ "$r" = "$f" ] || refs+=(-r "$r"); done
      [ -d "$d/valid" ] && {{ajv}} test -s "$f" "${refs[@]}" -d "$d/valid/*.json" --valid
      [ -d "$d/invalid" ] && {{ajv}} test -s "$f" "${refs[@]}" -d "$d/invalid/*.json" --invalid
    done

# Check Hurl files are well-formed
lint:
    hurlfmt --check tests/*.hurl

check: schemas examples lint

# Run the conformance suite against a live server, e.g. `just conformance http://localhost:8080`
conformance base:
    hurl --test --variable base={{base}} --variable run_id=$(date +%s%N) tests/*.hurl
