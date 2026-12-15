# Spec section 6: idempotency

POST {{base}}/op/customer.create
Idempotency-Key: idem-cust-{{run_id}}
{"name": "Idem SRL", "currency": "RON"}
HTTP 200
[Captures]
first_id: jsonpath "$.data.customer_id"
first_trace: jsonpath "$.trace"

# Same key, same body: stored response replayed under a new trace id, nothing created twice
POST {{base}}/op/customer.create
Idempotency-Key: idem-cust-{{run_id}}
{"name": "Idem SRL", "currency": "RON"}
HTTP 200
[Asserts]
header "Idempotent-Replayed" == "true"
jsonpath "$.data.customer_id" == "{{first_id}}"
jsonpath "$.trace" startsWith "tr_"
jsonpath "$.trace" != "{{first_trace}}"

# Same key, different body: rejected
POST {{base}}/op/customer.create
Idempotency-Key: idem-cust-{{run_id}}
{"name": "Other SRL", "currency": "RON"}
HTTP 422
[Asserts]
jsonpath "$.ok" == false
jsonpath "$.error.code" == "idempotency_key_reused"
jsonpath "$.error.type" == "urn:agent-contract:idempotency_key_reused"

# The first response is still the stored one
POST {{base}}/op/customer.create
Idempotency-Key: idem-cust-{{run_id}}
{"name": "Idem SRL", "currency": "RON"}
HTTP 200
[Asserts]
header "Idempotent-Replayed" == "true"
jsonpath "$.data.customer_id" == "{{first_id}}"

# A fresh key is a fresh call
POST {{base}}/op/customer.create
Idempotency-Key: idem-cust-2-{{run_id}}
{"name": "Idem SRL", "currency": "RON"}
HTTP 200
[Asserts]
header "Idempotent-Replayed" not exists
jsonpath "$.data.customer_id" != "{{first_id}}"
