---
paths:
  - "**/test_*.py"
  - "**/*_test.py"
  - "**/tests/**"
  - "**/__tests__/**"
  - "**/*.test.*"
  - "**/*.spec.*"
  - "**/e2e/**"
---

# Tests

- One test per behaviour, at the public boundary. No tests for private helpers or for cases the types rule out.
- Prefer a new case in an existing table-driven test over a new test function or file.
- When a change makes a test redundant, delete it in the same change.
- Assert behaviour, not implementation details. A test without a meaningful assertion is not a test.
- A claim about end-to-end behaviour needs a test that runs the real pipeline, not a harness that skips a stage.
