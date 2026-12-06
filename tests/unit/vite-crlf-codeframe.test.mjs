/**
 * vite 5.4.21's generateCodeFrame looped forever on CRLF text (bwoody77/spec#320).
 * Copied from spec's packages/compiler/src/vite-crlf-codeframe.test.ts
 * (bwoody77/spec#322), types stripped: this repo's vitest runs .js/.mjs only.
 *
 * It split lines on /\r?\n/ but counted every line break as one character, so
 * on a CRLF file its running count fell one short per line. Given an `end`
 * offset past that short count, the frame loop's `end > count` never went
 * false, and the run hung instead of printing the error. Every repo on Windows
 * checks this one out CRLF (core.autocrlf=true). The trigger that reaches it
 * from a test run is vite's "dynamic import cannot be analyzed" warning, which
 * frames the import's real start and end offsets: under happy-dom (vitest's web
 * transform) a CRLF module with `import(a + b + c)` a few lines down hung
 * `vitest run` before the guard.
 *
 * patches/vite@5.4.21.patch (spec's copy, byte for byte, registered in
 * pnpm-workspace.yaml) counts each break at its real length and stops the loop
 * past the last line. No vite release fixes it (8.4.1 still has the loop), so
 * drop the patch only when vitest moves to a vite that does. .gitattributes
 * keeping *.js/*.mjs LF (spec#318) avoids the trigger in this repo's own files;
 * it does not fix vite, which is why the patch is here too.
 *
 * The transform runs in a worker: the hang is a synchronous loop, which would
 * block this file's own timeout, so the test terminates the worker instead.
 */
import { createRequire } from 'node:module';
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { Worker } from 'node:worker_threads';
import { afterAll, describe, expect, it } from 'vitest';

// vite is vitest's dependency, not this package's: resolve it from vitest, the
// copy every test run in this repo goes through.
const require = createRequire(import.meta.url);
const viteDir = dirname(createRequire(require.resolve('vitest/package.json')).resolve('vite/package.json'));
const viteEntry = pathToFileURL(join(viteDir, 'dist/node/index.js')).href;

const WORKER = `
const { parentPort, workerData } = require('node:worker_threads');
(async () => {
  const { createServer } = await import(workerData.viteEntry);
  const warnings = [];
  const logger = {
    hasWarned: false,
    info() {}, clearScreen() {}, error() {}, hasErrorLogged: () => false,
    warn(msg) { warnings.push(msg); }, warnOnce(msg) { warnings.push(msg); },
  };
  const server = await createServer({
    root: workerData.root, configFile: false, customLogger: logger,
    server: { middlewareMode: true, hmr: false, ws: false },
    optimizeDeps: { noDiscovery: true, include: [] },
  });
  try {
    await server.transformRequest('/mod.js');
  } finally {
    await server.close();
  }
  parentPort.postMessage(warnings.join('\\n'));
})().catch((e) => parentPort.postMessage({ error: String(e && e.stack || e) }));
`;

function transformWarnings(root, ms) {
  return new Promise((resolve, reject) => {
    const worker = new Worker(WORKER, { eval: true, workerData: { viteEntry, root } });
    const timer = setTimeout(() => {
      void worker.terminate();
      reject(new Error(`vite's transform did not finish in ${ms} ms: the CRLF code-frame hang (spec#320)`));
    }, ms);
    worker.once('message', (m) => {
      clearTimeout(timer);
      void worker.terminate();
      if (typeof m === 'string') resolve(m);
      else reject(new Error(m.error));
    });
    worker.once('error', (e) => {
      clearTimeout(timer);
      reject(e);
    });
  });
}

const stripAnsi = (s) => s.replace(/\x1b\[[0-9;]*m/g, '');

describe('vite generateCodeFrame on CRLF source (spec#320)', () => {
  const root = mkdtempSync(join(tmpdir(), 'spectest-vite-crlf-'));
  afterAll(() => rmSync(root, { recursive: true, force: true }));

  it('frames an unanalyzable dynamic import in a CRLF file, under the right columns, without hanging', async () => {
    const lines = [
      'export const a = 1;',
      'export const b = 2;',
      'export const c = 3;',
      'export const d = 4;',
      'export const e = 5;',
      'export const load = (n) => import(somePrefix + n + someSuffix);',
    ];
    writeFileSync(join(root, 'mod.js'), lines.join('\r\n') + '\r\n');

    const out = stripAnsi(await transformWarnings(root, 8000));

    expect(out).toContain('The above dynamic import cannot be analyzed by Vite.');
    const frame = out.split('\n');
    const at = frame.findIndex((l) => l.startsWith('6  |  export const load'));
    expect(at, out).toBeGreaterThan(-1);
    // The carets sit under the import's argument, not two columns off (one per CR before it).
    const code = frame[at].indexOf('somePrefix');
    const caret = frame[at + 1];
    expect(caret.indexOf('^')).toBe(code);
    expect(caret.slice(code)).toBe('^'.repeat('somePrefix + n + someSuffix'.length));
  }, 15000);
});
