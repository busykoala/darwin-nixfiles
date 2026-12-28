---
paths:
  - "**/auth/**"
  - "**/auth.*"
  - "**/auth-*"
  - "**/auth_*"
  - "**/*oidc*"
  - "**/*saml*"
  - "**/*rbac*"
  - "**/*keycloak*"
  - "**/*realm*"
---

# Identity and access

- Use the repo's identity library. Never write token, signature or password handling by hand.
- Validate every token: signature against the issuer's keys, a fixed algorithm list, issuer, audience, expiry. Decoding is not validating. An ID token is not an API credential.
- Browser and mobile logins use the authorization code flow with PKCE, and check state and nonce. Redirect URIs match exactly, no wildcards.
- Authorise on the server for each request and each object, and deny by default. A hidden button is not access control.
- Link accounts by issuer and subject, not by email address.
- One client per application, with the least roles and scopes it needs. Service accounts get no realm-wide admin role.
- Change the identity provider through its code or realm config, not by hand in the console. Say who loses access if the change is wrong and how to get back in.
- Test the refusals: wrong audience, expired token, missing role, another user's object.
