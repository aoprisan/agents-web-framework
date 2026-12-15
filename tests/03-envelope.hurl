# Spec section 3: envelope

POST {{base}}/op/customer.create
Idempotency-Key: env-cust-{{run_id}}
{"name": "Envelope SRL", "currency": "EUR"}
HTTP 200
[Captures]
customer_id: jsonpath "$.data.customer_id"
[Asserts]
jsonpath "$.ok" == true
jsonpath "$.trace" startsWith "tr_"
jsonpath "$.data.customer_id" startsWith "cus_"
jsonpath "$.error" not exists

# Plan mode adds `plan` to the success envelope
POST {{base}}/op/invoice.create?mode=plan
Idempotency-Key: env-plan-{{run_id}}
{"customer_id": "{{customer_id}}", "lines": [{"description": "Audit", "amount_cents": 5000}]}
HTTP 200
[Asserts]
jsonpath "$.ok" == true
jsonpath "$.trace" startsWith "tr_"
jsonpath "$.data.invoice_id" startsWith "inv_"
jsonpath "$.plan.effects[0].kind" == "insert"
jsonpath "$.plan.effects[0].target" isString
jsonpath "$.plan.effects[0].summary" isString
jsonpath "$.plan.commit_token" startsWith "ct_"
jsonpath "$.plan.expires_at" isIsoDate

# A plain call carries no plan
POST {{base}}/op/invoice.list
{"customer_id": "{{customer_id}}"}
HTTP 200
[Asserts]
jsonpath "$.ok" == true
jsonpath "$.data.items" isCollection
jsonpath "$.plan" not exists

# A failure carries `error` and no `data`
POST {{base}}/op/invoice.get
{"invoice_id": "inv_does_not_exist_{{run_id}}"}
HTTP 422
[Asserts]
jsonpath "$.ok" == false
jsonpath "$.trace" startsWith "tr_"
jsonpath "$.data" not exists
jsonpath "$.error.type" == "urn:op:invoice.get:invoice_not_found"
jsonpath "$.error.code" == "invoice_not_found"
jsonpath "$.error.title" isString
jsonpath "$.error.retryable" == false
jsonpath "$.error.next[*].op" contains "invoice.list"

# Framework errors use the urn:agent-contract namespace
POST {{base}}/op/customer.create
{"name": "No Key SRL", "currency": "EUR"}
HTTP 428
[Asserts]
jsonpath "$.ok" == false
jsonpath "$.data" not exists
jsonpath "$.error.type" == "urn:agent-contract:idempotency_key_required"
