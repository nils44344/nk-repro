# Next.js production "digest" errors: where the real message goes

Run on GitHub Actions, December 7, 2026 (UTC): [run 47764666554](https://github.com/nils44344/nk-repro/actions/runs/47764666554), ubuntu-latest, Node 24.22.3, React 19.3.1, Playwright 1.65.2 (headless Chromium). Full log: `run-47764666554.log`.

App (`app/`): App Router, JavaScript, `next build` + `next start` (production) on next 16.5.0 and 16.4.6, and `next dev` on 16.5.0. Every thrown message ends in "(the real cause)" so it can be searched for.

| Case | Browser, production | Server log, production |
|---|---|---|
| Server Component throws, no `error.js` (`/boom`) | HTTP 500, page "This page couldn't load / A server error occurred. Reload to try again." plus `ERROR <digest>`; console `Minified React error #441` | `⨯ Error: <real message>` + stack + `{ digest: '<same digest>' }` |
| Same, under `error.js` (`/caught`) | `error.message` = `Minified React error #441...`, `error.digest` = the digest | same as above |
| Error with its own `digest` set before throw (`/custom`) | `error.digest: MY-OWN-DIGEST-42` | `digest: 'MY-OWN-DIGEST-42'` |
| Server Action throws, caught in client (`/action`) | caught `e.message` = `Minified React error #441...`, `e.digest` set | real message + digest |
| Route Handler throws (`/api/boom`) | HTTP 500, no digest in body | real message, no digest |
| Client Component throws after load (`/client-boom`) | HTTP 200, "This page couldn't load / Reload to try again, or go back.", no digest; real message in console | nothing |

React error 441 (from React's `scripts/error-codes/codes.json`): "An error occurred in the Server Components render. The specific message is omitted in production builds to avoid leaking sensitive details. A digest property is included on this error instance which may provide additional details about the nature of the error."

`instrumentation.js` `onRequestError` received the real message and the digest for render and action errors, and the real message without a digest for the Route Handler (`routeType` `render`, `action`, `route`).

The same error kept the same digest on a second request in one build; the 16.4.6 build gave the same errors different digests than the 16.5.0 build. In `next dev` the real message reached `error.message`, the Server Action catch and the browser console.
