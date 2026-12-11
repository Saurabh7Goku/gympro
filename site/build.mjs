// Builds the front page into ../build/web, next to the app in ../build/web/app.
import { build } from 'esbuild';
import { cp, mkdir } from 'node:fs/promises';

const out = process.argv[2] ?? '../build/web';
await mkdir(out, { recursive: true });
await cp('static', out, { recursive: true });
await cp('src/index.html', `${out}/index.html`);
await build({ entryPoints: { site: 'src/main.js' }, bundle: true, splitting: true, format: 'esm', minify: true, target: 'es2022', outdir: out, chunkNames: 'stage-[hash]', legalComments: 'none', logLevel: 'info' });
await build({ entryPoints: ['src/site.css'], minify: true, bundle: true, external: ['*.woff2'], outfile: `${out}/site.css`, logLevel: 'info' });
