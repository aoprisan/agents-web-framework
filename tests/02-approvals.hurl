# Spec section 2.2: approvals, with invoice.delete (write + irreversible), which the
# reference app never approves on its own. Only the pending state is testable here.

GET {{base}}/_agent/ops/invoice.delete
HTTP 200
[Asserts]
jsonpath "$.effects" contains "irreversible"
jsonpath "$.idempotency" == "key_required"

POST {{base}}/op/customer.create
Idempotency-Key: ap-cust-{{run_id}}
{"name": "Approvals SRL {{run_id}}", "currency": "EUR"}
HTTP 200
[Captures]
customer_id: jsonpath "$.data.customer_id"

POST {{base}}/op/invoice.create
Idempotency-Key: ap-inv-{{run_id}}
{"customer_id": "{{customer_id}}", "lines": [{"description": "Draft", "amount_cents": 4200}]}
HTTP 200
[Captures]
invoice_id: jsonpath "$.data.invoice_id"

# A domain error is answered at once, without an approval
POST {{base}}/op/invoice.delete
Idempotency-Key: ap-missing-{{run_id}}
{"invoice_id": "inv_missing_{{run_id}}"}
HTTP 422
[Asserts]
jsonpath "$.error.code" == "invoice_not_found"
jsonpath "$.approval" not exists

# Plan mode needs no approval
POST {{base}}/op/invoice.delete?mode=plan
Idempotency-Key: ap-plan-{{run_id}}
{"invoice_id": "{{invoice_id}}"}
HTTP 200
[Asserts]
jsonpath "$.ok" == true
jsonpath "$.data.invoice_id" == "{{invoice_id}}"
jsonpath "$.data.deleted" == true
jsonpath "$.plan.commit_token" isString
jsonpath "$.approval" not exists

# A live call waits for a human
POST {{base}}/op/invoice.delete
Idempotency-Key: ap-delete-{{run_id}}
{"invoice_id": "{{invoice_id}}"}
HTTP 202
[Captures]
approval_url: jsonpath "$.approval"
trace_id: jsonpath "$.trace"
[Asserts]
jsonpath "$.ok" == false
jsonpath "$.error.code" == "approval_required"
jsonpath "$.error.type" == "urn:agent-contract:approval_required"
jsonpath "$.approval" startsWith "/_agent/approvals/ap_"
jsonpath "$.data" not exists

# The approval document is pending: no decision, no response
GET {{base}}{{approval_url}}
HTTP 200
[Asserts]
jsonpath "$.id" startsWith "ap_"
jsonpath "$.op" == "invoice.delete"
jsonpath "$.status" == "pending"
jsonpath "$.input.invoice_id" == "{{invoice_id}}"
jsonpath "$.effects[*].kind" contains "irreversible"
jsonpath "$.requested_at" isString
jsonpath "$.expires_at" isString
jsonpath "$.trace" == "{{trace_id}}"
jsonpath "$.decided_at" not exists
jsonpath "$.response" not exists

# A retry with the same key and input gets the same approval
POST {{base}}/op/invoice.delete
Idempotency-Key: ap-delete-{{run_id}}
{"invoice_id": "{{invoice_id}}"}
HTTP 202
[Asserts]
jsonpath "$.error.code" == "approval_required"
jsonpath "$.approval" == "{{approval_url}}"

# The same key with another input is refused
POST {{base}}/op/invoice.delete
Idempotency-Key: ap-delete-{{run_id}}
{"invoice_id": "inv_other_{{run_id}}"}
HTTP 422
[Asserts]
jsonpath "$.error.code" == "idempotency_key_reused"

# The request that asked for approval is traced as such
GET {{base}}/_agent/trace/{{trace_id}}
HTTP 200
[Asserts]
jsonpath "$.op" == "invoice.delete"
jsonpath "$.mode" == "call"
jsonpath "$.decision.outcome" == "approval_required"
jsonpath "$.decision.status" == 202
jsonpath "$.effects" count == 0

# Nothing was applied: the invoice still exists
POST {{base}}/op/invoice.get
{"invoice_id": "{{invoice_id}}"}
HTTP 200
[Asserts]
jsonpath "$.data.status" == "draft"
