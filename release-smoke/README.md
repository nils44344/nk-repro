# release-smoke

Daily 04:17 UTC (and on demand). Installs the newest release of vite, typescript, playwright (chromium), bun, react + react-dom, prettier and eslint on
ubuntu-latest and windows-latest, runs the first thing people run (build, strict tsc, browser launch, run a file, SSR render, format, lint) and prints
one `RESULT` line per tool. A FAIL opens an issue in this repo, which is the signal to write a post: only what breaks is published.

First run (49473186982, 15 Dec 2026): vite 8.4.3, typescript 7.0.2, playwright 1.66.0, bun 1.4.5, react 19.3.1, prettier 3.10.3, eslint 10.17.0:
14 of 14 PASS on both systems.

Not covered: frameworks (next, nuxt, astro), package managers other than npm, real projects, macOS.
