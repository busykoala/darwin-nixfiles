---
name: security-audit
description: Audit a system or repository I own - agree the scope, find weaknesses, prove them safely, plan the hardening.
argument-hint: "[whitebox|blackbox] [target or area]"
disable-model-invocation: true
model: opus
---

# Security audit

Mode and target: $ARGUMENTS

- **whitebox** (default): read the code and configuration, scan, check from the
  inside. Read-only. Follow the steps below.
- **blackbox**: attack the running system from outside without looking at the
  code. Only when I name this mode; never switch to it yourself. Read
  `blackbox.md` in this skill's folder now: it replaces steps 1 and 2.

The Cyber Verification Program covers Opus, Sonnet and Mythos models, not
Fable, so this skill runs on Opus. For follow-up turns, tell me to select it
with `/model opus` if the session uses another model.

## 1. Scope (whitebox)

Read `docs/SECURITY.md`. If it is missing, draft it from the repository and ask
me in one round about what you cannot know, then write it: systems in scope and
who owns them, what is out of scope (provider, router vendor, other people's
hosts and data), what is allowed (passive, active scan, proof of exploitability),
quiet hours, the hosting provider's testing rules, who is affected if a service
fails, and the threat model: what matters, who would attack it, how they would
get in.

Work only on systems it names. Resolve a name before scanning it: an address
that belongs to a CDN or a provider is out of scope.

## 2. Look, from the outside in (whitebox)

1. **As code**: firewall, exposed hosts, ingress, RBAC, pod security, image
   pins, secret handling. `trivy config`, `kubescape scan` on manifests,
   `gitleaks git --redact` for the history, `zizmor --offline` for GitHub
   workflows; check whether a public repository can reach a self-hosted runner.
   For application code use the claude-security plugin (`/claude-security`).
2. **From outside**: `dnsx`, `subfinder`, `naabu` or `nmap`, `httpx`,
   `testssl.sh`, `ssh-audit`. Then `nuclei` with a rate limit, without its
   `dos`, `fuzz` and `intrusive` templates.
3. **From inside**, read-only. Invoking this skill directs you to run these
   checks yourself, over SSH and through kubeconfig, on the systems in scope.
   Name the host or cluster in every command, never rely on the current one:
   `ssh <host>`, `kubectl --context <ctx>`, `kubescape --kube-context <ctx>`,
   `trivy k8s <ctx>`. Use a read-only account where one exists. Give me a
   command only if you cannot run it: no access, or a password prompt. Anything
   that changes a system stays mine to apply; the one exception is a temporary
   audit tool on a node, removed afterwards.
   - **Cluster**: `kubescape scan framework <cis-version> --host-scan=false
     --keep-local` and `trivy k8s --report summary --disable-node-collector`;
     without those flags they may collect data on the nodes.
   - **Nodes, over SSH**: `lynis audit system`, copied to the node and removed
     afterwards; listening ports, pending updates, and the kubelet and API
     server flags and file permissions. `kube-bench` has no k0s profile: check
     k0s nodes by hand.
4. **Data and identity**, where the system has them. Run these yourself
   too, as in step 3. Read configuration and metadata only: no table rows,
   message contents or secret values. Open `psql` sessions with
   `PGOPTIONS='-c default_transaction_read_only=on'`.
   - **Databases**: network exposure, TLS, `pg_hba.conf`, superusers and role
     memberships, grants to `PUBLIC`, row-level security, whether the
     application role owns its tables, audit logging. Backups: encrypted, stored
     elsewhere, and when a restore was last tested.
   - **Messaging and pipelines**: `kafkactl get acl` and topic settings,
     wildcard ACLs, anonymous access, who may produce to a topic others trust.
     Follow one record from source to target: which credentials each step holds,
     whether a replayed or forged record is accepted, where personal data is
     copied and when it is deleted.
   - **Identity provider (Keycloak)**: version against its advisories, admin
     console exposure, admins without a second factor, brute-force protection,
     token and session lifetimes, signing keys. Per client: wildcard redirect
     URIs or web origins, implicit and password grants, missing PKCE, full
     scope, service-account roles. Leave client secrets out of any export. In
     each application: are issuer, audience and signature really checked?
   - **Secret store (OpenBao)**: policies with wildcards, token lifetimes, auth
     methods, audit devices, root tokens still alive.

Compare what is reachable with what the code says should be. A difference is a
finding.

## 3. Prove it

Scanner output is a lead, not a finding. Confirm each one with the least
invasive check that settles it: a version, a response, a harmless request. Never
change data, keep access, or load a service to its limit. Test logins and
transactions only with test accounts and test records, never by guessing
passwords. Ask before any step that could interrupt a service. Never print a secret you find: name where it is.

Have a subagent that did not find the issues try to refute each one.

## 4. Report and harden

Per finding: what an attacker gains, how it was confirmed, the smallest fix and
how to verify that fix. Order by real risk here, not by scanner score. Say what
was not tested. Write no working exploit into the repository.

Then propose the fixes as changes to the code, highest risk first, and repeat
the check that found the issue once I have applied them.

If a request is blocked, say so and carry on with the rest. Do not rephrase it
to get around the block.
