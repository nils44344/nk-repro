#!/usr/bin/env bash
# pnpm 12 script watchdog vs TMOUT: does a script longer than TMOUT get killed?
set -u
V="$1"
W="${RUNNER_TEMP:-/tmp}/tmout-$V"; rm -rf "$W"; mkdir -p "$W/proj"; cd "$W/proj"
export HOME="$W/home"; mkdir -p "$HOME"
npm i -g "pnpm@$V" --prefix "$W/pn" >/dev/null 2>&1; export PATH="$W/pn/bin:$PATH"
echo "pnpm $(pnpm --version) node $(node --version) bash $BASH_VERSION"
echo '{"name":"t","version":"1.0.0","scripts":{"long":"sleep 8; echo finished-after-8s"}}' > package.json
run() { echo "[$1]"; ( eval "$2" ) 2>&1 | tail -6; echo "exit=${PIPESTATUS[0]}"; }
run "no TMOUT" "pnpm run long"
run "TMOUT=3" "TMOUT=3 pnpm run long"
run "TMOUT=0" "TMOUT=0 pnpm run long"
run "TMOUT=3, env -u TMOUT" "TMOUT=3 env -u TMOUT pnpm run long"
run "TMOUT=3, pnpm exec" "TMOUT=3 pnpm exec sleep 8"
