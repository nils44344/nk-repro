const P = globalThis.URLPattern ?? require('node:url').URLPattern;
const p = new P({ pathname: '/:foo' });
const s = (f) => { try { const r = f(); return r === null ? 'null' : typeof r === 'boolean' ? String(r) : 'match foo=' + r.pathname.groups.foo } catch (e) { return 'throws ' + e.constructor.name } };
const v = typeof Bun !== 'undefined' ? 'bun ' + Bun.version : typeof Deno !== 'undefined' ? 'deno ' + Deno.version.deno : 'node ' + process.version;
console.log('RESULT', v, '| exec("/abc") =', s(() => p.exec('/abc')), '| test("/abc") =', s(() => p.test('/abc')),
  '| exec({pathname}) =', s(() => p.exec({ pathname: '/abc' })), '| exec("/abc", base) =', s(() => p.exec('/abc', 'http://localhost')), '| exec(full URL) =', s(() => p.exec('http://localhost/abc')), '| exec("abc") =', s(() => p.exec('abc')));
console.log('RESULT2', v, '| {pathname: "/abc?x=1"} =', s(() => p.exec({ pathname: '/abc?x=1' })), '| ("/abc?x=1", base) =', s(() => p.exec('/abc?x=1', 'http://localhost')), '| ("//abc", base) =', s(() => p.exec('//abc', 'http://localhost')));
try { p.exec('/abc').pathname.groups; console.log('RESULT3', v, 'no error') } catch (e) { console.log('RESULT3', v, e.message) }
