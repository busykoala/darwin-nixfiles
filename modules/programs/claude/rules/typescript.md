---
paths:
  - "**/*.{ts,tsx,js,jsx,mjs,cjs}"
  - "**/package.json"
---

# TypeScript and JavaScript

- The lockfile names the package manager (package-lock.json: npm, pnpm-lock.yaml: pnpm, yarn.lock: yarn). Never mix them.
- Type-check with the repo's own script or `tsc --noEmit`; lint with its eslint config.
- Framework behaviour changes between major versions, Next.js in particular. Read the docs of the installed version (context7, or the docs shipped in node_modules) before using an API from memory.
