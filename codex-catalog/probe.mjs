// Prints, for one @openai/codex version: --version, whether `debug models --bundled` runs, model count, slugs.
import { execFileSync } from 'node:child_process';
const bin = process.argv[2];
const run = (args) => execFileSync(bin, args, { encoding: 'utf8', maxBuffer: 64 * 1024 * 1024, shell: process.platform === 'win32', env: { ...process.env, CODEX_HOME: process.env.RUNNER_TEMP + '/codexhome' } });
console.log('version:', run(['--version']).trim());
let out;
try { out = run(['debug', 'models', '--bundled']); } catch (e) { console.log('debug models --bundled FAILED:', String(e.stderr || e.message).split('\n')[0]); process.exit(0); }
const j = JSON.parse(out);
const models = Array.isArray(j) ? j : j.models;
const slugs = models.map((m) => m.slug || m.id || m.model);
console.log('models:', slugs.length);
console.log('slugs:', slugs.join(', '));
console.log('has gpt-6.3-astra:', slugs.includes('gpt-6.3-astra'));
