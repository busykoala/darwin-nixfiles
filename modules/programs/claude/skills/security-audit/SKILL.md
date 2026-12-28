---
name: security-audit
description: Audit a system or repository I own - agree the scope, find weaknesses, prove them safely, plan the hardening.
argument-hint: "[target or area]"
disable-model-invocation: true
model: opus
---

# Security audit

Target: $ARGUMENTS

The Cyber Verification Program covers Opus, Sonnet and Mythos models, not
Fable, so this skill runs on Opus. For follow-up turns, tell me to select it
with `/model opus` if the session uses another model.

## 1. Scope

Read `docs/SECURITY.md`. If it is missing, draft it from the repository and ask
me in one round about what you cannot know, then write it: systems in scope and
who owns them, what is out of scope (provider, router vendor, other people's
hosts and data), what is allowed (passive, active scan, proof of exploitability),
quiet hours, who is affected if a service fails, and the threat model: what
matters, who would attack it, how they would get in.

Work only on systems it names. Resolve a name before scanning it: an address
that belongs to a CDN or a provider is out of scope.

## 2. Look, from the outside in

1. **As code**: firewall, exposed hosts, ingress, RBAC, pod security, image
   pins, secret handling. `trivy config`, `kubescape scan` on manifests,
   `gitleaks git --redact` for the history. For application code use the
   claude-security plugin (`/claude-security`).
2. **From outside**: `dnsx`, `subfinder`, `naabu` or `nmap`, `httpx`,
   `testssl.sh`. Then `nuclei` with a rate limit, without its `dos`, `fuzz` and
   `intrusive` templates.
3. **From inside**, read-only. Commands on the host or the cluster are mine to
   run unless I direct otherwise: give me them and wait for the output.

Compare what is reachable with what the code says should be. A difference is a
finding.

## 3. Prove it

Scanner output is a lead, not a finding. Confirm each one with the least
invasive check that settles it: a version, a response, a harmless request. Never
change data, keep access, or load a service to its limit. Ask before any step
that could interrupt one. Never print a secret you find: name where it is.

Have a subagent that did not find the issues try to refute each one.

## 4. Report and harden

Per finding: what an attacker gains, how it was confirmed, the smallest fix and
how to verify that fix. Order by real risk here, not by scanner score. Say what
was not tested. Write no working exploit into the repository.

Then propose the fixes as changes to the code, highest risk first, and repeat
the check that found the issue once I have applied them.

If a request is blocked, say so and carry on with the rest. Do not rephrase it
to get around the block.
