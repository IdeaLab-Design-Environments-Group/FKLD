# Vendored FOLD tests

The CoffeeScript files in this directory are **vendored verbatim** from the
upstream [FOLD](https://github.com/edemaine/fold) repository's `test/`
directory. They exercise the FOLD code in [`../../src/fold/`](../../src/fold/)
through FKLD's package barrel.

| File | Upstream | Test cases | Exercises |
|---|---|---:|---|
| `geom.coffee` | `fold/test/geom.coffee` | 23 | `FKLD.geom.*` (vector / polygon math, topological sort) |

The local variable name in each file is still `FOLD = require '../..'` — the
require resolves to the FKLD package root, whose barrel re-exports the
vendored FOLD modules unchanged, so the destructure `{geom} = FOLD` retrieves
the same module FOLD's own test suite consumes.

## The one intentional patch

Each vendored test has **a single one-line edit** versus its upstream
counterpart, marked with a `# FKLD:` comment:

| File | Upstream line | FKLD line |
|---|---|---|
| `geom.coffee:1` | `FOLD = require '..'` | `FOLD = require '../..'` |

FOLD's test sits at `fold/test/geom.coffee`, so `..` resolves to the FOLD
repo root. FKLD's vendored copy sits one level deeper at
`fkld/test/fold/geom.coffee`, so it needs `../..` to reach the FKLD repo
root and pick up `lib/index.js`. Everything else is byte-identical.

## Re-vendoring procedure

```sh
cp /Users/emredayangac/Documents/fold-reference/test/*.coffee test/fold/
# Re-apply the one-line require patch (or use sed):
sed -i.bak "s|require '\.\.'|require '../..'   # FKLD: one-level deeper than upstream FOLD's test/|" test/fold/geom.coffee
rm test/fold/*.bak
diff /Users/emredayangac/Documents/fold-reference/test/geom.coffee test/fold/geom.coffee
# Expected diff: only the require '..' → require '../..' line.
npm test
```

## What this guarantees

If `test/fold/geom.coffee` passes against FKLD, the vendored `src/fold/`
implementation is behaving identically to upstream FOLD. This is FKLD's
regression gate against re-vendoring errors.

FKLD's own kirigami-specific tests live in [`../*.coffee`](../) and exercise
the `fkld:`-namespaced extensions defined in `src/spec.coffee`,
`src/cuts.coffee`, etc.
