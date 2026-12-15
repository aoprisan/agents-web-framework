# Spec section 4: status codes and error codes
# Not covered: 202 approval_required (the suite runs with AGENT_CONTRACT_AUTO_APPROVE=1),
# 429 budget_exceeded (no way to exhaust a budget from outside), 500 internal.
# 409 and 410 are in 05-plan-commit.hurl.

# Unknown operation
POST {{base}}/op/invoice.creat
{}
HTTP 404
[Asserts]
jsonpath "$.ok" == false
jsonpath "$.trace" startsWith "tr_"
jsonpath "$.error.code" == "unknown_op"
jsonpath "$.error.type" == "urn:agent-contract:unknown_op"
jsonpath "$.error.next[*].op" contains "invoice.create"

# Unknown input field is rejected with a JSON Pointer
POST {{base}}/op/invoice.create
Idempotency-Key: err-unknown-{{run_id}}
{"customer_id": "cus_x", "lines": [{"description": "a", "amount_cents": 1}], "colour": "red"}
HTTP 400
[Asserts]
jsonpath "$.error.code" == "invalid_input"
jsonpath "$.error.type" == "urn:agent-contract:invalid_input"
jsonpath "$.error.path" == "/colour"
jsonpath "$.error.retryable" == false

# Missing required field
POST {{base}}/op/invoice.create
Idempotency-Key: err-missing-{{run_id}}
{"lines": [{"description": "a", "amount_cents": 1}]}
HTTP 400
[Asserts]
jsonpath "$.error.code" == "invalid_input"
jsonpath "$.error.path" == "/customer_id"

# Nested violation: path points into the array
POST {{base}}/op/invoice.create
Idempotency-Key: err-nested-{{run_id}}
{"customer_id": "cus_x", "lines": [{"description": "a", "amount_cents": 1}, {"description": "b", "amount_cents": 0}]}
HTTP 400
[Asserts]
jsonpath "$.error.code" == "invalid_input"
jsonpath "$.error.path" == "/lines/1/amount_cents"

# Wrong enum value
POST {{base}}/op/customer.create
Idempotency-Key: err-enum-{{run_id}}
{"name": "Enum SRL", "currency": "GBP"}
HTTP 400
[Asserts]
jsonpath "$.error.code" == "invalid_input"
jsonpath "$.error.path" == "/currency"

# Out-of-range integer on a read op
POST {{base}}/op/customer.search
{"query": "x", "limit": 51}
HTTP 400
[Asserts]
jsonpath "$.error.code" == "invalid_input"
jsonpath "$.error.path" == "/limit"

# Missing idempotency key on a write
POST {{base}}/op/invoice.create
{"customer_id": "cus_x", "lines": [{"description": "a", "amount_cents": 1}]}
HTTP 428
[Asserts]
jsonpath "$.error.code" == "idempotency_key_required"

# Domain error with a next hint
POST {{base}}/op/invoice.create
Idempotency-Key: err-domain-{{run_id}}
{"customer_id": "cus_does_not_exist", "lines": [{"description": "a", "amount_cents": 1}]}
HTTP 422
[Asserts]
jsonpath "$.ok" == false
jsonpath "$.trace" startsWith "tr_"
jsonpath "$.error.code" == "customer_not_found"
jsonpath "$.error.type" == "urn:op:invoice.create:customer_not_found"
jsonpath "$.error.next[0].op" == "customer.search"

# Every other declared domain error of the reference app
POST {{base}}/op/customer.create
Idempotency-Key: err-vat-1-{{run_id}}
{"name": "Vat One SRL", "currency": "RON", "vat_code": "RO{{run_id}}"}
HTTP 200
[Captures]
ron_customer: jsonpath "$.data.customer_id"

POST {{base}}/op/customer.create
Idempotency-Key: err-vat-2-{{run_id}}
{"name": "Vat Two SRL", "currency": "RON", "vat_code": "RO{{run_id}}"}
HTTP 422
[Asserts]
jsonpath "$.error.code" == "duplicate_vat_code"
jsonpath "$.error.next[*].op" contains "customer.search"

POST {{base}}/op/invoice.create
Idempotency-Key: err-currency-{{run_id}}
{"customer_id": "{{ron_customer}}", "currency": "EUR", "lines": [{"description": "a", "amount_cents": 1}]}
HTTP 422
[Asserts]
jsonpath "$.error.code" == "currency_mismatch"
jsonpath "$.error.next[*].op" contains "customer.search"

POST {{base}}/op/invoice.issue
Idempotency-Key: err-issue-missing-{{run_id}}
{"invoice_id": "inv_does_not_exist_{{run_id}}"}
HTTP 422
[Asserts]
jsonpath "$.error.code" == "invoice_not_found"

POST {{base}}/op/invoice.create
Idempotency-Key: err-issue-inv-{{run_id}}
{"customer_id": "{{ron_customer}}", "currency": "RON", "lines": [{"description": "a", "amount_cents": 1}]}
HTTP 200
[Captures]
invoice_id: jsonpath "$.data.invoice_id"

# Auto-approved in the suite, so this is 200 and not 202
POST {{base}}/op/invoice.issue
Idempotency-Key: err-issue-1-{{run_id}}
{"invoice_id": "{{invoice_id}}"}
HTTP 200
[Asserts]
jsonpath "$.data.invoice_id" == "{{invoice_id}}"
jsonpath "$.data.status" == "issued"
jsonpath "$.data.number" isString

POST {{base}}/op/invoice.issue
Idempotency-Key: err-issue-2-{{run_id}}
{"invoice_id": "{{invoice_id}}"}
HTTP 422
[Asserts]
jsonpath "$.error.code" == "already_issued"
