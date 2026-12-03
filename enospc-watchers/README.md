# ENOSPC: System limit for number of file watchers reached

Repro for [ENOSPC: System limit for number of file watchers reached, tested](https://nilaykabariya.blog/fixes/enospc-system-limit-for-number-of-file-watchers-reached).

GitHub Actions `ubuntu-latest` (kernel 7.0.0-1020-azure), Node 24.22.3, December 3, 2026 (UTC). `fs.inotify.max_user_watches` lowered with `sudo sysctl -w` against a project of 600 folders with one `.js` file each.

| Script | Run | What it covers |
|---|---|---|
| `cases.sh` | [47053550725](https://github.com/nils44344/nk-repro/actions/runs/47053550725) | Node `fs.watch`, Vite 8.4.1 start, nodemon 3.1.14, per-process watch count (job cancelled after that step hung; its Next.js cases failed for an unrelated `"type": "commonjs"` reason and are redone in round 3) |
| `cases2.sh` | [47110425662](https://github.com/nils44344/nk-repro/actions/runs/47110425662) | Vite: are edits served at the limit, with and without `usePolling` |
| `cases3.sh` | [47110963127](https://github.com/nils44344/nk-repro/actions/runs/47110963127) | Next.js 16.5.0 edits at limits 300 and 100, `max_user_instances`, sysctl file order |

Results in short:

- Node `fs.watch`: `ENOSPC` after 287 watchers at a limit of 300 (the limit counts all of the same user's watches).
- Vite 8.4.1: kept serving, logged `file watcher error: ENOSPC`, and served the OLD content after two files were edited. `server.watch.usePolling: true` served the edits.
- Next.js 16.5.0: no errors and edits served at 300; at 100 Turbopack printed `OS file watch limit reached` and the page returned 500.
- nodemon 3.1.14: `Internal watch failed: ENOSPC` and exit; `-L` started fine.
- `max_user_instances`: once used up, `fs.watch` throws `EMFILE: too many open files, watch`.
- `/etc/sysctl.conf` set the limit on this image and won over files in `/etc/sysctl.d/` after `sysctl --system`.

Logs: `run1.log`, `run2.log`, `run3.log` (ANSI colours removed).
