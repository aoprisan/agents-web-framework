# Reference app: invoicing

Every framework implements this API as its demo and as the target of the conformance
suite. Storage is SQLite. Amounts are integer cents. Currency is ISO 4217 (`EUR`, `RON`,
`USD`).

## Operations

### `customer.create`

- effects: `write`; idempotency: `key_required`
- input: `{ "name": string (1..200), "currency": "EUR" | "RON" | "USD", "vat_code"?: string }`
- output: `{ "customer_id": string /^cus_/ }`
- errors: `duplicate_vat_code` (next: `customer.search`)

### `customer.search`

- effects: `read`; idempotency: `none`
- input: `{ "query": string (1..200), "cursor"?: string, "limit"?: integer (1..50, default 20) }`
- output: `{ "items": [ { "customer_id", "name": {"untrusted": string}, "currency" } ] }` plus `next_cursor` in the envelope
- errors: none
- `name` is user-supplied free text and MUST be wrapped as untrusted.

### `invoice.create`

- effects: `write`; idempotency: `key_required`
- input: `{ "customer_id": string, "lines": [ { "description": string (1..500), "amount_cents": integer >= 1 } ] (1..100), "currency"?: currency (default EUR) }`
- output: `{ "invoice_id": string /^inv_/, "total_cents": integer }`
- errors:
  - `customer_not_found` (next: `customer.search`, "find the id by name or VAT code")
  - `currency_mismatch` (next: `customer.search`, "check the customer's currency")
- invariant: `total_cents` equals the sum of `amount_cents` over `lines`.

### `invoice.get`

- effects: `read`; idempotency: `none`
- input: `{ "invoice_id": string }`
- output: `{ "invoice_id", "customer_id", "currency", "total_cents", "status": "draft" | "issued", "lines": [ { "description": {"untrusted": string}, "amount_cents" } ] }`
- errors: `invoice_not_found` (next: `invoice.list`)

### `invoice.list`

- effects: `read`; idempotency: `none`
- input: `{ "customer_id"?: string, "cursor"?: string, "limit"?: integer (1..50, default 20) }`
- output: `{ "items": [ { "invoice_id", "customer_id", "total_cents", "status" } ] }`

### `invoice.totals`

- effects: `read`; idempotency: `none`; `job: true` (spec 2.1)
- input: `{ "customer_id": string }`
- output: `{ "customer_id", "invoices": integer, "total_cents": integer }`
- errors: `customer_not_found` (next: `customer.search`)
- Runs as a job: a call with valid input answers 202 `job_started`; the job's `response`
  holds the result, or `customer_not_found` when the customer does not exist.
- invariant: `invoices` counts the customer's invoices and `total_cents` sums their
  `total_cents`.

### `invoice.issue`

- effects: `write`, `irreversible`; idempotency: `key_required`
- input: `{ "invoice_id": string }`
- output: `{ "invoice_id", "status": "issued", "number": string }`
- errors: `invoice_not_found`, `already_issued`
- Requires human approval (202 `approval_required`) unless the server runs with
  `AGENT_CONTRACT_AUTO_APPROVE=1`, which the conformance suite sets.

### `invoice.delete`

- effects: `write`, `irreversible`; idempotency: `key_required`
- input: `{ "invoice_id": string }`
- output: `{ "invoice_id", "deleted": true }`
- errors: `invoice_not_found` (next: `invoice.list`), `already_issued` (next: `invoice.get`)
- Deletes a draft invoice. Always requires human approval (202 `approval_required`):
  `AGENT_CONTRACT_AUTO_APPROVE` does not apply to it, so the suite can test a pending
  approval (spec 2.2).

### `invoice.export`

- effects: `read`; idempotency: `none`; `cost: 10` (spec 3.1)
- input: `{ "invoice_id": string }`
- output: `{ "invoice_id", "csv": {"untrusted": string} }`
- errors: `invoice_not_found` (next: `invoice.list`)
- `csv` has a header line `description,amount_cents` and one line per invoice line.
  Descriptions are user-supplied, so the whole text is untrusted.
- The reference app enforces a cost budget of 30 units per caller per hour, the caller
  being the client's IP address. A fresh server therefore allows exactly three exports
  from the suite's address in its first hour.

### `invoice.send`

- effects: `external`; idempotency: `key_required`
- input: `{ "invoice_id": string, "to": string (3..200) }`
- output: `{ "invoice_id", "message_id": string /^msg_/ }`
- errors: `invoice_not_found` (next: `invoice.list`), `not_issued` (next: `invoice.issue`)
- Emails an issued invoice through the outside service `mail.send`. The reference app's
  `mail.send` is a fake that accepts every message and answers a `msg_` id; it never
  sends anything. The call's effect is `{ "kind": "external", "target": "mail.send" }`. Plan mode
  makes no outside call (spec 5): its `message_id` is a placeholder that also starts
  with `msg_`.
