---
paths:
  - "**/*.sql"
  - "**/migrations/**"
  - "**/alembic/**"
  - "**/*migrat*"
  - "**/persistence/**"
  - "**/*outbox*"
  - "**/*ingest*"
  - "**/*importer*"
  - "**/etl/**"
---

# Data, transactions and pipelines

- State the transaction boundary: what commits together, and what a crash or retry between two steps leaves behind. No network call inside an open transaction.
- A database write plus a message is two systems: use the repo's outbox (the event is stored in the same transaction and sent later), never write to both directly.
- Consumers and pipeline steps run more than once. Make them idempotent with a unique key or an upsert, and advance the offset or watermark only after the write commits.
- Enforce invariants with database constraints, not only in code. For read-then-write, name the lock or isolation level that makes it safe.
- Never edit an applied migration. Split a breaking change into expand, backfill, contract; backfill in batches. Say which locks it takes and how to go back.
- Rejected records are counted and kept, never dropped silently. Prove a load by reconciling source and target: counts, plus sums or checksums.
- Test against the real database engine, including a retry and a concurrent run.
- Never put production rows or personal data into fixtures, logs or chat.
