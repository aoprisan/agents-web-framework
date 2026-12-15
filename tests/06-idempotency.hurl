# Spec section 6: idempotency

POST {{base}}/op/customer.create
Idempotency-Key: idem-cust-{{run_id}}
{"name": "Idem SRL", "currency": "RON"}
HTTP 200
[Captures]
first_id: jsonpath "$.data.customer_id"

# Same key, same body: stored response replayed
POST {{base}}/op/customer.create
Idempotency-Key: idem-cust-{{run_id}}
{"name": "Idem SRL", "currency": "RON"}
HTTP 200
[Asserts]
header "Idempotent-Replayed" == "true"
jsonpath "$.data.customer_id" == "{{first_id}}"

# Same key, different body: rejected
POST {{base}}/op/customer.create
Idempotency-Key: idem-cust-{{run_id}}
{"name": "Other SRL", "currency": "RON"}
HTTP 422
[Asserts]
jsonpath "$.error.code" == "idempotency_key_reused"
