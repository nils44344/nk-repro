# Astro: Cross-site POST form submissions are forbidden (behind a proxy)

Repro for an Astro `security.checkOrigin` 403 behind a TLS-terminating proxy, and for [withastro/astro#18916](https://github.com/withastro/astro/issues/18916) (an `allowedDomains` entry with `port: '443'` stops matching `X-Forwarded-Proto: HTTPS` in 7.4.14).

GitHub Actions `ubuntu-latest` (Ubuntu 26.04), Node 24.22.3, npm 11.19.1, December 6, 2026 (UTC). `@astrojs/node` 11.1.15 standalone, `output: 'server'`, one on-demand page that prints `Astro.url` and `Astro.clientAddress` and reads a form POST. Requests sent with curl as a proxy would: `Host: app.example`, `X-Forwarded-For: 203.0.113.7`, `Origin: https://app.example`. The latest astro on npm at run time was 7.4.14, so "latest" = 7.4.14; the fix ([#18939](https://github.com/withastro/astro/pull/18939), merged December 4) was not released yet and is not tested.

| Script | Run | What it covers |
|---|---|---|
| `cases.sh` | [47647159993](https://github.com/nils44344/nk-repro/actions/runs/47647159993) | astro 7.4.13 and 7.4.14; `allowedDomains` with `port: '443'`, without `port`, none; `checkOrigin: false` with and without `allowedDomains`; `X-Forwarded-Proto` `https` and `HTTPS` |
| `cases2.sh` | [47647355435](https://github.com/nils44344/nk-repro/actions/runs/47647355435) | astro 7.4.14: `X-Forwarded-Host` with the upstream address as `Host`, an entry with `hostname` only, no `X-Forwarded-Proto` |

Results in short:

- No `allowedDomains` (both versions): `Astro.url` was `http://localhost:4390/`, `Astro.clientAddress` `127.0.0.1`, and the same-site POST got `403` with the body `Cross-site POST form submissions are forbidden` (`text/plain;charset=UTF-8`). The forwarded headers were ignored.
- `allowedDomains: [{ hostname: 'app.example', protocol: 'https' }]`: URL `https://app.example/`, address `203.0.113.7`, POST 200, with `https` and `HTTPS`, on both versions. A POST with `Origin: https://evil.example` still got 403.
- Same entry plus `port: '443'`: fine on 7.4.13; on 7.4.14 `X-Forwarded-Proto: HTTPS` fell back to `http://localhost:4390/` / `127.0.0.1` and the POST got 403 (`https` lowercase still worked). This is #18916.
- `checkOrigin: false`: every POST got 200, including `Origin: https://evil.example`; it does not fix `Astro.url` (still localhost without a matching entry).
- `hostname`-only entry and `X-Forwarded-Host: app.example` with `Host: 127.0.0.1:4390`: accepted (URL `https://app.example/`). Without `X-Forwarded-Proto` the POST got 403 in every config.
- The server printed nothing about the rejections (only `Server listening on http://127.0.0.1:4390`).

Logs: `run1.log`, `run2.log` (ANSI colours removed).
