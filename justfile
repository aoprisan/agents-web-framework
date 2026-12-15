set shell := ["bash", "-euo", "pipefail", "-c"]

default: check

# Compile every JSON Schema (draft 2020-12)
schemas:
    for f in schemas/*.json; do \
      refs=""; [ "$f" = schemas/problem.schema.json ] || refs="-r schemas/problem.schema.json"; \
      npx --yes -p ajv-cli@5 -p ajv-formats@3 ajv compile --spec=draft2020 -c ajv-formats -s "$f" $refs; \
    done

# Check Hurl files are well-formed
lint:
    hurlfmt --check tests/*.hurl

check: schemas lint

# Run the conformance suite against a live server, e.g. `just conformance http://localhost:8080`
conformance base:
    hurl --test --variable base={{base}} --variable run_id=$(date +%s%N) tests/*.hurl
