# Spec section 5: plan, then commit

POST {{base}}/op/customer.create
Idempotency-Key: plan-cust-{{run_id}}
{"name": "Acme SRL", "currency": "EUR"}
HTTP 200
[Captures]
customer_id: jsonpath "$.data.customer_id"

# A plan of a write op still needs an idempotency key
POST {{base}}/op/invoice.create?mode=plan
{"customer_id": "{{customer_id}}", "lines": [{"description": "Consulting", "amount_cents": 120000}]}
HTTP 428
[Asserts]
jsonpath "$.error.code" == "idempotency_key_required"

# Plan: full logic, no effect applied
POST {{base}}/op/invoice.create?mode=plan
Idempotency-Key: plan-inv-{{run_id}}
{"customer_id": "{{customer_id}}", "lines": [{"description": "Consulting", "amount_cents": 120000}, {"description": "Travel", "amount_cents": 3000}]}
HTTP 200
[Captures]
token: jsonpath "$.plan.commit_token"
planned_id: jsonpath "$.data.invoice_id"
[Asserts]
jsonpath "$.ok" == true
jsonpath "$.data.total_cents" == 123000
jsonpath "$.plan.effects" count >= 1
jsonpath "$.plan.commit_token" startsWith "ct_"

# Ids are derived from the idempotency key: planning again gives the same id
POST {{base}}/op/invoice.create?mode=plan
Idempotency-Key: plan-inv-{{run_id}}
{"customer_id": "{{customer_id}}", "lines": [{"description": "Consulting", "amount_cents": 120000}, {"description": "Travel", "amount_cents": 3000}]}
HTTP 200
[Asserts]
jsonpath "$.data.invoice_id" == "{{planned_id}}"

# Plan runs the full logic, so domain errors surface without a commit
POST {{base}}/op/invoice.create?mode=plan
Idempotency-Key: plan-inv-bad-{{run_id}}
{"customer_id": "cus_does_not_exist", "lines": [{"description": "a", "amount_cents": 1}]}
HTTP 422
[Asserts]
jsonpath "$.error.code" == "customer_not_found"
jsonpath "$.plan" not exists

# Nothing was written
POST {{base}}/op/invoice.get
{"invoice_id": "{{planned_id}}"}
HTTP 422
[Asserts]
jsonpath "$.error.code" == "invoice_not_found"

POST {{base}}/op/invoice.list
{"customer_id": "{{customer_id}}"}
HTTP 200
[Asserts]
jsonpath "$.data.items" count == 0

# Commit applies exactly the plan, with the same id
POST {{base}}/op/invoice.create/commit
Idempotency-Key: plan-inv-{{run_id}}
{"commit_token": "{{token}}"}
HTTP 200
[Asserts]
jsonpath "$.ok" == true
jsonpath "$.data.invoice_id" == "{{planned_id}}"
jsonpath "$.data.total_cents" == 123000

POST {{base}}/op/invoice.get
{"invoice_id": "{{planned_id}}"}
HTTP 200
[Asserts]
jsonpath "$.data.status" == "draft"
jsonpath "$.data.total_cents" == 123000
jsonpath "$.data.lines" count == 2

POST {{base}}/op/invoice.list
{"customer_id": "{{customer_id}}"}
HTTP 200
[Asserts]
jsonpath "$.data.items" count == 1

# A token cannot be used twice
POST {{base}}/op/invoice.create/commit
Idempotency-Key: plan-inv-reuse-{{run_id}}
{"commit_token": "{{token}}"}
HTTP 410
[Asserts]
jsonpath "$.ok" == false
jsonpath "$.error.code" == "plan_expired"

# plan_stale: two plans read the same draft invoice; the first commit issues it,
# so the second commit must fail and apply nothing.
POST {{base}}/op/invoice.issue?mode=plan
Idempotency-Key: stale-a-{{run_id}}
{"invoice_id": "{{planned_id}}"}
HTTP 200
[Captures]
token_a: jsonpath "$.plan.commit_token"
[Asserts]
jsonpath "$.data.status" == "issued"

POST {{base}}/op/invoice.issue?mode=plan
Idempotency-Key: stale-b-{{run_id}}
{"invoice_id": "{{planned_id}}"}
HTTP 200
[Captures]
token_b: jsonpath "$.plan.commit_token"

# Planning did not issue the invoice
POST {{base}}/op/invoice.get
{"invoice_id": "{{planned_id}}"}
HTTP 200
[Asserts]
jsonpath "$.data.status" == "draft"

POST {{base}}/op/invoice.issue/commit
Idempotency-Key: stale-a-{{run_id}}
{"commit_token": "{{token_a}}"}
HTTP 200
[Captures]
number_a: jsonpath "$.data.number"
[Asserts]
jsonpath "$.data.status" == "issued"

POST {{base}}/op/invoice.issue/commit
Idempotency-Key: stale-b-{{run_id}}
{"commit_token": "{{token_b}}"}
HTTP 409
[Asserts]
jsonpath "$.ok" == false
jsonpath "$.error.code" == "plan_stale"
jsonpath "$.error.type" == "urn:agent-contract:plan_stale"

# The stale commit applied nothing
POST {{base}}/op/invoice.get
{"invoice_id": "{{planned_id}}"}
HTTP 200
[Asserts]
jsonpath "$.data.status" == "issued"
