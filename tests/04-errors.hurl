# Spec sections 3 and 4: envelope and actionable errors

# Unknown operation
POST {{base}}/op/invoice.creat
{}
HTTP 404
[Asserts]
jsonpath "$.ok" == false
jsonpath "$.error.code" == "unknown_op"
jsonpath "$.error.next[*].op" includes "invoice.create"

# Unknown input field is rejected with a JSON Pointer
POST {{base}}/op/invoice.create
Idempotency-Key: err-unknown-{{run_id}}
{"customer_id": "cus_x", "lines": [{"description": "a", "amount_cents": 1}], "colour": "red"}
HTTP 400
[Asserts]
jsonpath "$.error.code" == "invalid_input"
jsonpath "$.error.path" == "/colour"
jsonpath "$.error.retryable" == false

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
