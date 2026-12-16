@AGENTS.md

## Claude Code specifics

- Work in the loop described in AGENTS.md: edit, `just check`, fix. When a reference app
  is running, also run `just conformance <base>`. Never report a milestone done while
  `just check` fails.
- Use the task list for the current milestone; tick items as checks go green.
- When a tool (ajv, Hurl, just) behaves differently from what AGENTS.md assumes, trust
  the tool and its official docs, fix the schemas or tests, and record the change in
  `CHANGELOG.md` and, if it affects other contributors, in AGENTS.md.
- Keep commits small: one schema, one rule or one fix per commit.
