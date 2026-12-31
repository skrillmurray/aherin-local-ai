// Tests the SearXNG search tool against a stand-in SearXNG:  node tests/searxng.mjs <searxng.mjs the installer wrote>
import { spawn } from 'node:child_process';
import { createServer } from 'node:http';
import { createInterface } from 'node:readline';
let asked, json = true;
const web = createServer((req, res) => {
  const url = new URL(req.url, 'http://x');
  if (url.pathname === '/page') { res.setHeader('content-type', 'text/html'); return res.end('<html><head><title>T</title><style>no</style></head><body><script>no()</script><h1>Hello &amp; hi</h1><p>One</p><p>Two</p></body></html>'); }
  asked = url.searchParams;
  if (!json) { res.statusCode = 403; return res.end(); }
  res.end(JSON.stringify({ results: Array.from({ length: 9 }, (_, i) => ({ title: `Title ${i + 1}`, url: `http://site/${i + 1}`, content: 'x'.repeat(900) })) }));
}).listen(0, '127.0.0.1', async () => {
  const base = `http://127.0.0.1:${web.address().port}`;
  const tool = spawn(process.execPath, [process.argv[2], base, '4', '1', 'de'], { stdio: ['pipe', 'pipe', 'inherit'] });
  const waiting = new Map(); let id = 0, failed = 0;
  createInterface({ input: tool.stdout }).on('line', (l) => { const m = JSON.parse(l); waiting.get(m.id)?.(m); });
  const send = (method, params) => new Promise((ok) => { waiting.set(++id, ok); tool.stdin.write(JSON.stringify({ jsonrpc: '2.0', id, method, params }) + '\n'); });
  const call = async (name, args) => { const r = (await send('tools/call', { name, arguments: args })).result; return { text: r.content[0].text, error: !!r.isError }; };
  const check = (what, good, got) => { console.log(good ? 'ok   ' : 'FAIL ', what, good ? '' : got); if (!good) failed++; };
  setTimeout(() => { console.log('FAIL  no answer in time'); process.exit(1); }, 20000);
  const hello = await send('initialize', { protocolVersion: '2025-06-18', capabilities: {}, clientInfo: { name: 't', version: '1' } });
  check('says hello', hello.result.protocolVersion === '2025-06-18' && hello.result.capabilities.tools, JSON.stringify(hello));
  tool.stdin.write('{"jsonrpc":"2.0","method":"notifications/initialized"}\n');
  const names = (await send('tools/list')).result.tools.map((t) => t.name).join();
  check('two tools', names === 'web_search,read_page', names);
  let r = await call('web_search', { query: 'a b', time: 'week' });
  check('gives as many results as set', (r.text.match(/^\d+\. /gm) || []).length === 4 && r.text.includes('http://site/4'), r.text);
  check('keeps them short', r.text.length < 2000, r.text.length);
  check('passes the settings on', asked.get('q') === 'a b' && asked.get('safesearch') === '1' && asked.get('language') === 'de' && asked.get('time_range') === 'week', String(asked));
  r = await call('read_page', { url: `${base}/page` });
  check('reads a page as text', r.text.includes('Hello & hi\nOne\nTwo') && !r.text.includes('no'), r.text);
  r = await call('read_page', { url: 'file:///etc/passwd' }); check('web pages only', r.error, r.text);
  json = false; r = await call('web_search', { query: 'a' }); check('explains a server without JSON', r.error && r.text.includes('search.formats'), r.text);
  const bad = await send('nope'); check('refuses unknown requests', bad.error?.code === -32601, JSON.stringify(bad));
  process.exit(failed ? 1 : 0);
});
