# Spec section 2: discovery endpoints
# Not covered here: /mcp (02-mcp.hurl), /_agent/jobs (02-jobs.hurl), /_agent/approvals (02-approvals.hurl),
# /_agent/trace (09-traces.hurl).

GET {{base}}/openapi.json
HTTP 200
[Asserts]
jsonpath "$.openapi" startsWith "3.1"
jsonpath "$.paths['/op/customer.create'].post" exists
jsonpath "$.paths['/op/customer.search'].post" exists
jsonpath "$.paths['/op/invoice.create'].post" exists
jsonpath "$.paths['/op/invoice.get'].post" exists
jsonpath "$.paths['/op/invoice.list'].post" exists
jsonpath "$.paths['/op/invoice.issue'].post" exists
jsonpath "$.paths['/op/invoice.totals'].post" exists
jsonpath "$.paths['/op/invoice.delete'].post" exists
jsonpath "$.paths['/op/invoice.export'].post" exists
jsonpath "$.paths['/op/invoice.send'].post" exists

GET {{base}}/llms.txt
HTTP 200
[Asserts]
body contains "customer.create"
body contains "customer.search"
body contains "invoice.create"
body contains "invoice.get"
body contains "invoice.list"
body contains "invoice.issue"
body contains "invoice.totals"
body contains "invoice.delete"
body contains "invoice.export"
body contains "invoice.send"
body contains "/_agent/ops/invoice.create"

# One skill per operation
GET {{base}}/.well-known/agent-card.json
HTTP 200
[Asserts]
jsonpath "$.skills" count == 10

# One descriptor per operation
GET {{base}}/_agent/ops
HTTP 200
[Asserts]
jsonpath "$" count == 10
jsonpath "$[*].name" contains "customer.create"
jsonpath "$[*].name" contains "customer.search"
jsonpath "$[*].name" contains "invoice.create"
jsonpath "$[*].name" contains "invoice.get"
jsonpath "$[*].name" contains "invoice.list"
jsonpath "$[*].name" contains "invoice.issue"
jsonpath "$[*].name" contains "invoice.totals"
jsonpath "$[*].name" contains "invoice.delete"
jsonpath "$[*].name" contains "invoice.export"
jsonpath "$[*].name" contains "invoice.send"

GET {{base}}/_agent/ops/invoice.create
HTTP 200
[Asserts]
jsonpath "$.name" == "invoice.create"
jsonpath "$.doc" isString
jsonpath "$.effects" contains "write"
jsonpath "$.idempotency" == "key_required"
jsonpath "$.errors[*].code" contains "customer_not_found"
jsonpath "$.errors[*].code" contains "currency_mismatch"
jsonpath "$.errors[?(@.code == 'customer_not_found')].next[*].op" contains "customer.search"
jsonpath "$.input_schema.additionalProperties" == false
jsonpath "$.output_schema" exists

# Read-only operations need no idempotency key
GET {{base}}/_agent/ops/customer.search
HTTP 200
[Asserts]
jsonpath "$.effects" contains "read"
jsonpath "$.effects" not contains "write"
jsonpath "$.idempotency" == "none"

GET {{base}}/_agent/ops/invoice.issue
HTTP 200
[Asserts]
jsonpath "$.effects" contains "write"
jsonpath "$.effects" contains "irreversible"
jsonpath "$.idempotency" == "key_required"
jsonpath "$.errors[*].code" contains "invoice_not_found"
jsonpath "$.errors[*].code" contains "already_issued"
