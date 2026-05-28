# Using FKLD from a CDN

Once FKLD is published to npm, every CDN that mirrors npm (unpkg, jsDelivr,
esm.sh, skypack…) serves the bundle automatically. No vendoring, no copying
files into every consuming repo — one `<script>` tag and the global `FKLD`
is available on the page.

## Quick start

```html
<script src="https://unpkg.com/fkld/dist/fkld.min.js"></script>
<script>
  // FKLD is available as a global UMD export
  const file = FKLD.io.empty()
  FKLD.kirigami.set(file, {scale: 'meso', actuation: ['manual']})
  console.log(FKLD.io.serialize(file))
</script>
```

A complete working example lives at [`examples/cdn-demo.html`](../examples/cdn-demo.html).

## CDN URLs

After `npm publish` runs, the same bundle is reachable from at least three
CDNs without any extra setup:

| CDN | URL | Notes |
|---|---|---|
| **unpkg** | `https://unpkg.com/fkld@<ver>/dist/fkld.min.js` | mirrors npm directly; first request triggers a cold-start |
| **jsDelivr** | `https://cdn.jsdelivr.net/npm/fkld@<ver>/dist/fkld.min.js` | aggressive edge caching, lower TTFB in most regions |
| **esm.sh** | `https://esm.sh/fkld@<ver>` | converts CommonJS to ESM on the fly; lets you `import FKLD from 'https://esm.sh/fkld'` |

Replace `<ver>` with a pinned version (`0.1.0`) in production. Omitting it
resolves to the latest published version — convenient for prototyping but
fragile because a future breaking release will silently update your page.

`package.json` declares `"unpkg"` and `"jsdelivr"` fields pointing at
`dist/fkld.min.js`, so the URLs above work with or without the explicit
`/dist/fkld.min.js` suffix — `https://unpkg.com/fkld` resolves to the same
file. The same indirection lets a future spec version remap the default
entry point without breaking existing tags.

## How it's built

```sh
npm run dist       # produces dist/fkld.js + dist/fkld.min.js
```

That script runs:

```
browserify --standalone FKLD -t coffeeify --extension=.coffee \
           ./src/index.coffee -o dist/fkld.js
uglifyjs dist/fkld.js -o dist/fkld.min.js --compress --mangle
```

`--standalone FKLD` makes the bundle a **UMD** module: a single file that
works as

- a `<script>` tag (sets `window.FKLD`),
- a CommonJS module (`const FKLD = require('fkld')`), and
- an AMD module (`define(['fkld'], …)`).

So it loads the same way regardless of whether the consuming codebase uses
bundlers, modules, or plain script tags.

Bundle stats (current `0.1.0`):

| File | Size | Includes |
|---|---|---|
| `dist/fkld.js` | ~357 KB | full source map, debug-friendly |
| `dist/fkld.min.js` | ~142 KB | minified, no comments — CDN target |

Both contain the FKLD modules **and** the vendored FOLD geometry / filter /
convert / file / viewer, so a single tag gives you both layers.

## Publishing checklist

```sh
# 1. Make sure tests are green and the bundle rebuilds from clean.
npm run clean && npm test && npm run build

# 2. Bump version (semver: patch / minor / major).
npm version patch    # → 0.1.1

# 3. Dry-run to see what ends up in the tarball.
npm pack --dry-run

# 4. Publish.
npm publish --access public
```

`prepublishOnly` in `package.json` runs `npm test && npm run build`
automatically, so the published tarball can never miss the dist bundle or
ship with failing tests.

The published tarball contains:

```
lib/         — Node-side CommonJS output
dist/        — browser-side UMD bundles (.js + .min.js)
src/         — CoffeeScript source (so source maps / debugging work)
examples/fold-upstream/   — FOLD test fixtures (used by FKLD interop tests)
LICENSE, LICENSE-FOLD, README.md, FKLD-SPEC.md
```

Everything else (tests, viewer HTML, example scripts) is excluded by the
`files` allowlist in `package.json` — those stay in the GitHub repo only.

## Consuming from npm in a Node / bundler project

```sh
npm install fkld
```

```js
const FKLD = require('fkld')      // CommonJS
// or
import FKLD from 'fkld'           // ESM (via your bundler's interop)
```

Vite / webpack / Rollup pick up `main: lib/index.js` automatically when
running under Node, and `browser: dist/fkld.js` when targeting browsers.
That means **the same `import 'fkld'` works in any environment** without
the consumer needing to know which build to pick.

## Verifying the bundle locally

Run the CDN demo against the local pre-publish bundle:

```sh
python3 -m http.server 8080
open http://localhost:8080/examples/cdn-demo.html
```

(or any other static server). The page rewrites the script src once published
— update the comment in `cdn-demo.html` from `../dist/fkld.js` to the unpkg
URL after the first release.

## Why CoffeeScript at all if we're shipping JS?

Because the FOLD ecosystem is CoffeeScript-native. Vendoring FOLD into FKLD
at the source level (`src/fold/*.coffee`) lets us re-vendor upstream
revisions trivially and lets contributors who know FOLD work on FKLD
without learning a new language. The build step is the boundary: source is
CoffeeScript, ship is `dist/fkld.min.js`. Consumers never touch
CoffeeScript.
