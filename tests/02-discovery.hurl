# Spec section 2: discovery endpoints

GET {{base}}/openapi.json
HTTP 200
[Asserts]
jsonpath "$.openapi" startsWith "3.1"

GET {{base}}/llms.txt
HTTP 200
[Asserts]
body contains "invoice.create"

GET {{base}}/.well-known/agent-card.json
HTTP 200
[Asserts]
jsonpath "$.skills" count >= 6

GET {{base}}/_agent/ops
HTTP 200
[Asserts]
jsonpath "$[*].name" includes "invoice.create"

GET {{base}}/_agent/ops/invoice.create
HTTP 200
[Asserts]
jsonpath "$.name" == "invoice.create"
jsonpath "$.effects" includes "write"
jsonpath "$.idempotency" == "key_required"
jsonpath "$.errors[*].code" includes "customer_not_found"
jsonpath "$.input_schema.additionalProperties" == false
