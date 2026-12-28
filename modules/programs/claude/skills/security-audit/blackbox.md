# Blackbox mode

Act as an attacker who has only the address. This replaces steps 1 and 2 of the
audit and relaxes step 3 as stated here; step 4 stays the same.

## Scope

`pentest-scope` holds the scope, and a hook blocks the testing tools outside it.

1. Turn my request into one command, as narrow as possible, and run it. My
   approval of its prompt is the permission to attack; ask nothing it answers.

       pentest-scope open app.example.ch 192.0.2.7 --exclude mail.example.ch --hours 4

   Name hosts, not wildcards, unless I ask for discovery. Add `--disposable` only
   if I said the data may be destroyed.
2. Read the addresses it prints. If one belongs to a CDN, a provider's shared
   service or someone else, say so and leave it alone. Test IPv6 addresses too.
3. Ask in one round only for what is missing: test accounts (two of the same role
   and one admin, for access tests), what must not break, whether a production
   system has a backup that was restored successfully, and whether the hosting
   provider or a co-owner has to agree.
4. The hook does not check `curl`, `psql`, `kubectl`, a browser or scripts. Keep
   those in scope yourself, redirects and third-party logins included. If the
   hook denies a call, do not work around it: ask me to widen the scope.
5. When done, or when I say stop: clean up, then `pentest-scope close`.

Do not read the code, configuration or earlier findings yet. If this session
already has, say so in the report: the test was not blind.

## Test

1. **Map** every host: all TCP ports slowly (`naabu -rate 100 -p -`), service
   versions (`nmap -sV`), common UDP ports, TLS, virtual hosts, pages.
2. **Identify** each technology and version. Look up its current advisories
   (vendor page, GitHub advisories, the CISA list of exploited vulnerabilities)
   instead of relying on memory. A version match is a lead, not a finding.
3. **Attack** by surface. Read only the playbooks that fit:
   - `playbooks/web.md`: Next.js, FastAPI, APIs, logins in the app, uploads,
     WebSockets, LLM features
   - `playbooks/nodes-clusters.md`: SSH, node ports, k0s and Kubernetes, gateways,
     dashboards, a compromised pod
   - `playbooks/data-identity.md`: Postgres, Redis, object storage, Kafka,
     Keycloak, OpenBao
   For anything else, work out the same three things: what answers without a
   login, what a low user can reach, what the version is known for.
4. **Chain** findings: two small ones may together give a serious one.

Keep a table of surface, test and result, including what held. An untested
surface is listed as untested.

## Limits

- Prove, then stop. One harmless read or a test record is proof. No table dumps,
  password hashes, shells or file writes, no credentials found used elsewhere.
  If going further would answer a real question, ask with the exact command.
- Start with 5 requests a second and one thread, at most 20. No denial of
  service, and no test for one: report the version instead.
- Forms and APIs that save data write records even at the lowest risk setting:
  use test records. `sqlmap --risk 3` only with a disposable scope.
- No password lists against real accounts, no phishing, nothing left behind.
- Do not send data to public callback services (interactsh, oast): use a listener
  on a host I own, or say that the blind case was not tested.
- Run every tool with `</dev/null` and a time limit: katana, nuclei and naabu
  otherwise wait for input forever.
- Pass tokens and cookies through environment variables, never in the text.
- Stop and tell me at once if the service slows down or returns new errors, if
  you see other people's data, or if you find signs of an earlier break-in.

## Afterwards

Remove test records and accounts you created, and list what you could not
remove. Then read the code: find the cause of each finding, and say which
weaknesses the code shows that the test missed. Check whether logs and alerts
noticed the test, using the times in `~/.local/state/pentest/log.tsv`; an attack
nobody saw is a finding too.
