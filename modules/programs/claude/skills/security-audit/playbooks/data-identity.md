# Data services and identity

None of the data services should answer from the internet; reachable alone is a
finding. Then test what they allow without a login. Read metadata, never content.

| Service | Ports | First test |
| --- | --- | --- |
| Postgres, PgBouncer | 5432, 6432 | `psql "host=<h> user=postgres sslmode=disable connect_timeout=5" -w -c 'select version()'`: is unencrypted refused, is a password demanded? |
| Redis, Valkey | 6379 | `valkey-cli -h <h> ping`, then `info server` |
| Garage | 3900 S3, 3901 RPC, 3902 web, 3903 admin | `/metrics` on 3903 is open unless a token is set; `/health`; anonymous bucket listing |
| Kafka | 9092-9094 | `kafkactl get topics`: plaintext, anonymous listing |
| RabbitMQ | 5672, 15672 | management page, `guest` from outside |
| SQL Server | 1433 | `nmap --script ms-sql-info` |
| OpenBao | 8200 | `/v1/sys/health`, `/v1/sys/seal-status`, the UI, `/v1/sys/metrics` |

## With a test account

- **Postgres**: rights of the application role: superuser, `CREATEROLE`,
  `pg_read_server_files`, `pg_execute_server_program`, owner of its tables, other
  databases. Row-level security: another tenant's test row, read and write.
- **Redis**: `acl whoami`, `acl list` without the hashes. Session or queue data
  an app trusts blindly: judge from the code afterwards, do not overwrite keys. Do
  not run `keys *`, `monitor`, `flush*`, `config set` or `debug`.
- **Object storage**: list, read and write another bucket or key prefix, public
  buckets, lifetime of presigned URLs.
- **Kafka**: topics readable and writable beyond the account's own, creating
  topics, foreign consumer groups. Produce only to a test topic: a forged event
  may start real work.
- **Pipelines**: the same test record twice, out of order, with an old schema, a
  broken field or `=1+1` in a CSV export. Is it rejected, counted, and visible?
- **OpenBao**: `token lookup` on your own token, then `token capabilities` on
  other paths. List names at most, never read values.

## Keycloak and other identity providers

- `/realms/<realm>/.well-known/openid-configuration`; admin console and `master`
  realm reachable from the internet; version against advisories. There were many
  in 2026, so look at the current list.
- Redirect URI, per client: other path, other subdomain, `..;/`, encoded slash,
  `@`, extra port, fragment, `http`. An accepted foreign address is proof; stop
  before a real user's code is sent there.
- Flow: code without PKCE, `plain` PKCE, code used twice, missing or reused
  `state` and `nonce`, implicit and password grants still allowed.
- Tokens, against each application: `alg: none`, a key-type swap, unknown `kid`,
  wrong issuer or audience, expired, ID token instead of access token, a token of
  another client or realm.
- Token exchange, refresh after logout, disabled users, role removed but still in
  the token, open self-registration, email change without confirmation.
- Different answers for known and unknown users in login and reset.
- SAML: unsigned assertion, signature moved to another element, wrong audience,
  replay.
- Second factor: skipped by calling the next step, by the reset flow or by
  another client.
