---
paths:
  - "**/*.tf"
  - "**/*.tfvars"
  - "**/playbooks/**"
  - "**/roles/**"
  - "**/group_vars/**"
  - "**/templates/*.yaml"
  - "**/values*.yaml"
  - "**/kustomization.yaml"
---

# Infrastructure code

- Validate offline only: `tofu fmt -check`, `tofu validate`, `ansible-playbook --syntax-check`, `helm lint`, `helm template`, `kubectl kustomize`.
- Read a `check` or `lint` target before running it: some rewrite files or contact a host.
- Never open kubeconfigs, state files, secret tfvars or inventory secrets. Name the file and ask me for the value you need.
- A push or merge may itself apply to production. Find out what the pipeline does before proposing one.
