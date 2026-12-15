# Spec section 9: traces (schemas/trace.schema.json)
# Not covered: replaying a trace in a framework's own tests (framework-side, not HTTP).

POST {{base}}/op/customer.create
Idempotency-Key: trace-cust-{{run_id}}
{"name": "Trace SRL {{run_id}}", "currency": "EUR"}
HTTP 200
[Captures]
customer_id: jsonpath "$.data.customer_id"
write_trace: jsonpath "$.trace"

# A write records its input, decision and applied effect
GET {{base}}/_agent/trace/{{write_trace}}
HTTP 200
[Asserts]
jsonpath "$.id" == "{{write_trace}}"
jsonpath "$.op" == "customer.create"
jsonpath "$.mode" == "call"
jsonpath "$.input.name" == "Trace SRL {{run_id}}"
jsonpath "$.reads" isCollection
jsonpath "$.decision.outcome" == "ok"
jsonpath "$.decision.status" == 200
jsonpath "$.effects" count == 1
jsonpath "$.effects[0].kind" == "insert"
jsonpath "$.started_at" isIsoDate
jsonpath "$.duration_ms" >= 0

# A read records what it read
POST {{base}}/op/customer.search
{"query": "Trace SRL {{run_id}}"}
HTTP 200
[Captures]
read_trace: jsonpath "$.trace"

GET {{base}}/_agent/trace/{{read_trace}}
HTTP 200
[Asserts]
jsonpath "$.op" == "customer.search"
jsonpath "$.input.query" == "Trace SRL {{run_id}}"
jsonpath "$.effects" count == 0
jsonpath "$.decision.outcome" == "ok"

# A plan applies nothing, and records the reads that commit checks
POST {{base}}/op/invoice.create?mode=plan
Idempotency-Key: trace-plan-{{run_id}}
{"customer_id": "{{customer_id}}", "lines": [{"description": "a", "amount_cents": 1}]}
HTTP 200
[Captures]
plan_trace: jsonpath "$.trace"
token: jsonpath "$.plan.commit_token"

GET {{base}}/_agent/trace/{{plan_trace}}
HTTP 200
[Asserts]
jsonpath "$.op" == "invoice.create"
jsonpath "$.mode" == "plan"
jsonpath "$.reads" count >= 1
jsonpath "$.reads[0].version" exists
jsonpath "$.effects" count == 0
jsonpath "$.decision.outcome" == "ok"

# A commit records the planned input and the applied effect
POST {{base}}/op/invoice.create/commit
Idempotency-Key: trace-plan-{{run_id}}
{"commit_token": "{{token}}"}
HTTP 200
[Captures]
commit_trace: jsonpath "$.trace"

GET {{base}}/_agent/trace/{{commit_trace}}
HTTP 200
[Asserts]
jsonpath "$.op" == "invoice.create"
jsonpath "$.mode" == "commit"
jsonpath "$.input.customer_id" == "{{customer_id}}"
jsonpath "$.effects" count == 1

# A domain error records its code
POST {{base}}/op/invoice.create
Idempotency-Key: trace-err-{{run_id}}
{"customer_id": "cus_does_not_exist", "lines": [{"description": "a", "amount_cents": 1}]}
HTTP 422
[Captures]
error_trace: jsonpath "$.trace"

GET {{base}}/_agent/trace/{{error_trace}}
HTTP 200
[Asserts]
jsonpath "$.decision.outcome" == "error"
jsonpath "$.decision.status" == 422
jsonpath "$.decision.code" == "customer_not_found"
jsonpath "$.effects" count == 0

# A framework error is traced too
POST {{base}}/op/invoice.creat
{}
HTTP 404
[Captures]
unknown_trace: jsonpath "$.trace"

GET {{base}}/_agent/trace/{{unknown_trace}}
HTTP 200
[Asserts]
jsonpath "$.op" == "invoice.creat"
jsonpath "$.decision.code" == "unknown_op"

# A replay gets its own trace
POST {{base}}/op/customer.create
Idempotency-Key: trace-cust-{{run_id}}
{"name": "Trace SRL {{run_id}}", "currency": "EUR"}
HTTP 200
[Captures]
replay_trace: jsonpath "$.trace"

GET {{base}}/_agent/trace/{{replay_trace}}
HTTP 200
[Asserts]
jsonpath "$.decision.outcome" == "replayed"
jsonpath "$.effects" count == 0
