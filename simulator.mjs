// Local simulator experiment. Only the bound device CLI can launch the debug clip.
import { execFile } from 'node:child_process';
import { readFile } from 'node:fs/promises';
import { createServer } from 'node:http';
import { promisify } from 'node:util';

const device = process.argv[2];
if (!device) throw new Error('Pass the agent-device executable for the selected simulator.');
const run = promisify(execFile);
const host = '127.0.0.1:41783';
const files = new Map([
  ['/', ['index.html', 'text/html; charset=utf-8']],
  ['/manifest.webmanifest', ['manifest.webmanifest', 'application/manifest+json']],
  ['/demo.js', ['demo.js', 'text/javascript']],
  ['/live-activity.js', ['live-activity.js', 'text/javascript']],
]);
let launching = false;

async function launch(params, res) {
  const seconds = Number(params.get('seconds'));
  const endsAt = Number(params.get('endsAt'));
  const left = endsAt - Date.now();
  if (![90, 180, 300].includes(seconds) || !Number.isSafeInteger(endsAt) ||
      left < 1000 || left > seconds * 1000 + 1000) {
    return res.writeHead(400).end();
  }
  if (launching) return res.writeHead(409).end();

  launching = true;
  try {
    const url = new URL('https://example.com/timer');
    url.searchParams.set('title', 'SET · Отдых');
    url.searchParams.set('seconds', seconds);
    url.searchParams.set('endsAt', endsAt);
    await run(device, [
      'open', 'dev.pwalive.bridge.Clip', '--relaunch', '--no-snapshot',
      '--launch-args', '-testURL', '--launch-args', url.href.replaceAll('+', '%20'),
    ], { timeout: 45000 });
    console.log('TimerClip launched', seconds, endsAt);
    res.writeHead(204).end();
  } finally {
    launching = false;
  }
}

createServer(async (req, res) => {
  res.setHeader('Cache-Control', 'no-store');
  res.setHeader('Content-Security-Policy', "frame-ancestors 'none'");
  if (req.headers.host !== host) return res.writeHead(403).end();
  try {
    const url = new URL(req.url, 'http://' + host);
    if (req.method === 'POST' && url.pathname === '/simulator/start') {
      if (req.headers.origin !== 'http://' + host || req.headers['x-timer-demo'] !== '1') {
        return res.writeHead(403).end();
      }
      return await launch(url.searchParams, res);
    }
    const file = files.get(url.pathname);
    if (req.method !== 'GET' || !file) return res.writeHead(404).end();
    const data = await readFile(new URL('./web/' + file[0], import.meta.url));
    res.writeHead(200, { 'Content-Type': file[1] }).end(data);
  } catch (error) {
    console.error(error.message);
    res.writeHead(500).end();
  }
}).listen(41783, '127.0.0.1', () => console.log('http://' + host));
