#!/usr/bin/env bash
# npm error code EINTEGRITY: one case per cause, and which fix works for which cause.
set +e
W="$PWD/eint-work"; rm -rf "$W"; mkdir -p "$W"
say(){ echo; echo "=================== $*"; }
run(){ echo "\$ $*"; "$@" > "$W/out.txt" 2>&1; local rc=$?; tail -n 25 "$W/out.txt"; echo "exit=$rc"; }
lodash_int(){ node -p "require('./package-lock.json').packages['node_modules/lodash'].integrity"; }
base(){ mkdir -p "$1"; cd "$1"; echo '{"name":"t","version":"1.0.0","private":true}' > package.json
  npm install lodash@4.17.21 --save-exact > /dev/null 2>&1; rm -rf node_modules; }
echo "node $(node -v), npm $(npm -v), $(uname -sr)"
RIGHT=$(npm view lodash@4.17.21 dist.integrity); WRONG=$(npm view lodash@4.17.20 dist.integrity)
echo "lodash 4.17.21 integrity: $RIGHT"; echo "wrong value used (lodash 4.17.20's): $WRONG"

say "CASE 1: wrong integrity in package-lock.json (hand edit / bad merge)"
base "$W/c1"; sed -i "s|$RIGHT|$WRONG|" package-lock.json; grep -c "$WRONG" package-lock.json; cp package-lock.json bad.json
run npm ci
say "1a: npm cache clean --force, then npm ci"
run npm cache clean --force; run npm ci
say "1b: npm install (not ci) with the bad lockfile"
cp bad.json package-lock.json; rm -rf node_modules; run npm install; echo "lockfile lodash integrity now: $(lodash_int)"
say "1c: npm install lodash@4.17.21 (refresh that one package)"
cp bad.json package-lock.json; rm -rf node_modules; run npm install lodash@4.17.21 --save-exact; echo "lockfile lodash integrity now: $(lodash_int)"; rm -rf node_modules; run npm ci
say "1d: delete the integrity field of that entry, then npm install"
cp bad.json package-lock.json; rm -rf node_modules
node -e "const f='package-lock.json',j=require('./'+f);delete j.packages['node_modules/lodash'].integrity;require('fs').writeFileSync(f,JSON.stringify(j,null,2))"
run npm install; echo "lockfile lodash integrity now: $(lodash_int)"; rm -rf node_modules; run npm ci

say "CASE 2: corrupted file in the npm cache"
base "$W/c2"; run npm cache clean --force; run npm ci
P=$(node -e "const i='$RIGHT'.slice(7);const h=Buffer.from(i,'base64').toString('hex');console.log(h.slice(0,2)+'/'+h.slice(2,4)+'/'+h.slice(4))")
C="$(npm config get cache)/_cacache/content-v2/sha512/$P"; ls -l "$C"; chmod u+w "$C"; echo "garbage" >> "$C"; ls -l "$C"
rm -rf node_modules; say "2a: npm ci --offline (cache only)"; run npm ci --offline
rm -rf node_modules; say "2b: npm ci (online)"; run npm ci
say "2c: npm cache verify, then npm ci --offline"
echo "garbage" >> "$C" 2>/dev/null; run npm cache verify; rm -rf node_modules; run npm ci --offline

say "CASE 3: same version republished with different content (private registry, Verdaccio)"
npm install -g verdaccio > /dev/null 2>&1; echo "verdaccio $(verdaccio --version 2>/dev/null)"
mkdir -p "$W/v"; cat > "$W/v/config.yaml" <<'YML'
storage: ./storage
auth:
  htpasswd:
    file: ./htpasswd
    max_users: 100
uplinks:
  npmjs:
    url: https://registry.npmjs.org/
packages:
  'eint-demo':
    access: $all
    publish: $authenticated
    unpublish: $authenticated
  '**':
    access: $all
    proxy: npmjs
log: { type: stdout, format: pretty, level: warn }
YML
(cd "$W/v" && verdaccio --config ./config.yaml --listen 4873 > v.log 2>&1 &)
for i in $(seq 1 30); do curl -sf http://localhost:4873/-/ping > /dev/null && break; sleep 1; done
R=http://localhost:4873
TOKEN=$(curl -s -XPUT -H 'content-type: application/json' -d '{"name":"demo","password":"demo-pass-123"}' $R/-/user/org.couchdb.user:demo | node -pe "JSON.parse(require('fs').readFileSync(0)).token")
echo "//localhost:4873/:_authToken=$TOKEN" > "$W/npmrc"; export NPM_CONFIG_USERCONFIG="$W/npmrc"
mkdir -p "$W/pkg"; cd "$W/pkg"; echo '{"name":"eint-demo","version":"1.0.0","main":"index.js"}' > package.json; echo 'module.exports = 1' > index.js
run npm publish --registry $R
mkdir -p "$W/c3"; cd "$W/c3"; echo '{"name":"t","version":"1.0.0","private":true}' > package.json
run npm install eint-demo@1.0.0 --save-exact --registry $R; node -p "require('./package-lock.json').packages['node_modules/eint-demo'].integrity"; rm -rf node_modules
cd "$W/pkg"; run npm unpublish eint-demo@1.0.0 --force --registry $R; echo 'module.exports = 2' > index.js; run npm publish --registry $R
npm view eint-demo@1.0.0 dist.integrity --registry $R
cd "$W/c3"; say "3a: npm ci with the old tarball still in the npm cache"; run npm ci --registry $R; echo "installed: $(cat node_modules/eint-demo/index.js 2>/dev/null)"
rm -rf node_modules; say "3b: npm cache clean --force, then npm ci"; run npm cache clean --force; run npm ci --registry $R
cp package-lock.json bad.json
rm -rf node_modules; say "3c: npm install (not ci)"; run npm install --registry $R
cp bad.json package-lock.json; rm -rf node_modules; say "3d: npm install eint-demo@1.0.0 (refresh)"; run npm install eint-demo@1.0.0 --save-exact --registry $R
node -p "require('./package-lock.json').packages['node_modules/eint-demo'].integrity"; rm -rf node_modules; run npm ci --registry $R; echo "installed: $(cat node_modules/eint-demo/index.js 2>/dev/null)"
unset NPM_CONFIG_USERCONFIG

say "CASE 4: old lockfileVersion 1 with a wrong sha1 integrity"
mkdir -p "$W/c4"; cd "$W/c4"; echo '{"name":"t","version":"1.0.0","private":true,"dependencies":{"lodash":"4.17.21"}}' > package.json
S1=$(node -p "'sha1-'+Buffer.from('$(npm view lodash@4.17.20 dist.shasum)','hex').toString('base64')")
cat > package-lock.json <<JSON
{"name":"t","version":"1.0.0","lockfileVersion":1,"requires":true,"dependencies":{"lodash":{"version":"4.17.21","resolved":"https://registry.npmjs.org/lodash/-/lodash-4.17.21.tgz","integrity":"$S1"}}}
JSON
run npm cache clean --force; run npm ci; echo "lockfileVersion now: $(node -p "require('./package-lock.json').lockfileVersion")"
