# Spec section 2.3: MCP over Streamable HTTP
# One tool per operation, generated from the same declaration as the op descriptor.

# Descriptors are the reference for the comparison below
GET {{base}}/_agent/ops
HTTP 200
[Captures]
customer_create_input: jsonpath "$[?(@.name == 'customer.create')].input_schema"
customer_create_doc: jsonpath "$[?(@.name == 'customer.create')].doc"
customer_search_input: jsonpath "$[?(@.name == 'customer.search')].input_schema"
customer_search_doc: jsonpath "$[?(@.name == 'customer.search')].doc"
invoice_create_input: jsonpath "$[?(@.name == 'invoice.create')].input_schema"
invoice_create_doc: jsonpath "$[?(@.name == 'invoice.create')].doc"
invoice_get_input: jsonpath "$[?(@.name == 'invoice.get')].input_schema"
invoice_get_doc: jsonpath "$[?(@.name == 'invoice.get')].doc"
invoice_list_input: jsonpath "$[?(@.name == 'invoice.list')].input_schema"
invoice_list_doc: jsonpath "$[?(@.name == 'invoice.list')].doc"
invoice_issue_input: jsonpath "$[?(@.name == 'invoice.issue')].input_schema"
invoice_issue_doc: jsonpath "$[?(@.name == 'invoice.issue')].doc"
invoice_totals_input: jsonpath "$[?(@.name == 'invoice.totals')].input_schema"
invoice_totals_doc: jsonpath "$[?(@.name == 'invoice.totals')].doc"
invoice_delete_input: jsonpath "$[?(@.name == 'invoice.delete')].input_schema"
invoice_delete_doc: jsonpath "$[?(@.name == 'invoice.delete')].doc"
invoice_export_input: jsonpath "$[?(@.name == 'invoice.export')].input_schema"
invoice_export_doc: jsonpath "$[?(@.name == 'invoice.export')].doc"
invoice_send_input: jsonpath "$[?(@.name == 'invoice.send')].input_schema"
invoice_send_doc: jsonpath "$[?(@.name == 'invoice.send')].doc"

POST {{base}}/mcp
Accept: application/json, text/event-stream
Content-Type: application/json
{"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {"protocolVersion": "2025-11-25", "capabilities": {}, "clientInfo": {"name": "agent-contract-conformance", "version": "0.1.0"}}}
HTTP 200
[Captures]
session: header "Mcp-Session-Id"
protocol: jsonpath "$.result.protocolVersion"
[Asserts]
header "Content-Type" contains "application/json"
header "Mcp-Session-Id" exists
jsonpath "$.jsonrpc" == "2.0"
jsonpath "$.id" == 1
jsonpath "$.result.protocolVersion" isString
jsonpath "$.result.capabilities.tools" exists
jsonpath "$.result.serverInfo.name" isString

# A notification gets 202 and no body
POST {{base}}/mcp
Accept: application/json, text/event-stream
Content-Type: application/json
Mcp-Session-Id: {{session}}
MCP-Protocol-Version: {{protocol}}
{"jsonrpc": "2.0", "method": "notifications/initialized"}
HTTP 202

# All tools in one page, one per operation
POST {{base}}/mcp
Accept: application/json, text/event-stream
Content-Type: application/json
Mcp-Session-Id: {{session}}
MCP-Protocol-Version: {{protocol}}
{"jsonrpc": "2.0", "id": 2, "method": "tools/list"}
HTTP 200
[Asserts]
header "Content-Type" contains "application/json"
jsonpath "$.jsonrpc" == "2.0"
jsonpath "$.id" == 2
jsonpath "$.result.tools" count == 10
jsonpath "$.result.nextCursor" not exists
jsonpath "$.result.tools[?(@.name == 'customer_create')].description" == "{{customer_create_doc}}"
jsonpath "$.result.tools[?(@.name == 'customer_create')].inputSchema" == {{customer_create_input}}
jsonpath "$.result.tools[?(@.name == 'customer_search')].description" == "{{customer_search_doc}}"
jsonpath "$.result.tools[?(@.name == 'customer_search')].inputSchema" == {{customer_search_input}}
jsonpath "$.result.tools[?(@.name == 'invoice_create')].description" == "{{invoice_create_doc}}"
jsonpath "$.result.tools[?(@.name == 'invoice_create')].inputSchema" == {{invoice_create_input}}
jsonpath "$.result.tools[?(@.name == 'invoice_get')].description" == "{{invoice_get_doc}}"
jsonpath "$.result.tools[?(@.name == 'invoice_get')].inputSchema" == {{invoice_get_input}}
jsonpath "$.result.tools[?(@.name == 'invoice_list')].description" == "{{invoice_list_doc}}"
jsonpath "$.result.tools[?(@.name == 'invoice_list')].inputSchema" == {{invoice_list_input}}
jsonpath "$.result.tools[?(@.name == 'invoice_issue')].description" == "{{invoice_issue_doc}}"
jsonpath "$.result.tools[?(@.name == 'invoice_issue')].inputSchema" == {{invoice_issue_input}}
jsonpath "$.result.tools[?(@.name == 'invoice_totals')].description" == "{{invoice_totals_doc}}"
jsonpath "$.result.tools[?(@.name == 'invoice_totals')].inputSchema" == {{invoice_totals_input}}
jsonpath "$.result.tools[?(@.name == 'invoice_delete')].description" == "{{invoice_delete_doc}}"
jsonpath "$.result.tools[?(@.name == 'invoice_delete')].inputSchema" == {{invoice_delete_input}}
jsonpath "$.result.tools[?(@.name == 'invoice_export')].description" == "{{invoice_export_doc}}"
jsonpath "$.result.tools[?(@.name == 'invoice_export')].inputSchema" == {{invoice_export_input}}
jsonpath "$.result.tools[?(@.name == 'invoice_send')].description" == "{{invoice_send_doc}}"
jsonpath "$.result.tools[?(@.name == 'invoice_send')].inputSchema" == {{invoice_send_input}}
