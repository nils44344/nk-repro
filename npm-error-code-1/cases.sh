#!/usr/bin/env bash
# "npm error code 1": what fails behind it, where npm shows the real error, and what each workaround does.
set +e
W="$PWD/c1work"; rm -rf "$W"; mkdir -p "$W"
say(){ echo; echo "=================== $*"; }
run(){ echo "\$ $*"; "$@" > "$W/out.txt" 2>&1; local rc=$?; grep -v "^npm notice" "$W/out.txt" | tail -n 40; echo "exit=$rc"; }
NPMV=$(npm -v); echo "node $(node -v), npm $NPMV, $(uname -sr), gcc $(gcc -dumpversion), python $(python3 -V 2>&1)"
app(){ rm -rf "$W/$1"; mkdir -p "$W/$1"; cd "$W/$1"; echo '{"name":"app","version":"1.0.0","private":true}' > package.json; }
allow(){ node -e "const f='package.json',j=require('./'+f);j.allowScripts=Object.assign(j.allowScripts||{},{['$1']:true});require('fs').writeFileSync(f,JSON.stringify(j,null,2))"; }
# a dependency whose postinstall fails
mkdir -p "$W/fail-dep"; cd "$W/fail-dep"
echo '{"name":"fail-dep","version":"1.0.0","scripts":{"postinstall":"node setup.js"}}' > package.json
echo 'console.log("fail-dep: downloading binary..."); console.error("fail-dep: FOO_TOKEN is not set, cannot download"); process.exit(1)' > setup.js
npm pack --silent > /dev/null
# a dependency with a native addon that does not compile (no install script: npm runs node-gyp rebuild because binding.gyp exists)
mkdir -p "$W/gyp-dep"; cd "$W/gyp-dep"
echo '{"name":"gyp-dep","version":"1.0.0","main":"index.js"}' > package.json
echo "{ 'targets': [ { 'target_name': 'addon', 'sources': [ 'addon.c' ] } ] }" > binding.gyp
printf '#include <node_api.h>\nint broken( {\n' > addon.c; echo 'module.exports = 1' > index.js
npm pack --silent > /dev/null

say "A: dependency postinstall exits 1 (npm install)"
app a; run npm install "$W/fail-dep/fail-dep-1.0.0.tgz"; ls node_modules 2>/dev/null; grep -c fail-dep package.json
if [ "${NPMV%%.*}" -ge 12 ]; then say "A2: npm 12 with allowScripts for fail-dep@1.0.0"; app a2; allow "fail-dep@1.0.0"; run npm install "$W/fail-dep/fail-dep-1.0.0.tgz"; fi
say "A3: same with --foreground-scripts"; app a3; [ "${NPMV%%.*}" -ge 12 ] && allow "fail-dep@1.0.0"; run npm install --foreground-scripts "$W/fail-dep/fail-dep-1.0.0.tgz"
say "A4: same with --ignore-scripts"; app a4; [ "${NPMV%%.*}" -ge 12 ] && allow "fail-dep@1.0.0"; run npm install --ignore-scripts "$W/fail-dep/fail-dep-1.0.0.tgz"; ls node_modules 2>/dev/null
say "A5: where the debug log has the script's output"; app a5; [ "${NPMV%%.*}" -ge 12 ] && allow "fail-dep@1.0.0"; npm install "$W/fail-dep/fail-dep-1.0.0.tgz" > /dev/null 2>&1
L=$(ls -t ~/.npm/_logs/*-debug-0.log | head -1); echo "log: $L"; grep -n "FOO_TOKEN\|code 1\|command failed\|postinstall" "$L" | head -8

say "B: npm run build, build script throws"
app b; node -e "const j=require('./package.json');j.scripts={build:'node build.js'};require('fs').writeFileSync('package.json',JSON.stringify(j,null,2))"
echo 'throw new Error("Cannot find module ./config.json from build.js")' > build.js; run npm run build

say "C: native addon fails to compile (binding.gyp, implicit node-gyp rebuild)"
app c; run npm install "$W/gyp-dep/gyp-dep-1.0.0.tgz"
if [ "${NPMV%%.*}" -ge 12 ]; then say "C2: npm 12 with allowScripts for gyp-dep@1.0.0"; app c2; allow "gyp-dep@1.0.0"; run npm install "$W/gyp-dep/gyp-dep-1.0.0.tgz"; fi

say "D: real package: node-sass 9.0.0 on this Node"
app d; [ "${NPMV%%.*}" -ge 12 ] && allow "node-sass@9.0.0"; run npm install node-sass@9.0.0
say "D2: node-sass 9.0.0 with --ignore-scripts, then require it"; app d2; run npm install --ignore-scripts node-sass@9.0.0; run node -e "require('node-sass')"
