/**
 * The prod static server `node dev.mjs --prod` runs (scripts/prod-server.mjs).
 *
 * It reads dist/bundle.js from disk on every request, so a rebuild while it
 * runs is served at once. Every response says `Cache-Control: no-store`, so a
 * browser never keeps the page, the bundle or the modules it loads across a
 * reload (spec#241). These run the handler on a temp dist/ with no compile,
 * so they hold even while the app's prod compile is red.
 */
import { describe, it, expect, beforeAll, afterAll } from 'vitest';
import { mkdtempSync, mkdirSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { gunzipSync } from 'node:zlib';
import { request } from 'node:http';
import { createProdServer } from '../../scripts/prod-server.mjs';

let server, base, root;

beforeAll(async () => {
  root = mkdtempSync(join(tmpdir(), 'spectest-prod-'));
  mkdirSync(join(root, 'dist', 'themes'), { recursive: true });
  mkdirSync(join(root, 'src'));
  writeFileSync(join(root, 'dist', 'bundle.js'), 'export const v = 1;\n');
  writeFileSync(join(root, 'dist', 'themes', 'ocean.js'), 'export const theme = "ocean";\n');
  writeFileSync(join(root, 'src', 'api-origin.mjs'), 'export function installApiPort() {}\n');
  server = createProdServer({ root, distDir: join(root, 'dist'), html: '<!DOCTYPE html><p>shell</p>' });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  base = `http://127.0.0.1:${server.address().port}`;
});

afterAll(() => new Promise((resolve) => server.close(resolve)));

/** GET with exact request headers (fetch would add its own Accept-Encoding). */
function get(path, headers = {}) {
  return new Promise((resolve, reject) => {
    request(`${base}${path}`, { headers }, (res) => {
      const chunks = [];
      res.on('data', (c) => chunks.push(c));
      res.on('end', () => resolve({ status: res.statusCode, headers: res.headers, body: Buffer.concat(chunks) }));
    }).on('error', reject).end();
  });
}

describe('prod server: nothing is cached across a reload', () => {
  it.each([
    ['the HTML page', '/', {}],
    ['/bundle.js without gzip', '/bundle.js', {}],
    ['/bundle.js with gzip', '/bundle.js', { 'Accept-Encoding': 'gzip' }],
    ['/src/api-origin.mjs', '/src/api-origin.mjs', {}],
    ['/themes/<name>.js', '/themes/ocean.js', {}],
    ['a missing theme (404)', '/themes/nope.js', {}],
  ])('%s says Cache-Control: no-store', async (_, path, headers) => {
    const res = await get(path, headers);
    expect(res.headers['cache-control']).toBe('no-store');
  });

  it('serves a bundle rebuilt while it runs on the next request, gzip or not', async () => {
    writeFileSync(join(root, 'dist', 'bundle.js'), 'export const v = 2;\n');
    const plain = await get('/bundle.js');
    expect(plain.body.toString()).toBe('export const v = 2;\n');
    const zipped = await get('/bundle.js', { 'Accept-Encoding': 'gzip' });
    expect(zipped.headers['content-encoding']).toBe('gzip');
    expect(gunzipSync(zipped.body).toString()).toBe('export const v = 2;\n');
  });

  it('serves the shell, the api-origin module and themes as before', async () => {
    const page = await get('/anything');
    expect(page.headers['content-type']).toMatch(/text\/html/);
    expect(page.body.toString()).toContain('shell');
    const origin = await get('/src/api-origin.mjs');
    expect(origin.headers['content-type']).toMatch(/javascript/);
    expect(origin.body.toString()).toContain('installApiPort');
    expect((await get('/themes/ocean.js')).body.toString()).toContain('ocean');
    expect((await get('/themes/nope.js')).status).toBe(404);
  });
});
