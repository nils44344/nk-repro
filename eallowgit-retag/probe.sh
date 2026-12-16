#!/usr/bin/env bash
# allow-git=root: change the tag of a root git dependency, run npm install again.
# Local git repo with two tags, no network for the dependency itself.
set -u
NPMV="$1"
W="${RUNNER_TEMP:-/tmp}/retag-$NPMV"; rm -rf "$W"; mkdir -p "$W/dep" "$W/proj"
cd "$W/dep" && git init -q -b main && git config user.email a@b.c && git config user.name t
echo '{"name":"dep","version":"1.0.0"}' > package.json && git add -A && git commit -qm v1 && git tag v1
echo '{"name":"dep","version":"2.0.0"}' > package.json && git commit -qam v2 && git tag v2
DEP="$(pwd)"; command -v cygpath >/dev/null && DEP="$(cygpath -m "$DEP")"; case "$DEP" in /*) U="git+file://$DEP";; *) U="git+file:///$DEP";; esac; echo "dep url: $U"
cd "$W/proj"
export HOME="$W/home"; mkdir -p "$HOME"; export npm_config_userconfig="$W/empty-npmrc"; : > "$npm_config_userconfig"
npm i -g "npm@$NPMV" --prefix "$W/npm" >/dev/null 2>&1; NPMCLI="$(find "$W/npm" -path "*node_modules/npm/bin/npm-cli.js" | head -1)"; command -v cygpath >/dev/null && NPMCLI="$(cygpath -m "$NPMCLI")"
npm() { node "$NPMCLI" "$@"; }
echo "npm $(npm --version) node $(node --version)"
for mode in root all; do
  echo "----- allow-git=$mode -----"
  rm -rf node_modules package-lock.json
  echo "allow-git=$mode" > .npmrc
  echo "{\"name\":\"p\",\"dependencies\":{\"dep\":\"$U#v1\"}}" > package.json
  echo "[install tag v1]"; npm install 2>&1 | tail -3; echo "exit=${PIPESTATUS[0]}"
  echo "{\"name\":\"p\",\"dependencies\":{\"dep\":\"$U#v2\"}}" > package.json
  echo "[change tag to v2, install again]"; npm install 2>&1 | tail -4; echo "exit=${PIPESTATUS[0]}"
  echo "installed version: $(node -p "require('./node_modules/dep/package.json').version" 2>&1)"
done
echo "----- allow-git=root, then one run with --allow-git=all, then root again -----"
rm -rf node_modules package-lock.json; echo "allow-git=root" > .npmrc
echo "{\"name\":\"p\",\"dependencies\":{\"dep\":\"$U#v1\"}}" > package.json; npm install >/dev/null 2>&1
echo "{\"name\":\"p\",\"dependencies\":{\"dep\":\"$U#v2\"}}" > package.json
npm install 2>&1 | tail -2; echo "exit(root)=${PIPESTATUS[0]}"
npm install --allow-git=all 2>&1 | tail -2; echo "exit(all once)=${PIPESTATUS[0]}"
npm install 2>&1 | tail -2; echo "exit(root again)=${PIPESTATUS[0]}"
npm ci 2>&1 | tail -2; echo "exit(ci)=${PIPESTATUS[0]}"
