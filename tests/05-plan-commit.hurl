# Spec section 5: plan, then commit

POST {{base}}/op/customer.create
Idempotency-Key: plan-cust-{{run_id}}
{"name": "Acme SRL", "currency": "EUR"}
HTTP 200
[Captures]
customer_id: jsonpath "$.data.customer_id"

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

# Nothing was written
POST {{base}}/op/invoice.get
{"invoice_id": "{{planned_id}}"}
HTTP 422
[Asserts]
jsonpath "$.error.code" == "invoice_not_found"

# Commit applies exactly the plan, with the same id
POST {{base}}/op/invoice.create/commit
Idempotency-Key: plan-inv-{{run_id}}
{"commit_token": "{{token}}"}
HTTP 200
[Asserts]
jsonpath "$.data.invoice_id" == "{{planned_id}}"
jsonpath "$.data.total_cents" == 123000

POST {{base}}/op/invoice.get
{"invoice_id": "{{planned_id}}"}
HTTP 200
[Asserts]
jsonpath "$.data.status" == "draft"

# A token cannot be used twice
POST {{base}}/op/invoice.create/commit
Idempotency-Key: plan-inv-reuse-{{run_id}}
{"commit_token": "{{token}}"}
HTTP 410
[Asserts]
jsonpath "$.error.code" == "plan_expired"
