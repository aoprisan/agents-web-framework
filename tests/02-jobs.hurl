# Spec section 2.1: jobs, with invoice.totals (declared job: true)

GET {{base}}/_agent/ops/invoice.totals
HTTP 200
[Asserts]
jsonpath "$.job" == true
jsonpath "$.effects" contains "read"

POST {{base}}/op/customer.create
Idempotency-Key: job-cust-{{run_id}}
{"name": "Jobs SRL {{run_id}}", "currency": "EUR"}
HTTP 200
[Captures]
customer_id: jsonpath "$.data.customer_id"

POST {{base}}/op/invoice.create
Idempotency-Key: job-inv-1-{{run_id}}
{"customer_id": "{{customer_id}}", "lines": [{"description": "Design", "amount_cents": 5000}]}
HTTP 200

POST {{base}}/op/invoice.create
Idempotency-Key: job-inv-2-{{run_id}}
{"customer_id": "{{customer_id}}", "lines": [{"description": "Build", "amount_cents": 7000}, {"description": "Run", "amount_cents": 500}]}
HTTP 200

# Input errors are answered at once, not as a job
POST {{base}}/op/invoice.totals
{"customer": "{{customer_id}}"}
HTTP 400
[Asserts]
jsonpath "$.error.code" == "invalid_input"
jsonpath "$.job" not exists

# Plan mode never starts a job
POST {{base}}/op/invoice.totals?mode=plan
{"customer_id": "{{customer_id}}"}
HTTP 200
[Asserts]
jsonpath "$.ok" == true
jsonpath "$.data.invoices" == 2
jsonpath "$.data.total_cents" == 12500
jsonpath "$.job" not exists

# A live call starts a job
POST {{base}}/op/invoice.totals
Idempotency-Key: job-totals-{{run_id}}
{"customer_id": "{{customer_id}}"}
HTTP 202
[Captures]
job_url: jsonpath "$.job"
[Asserts]
jsonpath "$.ok" == false
jsonpath "$.error.code" == "job_started"
jsonpath "$.error.retryable" == false
jsonpath "$.job" startsWith "/_agent/jobs/job_"
jsonpath "$.data" not exists

# The job document, polled until the job ends
GET {{base}}{{job_url}}
[Options]
retry: 50
retry-interval: 100ms
HTTP 200
[Asserts]
jsonpath "$.id" startsWith "job_"
jsonpath "$.op" == "invoice.totals"
jsonpath "$.status" == "succeeded"
jsonpath "$.trace" startsWith "tr_"
jsonpath "$.created_at" isString
jsonpath "$.updated_at" isString
jsonpath "$.response.ok" == true
jsonpath "$.response.data.customer_id" == "{{customer_id}}"
jsonpath "$.response.data.invoices" == 2
jsonpath "$.response.data.total_cents" == 12500

# Once the job ended, a retry with the same key returns its response
POST {{base}}/op/invoice.totals
Idempotency-Key: job-totals-{{run_id}}
{"customer_id": "{{customer_id}}"}
HTTP 200
[Asserts]
header "Idempotent-Replayed" == "true"
jsonpath "$.data.invoices" == 2
jsonpath "$.data.total_cents" == 12500

# The event stream of an ended job: one event named after its status, then the end
GET {{base}}{{job_url}}
Accept: text/event-stream
HTTP 200
[Asserts]
header "Content-Type" contains "text/event-stream"
body contains "event: succeeded"
body contains "\"status\":\"succeeded\""

# A domain error arrives at once (422) or as the failed job's response (202 job_started)
POST {{base}}/op/invoice.totals
Idempotency-Key: job-totals-missing-{{run_id}}
{"customer_id": "cus_does_not_exist_{{run_id}}"}
HTTP *
[Asserts]
jsonpath "$.ok" == false
jsonpath "$.error.code" matches "^(customer_not_found|job_started)$"
