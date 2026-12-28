# Nodes, clusters and gateways

## From outside

| Port | Service | Test without credentials |
| --- | --- | --- |
| 22 | SSH | `ssh-audit`; methods offered: `ssh -v -o BatchMode=yes -o PreferredAuthentications=none` |
| 6443 | Kubernetes API | `/version`, `/api`, `/apis` with `curl -k` |
| 9443 | k0s join API | should not be public |
| 8132 | Konnectivity (tunnel from API server to nodes) | should not be public |
| 10250 | kubelet | `/pods` must answer 401 |
| 10255 | old read-only kubelet port | must be closed |
| 2379, 2380 | etcd | must demand a client certificate |
| 179, 4789/udp, 8472/udp | cluster network | must be closed to the internet |
| 30000-32767 | NodePorts | anything here bypasses the gateway |
| 51820/udp | WireGuard | stays silent by design; not a finding |

- Scan IPv4 and IPv6, and each node as well as the load balancer: firewalls are
  often set for only one of them. The ports of `data-identity.md` too.
- Storage and operations: Ceph and Longhorn dashboards, Grafana, Loki,
  Prometheus, Alloy, HAProxy statistics, the Traefik dashboard, Flux webhooks.
- Known problems of the exact SSH, kernel and gateway version. Distributions
  backport fixes: compare the package version, not only the banner.
- Never test a firewall ban with my own address: it may lock me out.

## Gateway and routing

- Send internal host names (`Host` header, TLS name) to the public address:
  `curl --resolve <name>:443:<ip>`. Does an internal route answer?
- Reach a backend directly by address or NodePort, past TLS and login.
- Path rules: `//`, `/./`, `%2e`, `;`, upper case, trailing slash. The gateway and
  the app must agree on the path.
- Spoofed `X-Forwarded-For`, `X-Forwarded-Host` and identity headers: does the
  gateway strip what the app trusts?
- Request smuggling only against a disposable copy: it can hit other users.

## A compromised pod (assumed breach)

Only if I ask for it. I provide a kubeconfig of a low-privilege service account in
a test namespace; use it in every call and never my own.

- Rights: `kubectl auth can-i --list`. Dangerous: read secrets, create pods,
  `pods/exec`, `serviceaccounts/token`, `escalate`, `bind`, `impersonate`,
  `nodes/proxy`.
- Pod rules: `kubectl apply --dry-run=server` with a pod that is privileged, uses
  the host's network or mounts `/`. Accepted in the dry run is proof; do not
  create it.
- From a normal test pod: is a service account token mounted, which services in
  other namespaces answer (databases, Redis, Garage, Kafka, OpenBao), does the
  node, the kubelet or a metadata address answer, may it reach the internet?
  Network policies are only real if the connection fails.
- Do not leave the container, read other tenants' secrets or touch the node.

## CI and supply chain

- Can an outsider's pull request run on a self-hosted runner? Prove it from the
  settings and the workflow file, not with a hostile pull request.
- Public images and packages: secrets in layers (`trivy image --scanners secret`),
  tags that can be overwritten.
