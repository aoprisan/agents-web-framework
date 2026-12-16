# Spec section 3.1: cost, with invoice.export (cost 10) under the reference app's budget
# of 30 units per caller per hour. Needs a fresh server: this file is the only one that
# spends from the budget, and it spends all of it.

GET {{base}}/_agent/ops/invoice.export
HTTP 200
[Asserts]
jsonpath "$.cost" == 10

POST {{base}}/op/customer.create
Idempotency-Key: cost-cust-{{run_id}}
{"name": "Cost SRL {{run_id}}", "currency": "EUR"}
HTTP 200
[Captures]
customer_id: jsonpath "$.data.customer_id"

POST {{base}}/op/invoice.create
Idempotency-Key: cost-inv-{{run_id}}
{"customer_id": "{{customer_id}}", "lines": [{"description": "Audit", "amount_cents": 9900}]}
HTTP 200
[Captures]
invoice_id: jsonpath "$.data.invoice_id"

# An operation without a cost has no cost member
POST {{base}}/op/invoice.get
{"invoice_id": "{{invoice_id}}"}
HTTP 200
[Asserts]
jsonpath "$.cost" not exists

POST {{base}}/op/invoice.export
{"invoice_id": "{{invoice_id}}"}
HTTP 200
[Asserts]
jsonpath "$.ok" == true
jsonpath "$.data.invoice_id" == "{{invoice_id}}"
jsonpath "$.data.csv.untrusted" startsWith "description,amount_cents"
jsonpath "$.data.csv.untrusted" contains "Audit,9900"
jsonpath "$.cost.units" == 10
jsonpath "$.cost.remaining" == 20

POST {{base}}/op/invoice.export
{"invoice_id": "{{invoice_id}}"}
HTTP 200
[Asserts]
jsonpath "$.cost.units" == 10
jsonpath "$.cost.remaining" == 10

POST {{base}}/op/invoice.export
{"invoice_id": "{{invoice_id}}"}
HTTP 200
[Asserts]
jsonpath "$.cost.units" == 10
jsonpath "$.cost.remaining" == 0

# The budget is spent
POST {{base}}/op/invoice.export
{"invoice_id": "{{invoice_id}}"}
HTTP 429
[Asserts]
jsonpath "$.ok" == false
jsonpath "$.error.code" == "budget_exceeded"
jsonpath "$.error.type" == "urn:agent-contract:budget_exceeded"
jsonpath "$.error.retryable" == true
jsonpath "$.error.retry_after" > 0
jsonpath "$.data" not exists
jsonpath "$.cost.units" == 0
jsonpath "$.cost.remaining" == 0

# Operations without a cost still answer
POST {{base}}/op/invoice.get
{"invoice_id": "{{invoice_id}}"}
HTTP 200
