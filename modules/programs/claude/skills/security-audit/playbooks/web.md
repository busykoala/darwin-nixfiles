# Web applications and APIs

## Find the surface

- `katana -u <url> -fs fqdn -jc -d 3 -rl 5 -c 2`. Without `-fs fqdn` it also
  crawls sibling subdomains.
- `ffuf -u <url>/FUZZ -w <list> -rate 5 -t 2 -ac -sa` with a small word list.
- `nuclei -u <url> -rl 5 -c 2 -ni -etags dos,fuzz,intrusive`.
- Source maps, `robots.txt`, `/.well-known/`, `/api/health`, `/metrics`, `/.git/`,
  `/.env` (report that it exists, do not print it).
- Cookies (`Secure`, `HttpOnly`, `SameSite`), CORS with a foreign `Origin`,
  content security policy, framing.

## Next.js

- Version: `window.next.version` in the browser. Self-hosted apps get no patch
  from the platform, so check it against every advisory since that release.
- Access checks only in `middleware`/`proxy`: request each protected page also as
  `.rsc`, with the `RSC: 1` header, as `/_next/data/<build>/<page>.json`, with and
  without locale, with encoded or doubled slashes, and with
  `x-middleware-subrequest`. Compare with the normal response.
- Server Actions are public endpoints. Take the `Next-Action` id from a page and
  call it logged out, as another user, and with other argument types.
- Data sent to client components beyond what the page shows.
- `/_next/image?url=` and any URL parameter for SSRF.
- Shared caching of personal pages: always add a unique query parameter, so that
  a poisoned entry reaches nobody else.
- Auth.js/NextAuth: `callbackUrl` to a foreign host, trusted `Host` and
  `X-Forwarded-Host`, account linking by email address.

## FastAPI, Starlette, Express

- `/docs`, `/redoc`, `/openapi.json`. With a schema:
  `uvx schemathesis run <url>/openapi.json --url <url> --rate-limit 5/s --workers 1
  --max-examples 20 --exclude-method DELETE`. It writes records: test account.
- Endpoints missing from the schema or without the login dependency others have.
- Extra fields in a body (`role`, `owner_id`, `is_admin`), wrong types, huge page
  sizes, stack traces in errors.
- Static files and downloads: `../`, encoded, absolute paths.
- A development server on the internet: Vite (`/@fs/`, `/@vite/client`), debug mode.

## Injection

- SQL: `sqlmap -u '<url>' -p <parameter> --batch --ignore-redirects --level 2
  --risk 1 --threads 1 --delay 0.2 --output-dir <scratch>`; add `--dbms postgresql`
  or `sqlite` once known. Request files are blocked: use `--data` and `--cookie`.
  Try sort, filter and search parameters, JSON fields and headers first. Proof:
  `--banner --current-user`.
- XSS: `dalfox scan '<url>' --rate-limit 5 --workers 2`, never `--blind-oob`; then
  confirm in the browser. Stored fields: names, file names, Markdown, SVG.
- Templates (Jinja2): `{{7*7}}` in names, emails and exports. Commands and file
  names passed to `ffmpeg`, ImageMagick or a shell: a short delay is proof.
- SSRF: loopback, private and link-local addresses, `169.254.169.254`, cluster
  names (`kubernetes.default.svc`), a redirect to them, IPv6 spellings.

## Access and logic

- Take every request of user A and repeat it as user B, as a lower role and
  logged out: read, change, delete, export. Also nested and guessable ids.
- Sessions: valid after logout, password change or role removal? Reset links used
  twice, for another account, or built from the `Host` header.
- Missing rate limits: at most 30 attempts on a test account.
- Money, quotas, bookings: skipped steps, negative or huge values, replay. Two
  identical requests at the same moment, 10 at most, on test records.
- Uploads: type and size checks, HTML or SVG served from the app's own domain,
  archive paths, presigned URLs reused for another key.

## WebSockets and LiveKit

- `websocat` with a foreign `Origin`, no token, an expired one and another user's.
- LiveKit tokens: valid for one room only, short-lived, no `roomAdmin` or
  `roomCreate` for normal users.

## LLM features

- Instructions hidden in documents, web pages and profile fields. Can they reach
  another user's data, the system prompt or a tool with side effects?
- Model output rendered as HTML, Markdown images that leak data in their URL.
- Cost: missing limits per user. Prove with a few requests; every call costs money.
