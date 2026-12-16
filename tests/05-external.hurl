# Spec section 5 with `external` effects: invoice.send calls the outside service `mail.send`
# (a fake in the reference app). A plan makes no outside call; its commit does.

GET {{base}}/_agent/ops/invoice.send
HTTP 200
[Asserts]
jsonpath "$.effects" contains "external"
jsonpath "$.idempotency" == "key_required"

POST {{base}}/op/customer.create
Idempotency-Key: ext-cust-{{run_id}}
{"name": "Mail SRL {{run_id}}", "currency": "EUR"}
HTTP 200
[Captures]
customer_id: jsonpath "$.data.customer_id"

POST {{base}}/op/invoice.create
Idempotency-Key: ext-inv-{{run_id}}
{"customer_id": "{{customer_id}}", "lines": [{"description": "Hosting", "amount_cents": 2500}]}
HTTP 200
[Captures]
invoice_id: jsonpath "$.data.invoice_id"

# A draft cannot be sent
POST {{base}}/op/invoice.send
Idempotency-Key: ext-draft-{{run_id}}
{"invoice_id": "{{invoice_id}}", "to": "billing@example.com"}
HTTP 422
[Asserts]
jsonpath "$.error.code" == "not_issued"
jsonpath "$.error.next[*].op" contains "invoice.issue"

POST {{base}}/op/invoice.issue
Idempotency-Key: ext-issue-{{run_id}}
{"invoice_id": "{{invoice_id}}"}
HTTP 200

# The plan lists the outside call without making it
POST {{base}}/op/invoice.send?mode=plan
Idempotency-Key: ext-plan-{{run_id}}
{"invoice_id": "{{invoice_id}}", "to": "billing@example.com"}
HTTP 200
[Captures]
token: jsonpath "$.plan.commit_token"
plan_trace: jsonpath "$.trace"
[Asserts]
jsonpath "$.ok" == true
jsonpath "$.data.invoice_id" == "{{invoice_id}}"
jsonpath "$.data.message_id" startsWith "msg_"
jsonpath "$.plan.effects[?(@.kind == 'external')].target" contains "mail.send"

GET {{base}}/_agent/trace/{{plan_trace}}
HTTP 200
[Asserts]
jsonpath "$.mode" == "plan"
jsonpath "$.effects" count == 0

# The commit makes the outside call and traces it
POST {{base}}/op/invoice.send/commit
Idempotency-Key: ext-plan-{{run_id}}
{"commit_token": "{{token}}"}
HTTP 200
[Captures]
commit_trace: jsonpath "$.trace"
[Asserts]
jsonpath "$.ok" == true
jsonpath "$.data.invoice_id" == "{{invoice_id}}"
jsonpath "$.data.message_id" startsWith "msg_"

GET {{base}}/_agent/trace/{{commit_trace}}
HTTP 200
[Asserts]
jsonpath "$.mode" == "commit"
jsonpath "$.effects[?(@.kind == 'external')].target" contains "mail.send"

# A live call makes the outside call; a retry with its key replays the response
POST {{base}}/op/invoice.send
Idempotency-Key: ext-live-{{run_id}}
{"invoice_id": "{{invoice_id}}", "to": "accounts@example.com"}
HTTP 200
[Captures]
message_id: jsonpath "$.data.message_id"
live_trace: jsonpath "$.trace"
[Asserts]
jsonpath "$.data.message_id" startsWith "msg_"

GET {{base}}/_agent/trace/{{live_trace}}
HTTP 200
[Asserts]
jsonpath "$.mode" == "call"
jsonpath "$.effects[?(@.kind == 'external')].target" contains "mail.send"

POST {{base}}/op/invoice.send
Idempotency-Key: ext-live-{{run_id}}
{"invoice_id": "{{invoice_id}}", "to": "accounts@example.com"}
HTTP 200
[Asserts]
header "Idempotent-Replayed" == "true"
jsonpath "$.data.message_id" == "{{message_id}}"
