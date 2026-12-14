// Daily: install the latest @openai/codex, read `codex debug models --bundled`, compare the model slugs with
// codex-catalog/state.json. Prints GITHUB_OUTPUT changed=true and a summary when the version or slug list moved.
import { execFileSync } from 'node:child_process';
import { readFileSync, writeFileSync, existsSync, appendFileSync } from 'node:fs';
const bin = process.argv[2];
const run = (a) => execFileSync(bin, a, { encoding: 'utf8', maxBuffer: 64 * 1024 * 1024, env: { ...process.env, CODEX_HOME: process.env.RUNNER_TEMP + '/codexhome' } });
const version = run(['--version']).trim().replace(/^codex-cli\s+/, '');
const j = JSON.parse(run(['debug', 'models', '--bundled']));
const slugs = (Array.isArray(j) ? j : j.models).map((m) => m.slug || m.id || m.model).sort();
const file = 'codex-catalog/state.json';
const old = existsSync(file) ? JSON.parse(readFileSync(file, 'utf8')) : null;
const added = old ? slugs.filter((s) => !old.slugs.includes(s)) : [];
const removed = old ? old.slugs.filter((s) => !slugs.includes(s)) : [];
const changed = !old || added.length || removed.length;
console.log(`latest ${version}: ${slugs.length} models; added [${added}] removed [${removed}]; state ${old ? old.version : 'none'}`);
if (changed || (old && old.version !== version)) writeFileSync(file, JSON.stringify({ version, slugs }, null, 1) + '\n');
const out = process.env.GITHUB_OUTPUT;
if (out && old && (added.length || removed.length)) {
  appendFileSync(out, `changed=true\ntitle=Codex ${version} model catalog changed: +${added.join(',') || 'none'} -${removed.join(',') || 'none'}\n`);
}
