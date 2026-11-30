/**
 * The static server `node dev.mjs --prod` runs once the production compile is
 * done: the HTML shell, dist/bundle.js (gzipped when the browser accepts it),
 * src/api-origin.mjs and dist/themes/<name>.js.
 *
 * Every file is read from disk on each request, so a bundle rebuilt while the
 * server runs is the one the next request gets.
 */
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { join } from 'node:path';
import { gzip } from 'node:zlib';
import { promisify } from 'node:util';

const gzipAsync = promisify(gzip);

/**
 * @param {{ root: string, distDir: string, html: string }} opts
 *   root: the project folder (src/api-origin.mjs is read from it);
 *   distDir: where the compile wrote bundle.js and themes/;
 *   html: the page every other path gets.
 */
export function createProdServer({ root, distDir, html }) {
  return createServer(async (req, res) => {
    const url = req.url ?? '/';
    // A rebuilt bundle must reach the page on one plain reload, so no response
    // (page, bundle, modules, themes, 404s) is kept by the browser (spec#241).
    // serve-prod.mjs and `spec dev`'s /bundle.js say the same.
    res.setHeader('Cache-Control', 'no-store');

    if (url === '/bundle.js') {
      try {
        const content = await readFile(join(distDir, 'bundle.js'));
        const acceptGzip = (req.headers['accept-encoding'] || '').includes('gzip');
        if (acceptGzip) {
          const compressed = await gzipAsync(content);
          res.writeHead(200, { 'Content-Type': 'application/javascript', 'Content-Encoding': 'gzip' });
          res.end(compressed);
        } else {
          res.writeHead(200, { 'Content-Type': 'application/javascript' });
          res.end(content);
        }
      } catch {
        res.writeHead(404);
        res.end('Not found');
      }
      return;
    }

    if (url === '/src/api-origin.mjs') {
      try {
        const content = await readFile(join(root, 'src', 'api-origin.mjs'));
        res.writeHead(200, { 'Content-Type': 'application/javascript' });
        res.end(content);
      } catch {
        res.writeHead(404);
        res.end('Not found');
      }
      return;
    }

    // Serve theme files from dist/themes/
    if (url.startsWith('/themes/') && url.endsWith('.js')) {
      try {
        const content = await readFile(join(distDir, url));
        res.writeHead(200, { 'Content-Type': 'application/javascript' });
        res.end(content);
      } catch {
        res.writeHead(404);
        res.end('Not found');
      }
      return;
    }

    // Everything else → HTML shell
    res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
    res.end(html);
  });
}
