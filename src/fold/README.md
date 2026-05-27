# Vendored FOLD source

Everything in this directory is **vendored verbatim** from the upstream
[FOLD](https://github.com/edemaine/fold) library by Erik Demaine, Jason Ku,
and Robert Lang. Each file is byte-identical with its upstream counterpart.

## Library sources (`src/fold/*.coffee`)

| File | Upstream | Purpose |
|---|---|---|
| `geom.coffee` | `fold/src/geom.coffee` | Vector / polygon math, topological sort, basic geometry primitives |
| `filter.coffee` | `fold/src/filter.coffee` | Edge/face/vertex filtering, parallel-array remapping, transforms |
| `convert.coffee` | `fold/src/convert.coffee` | Crease-pattern ↔ folded-form conversions, derived-field inference |
| `file.coffee` | `fold/src/file.coffee` | File I/O for Node.js |
| `viewer.coffee` | `fold/src/viewer.coffee` | SVG rendering of FOLD models |
| `oripa.coffee` | `fold/src/oripa.coffee` | ORIPA `.opx` format support (pulled in transitively by `convert.coffee`) |

`oripa.coffee` is required by `convert.coffee:634` so it must be present even
though kirigami-architectural workflows do not target ORIPA directly.

## CLI binary (`src/fold/bin/`)

| File | Upstream | Purpose |
|---|---|---|
| `fold-convert.js` | `fold/bin/fold-convert.js` | Command-line tool that converts between `.opx`, `.fold`, `.svg`. Wrapped by the future `fkld-convert` CLI (PLAN.md Step 8). |

## FOLD spec documentation (`src/fold/doc/`)

| File | Upstream | Purpose |
|---|---|---|
| `spec.md` | `fold/doc/spec.md` | The FOLD format specification (v1.2). FKLD's own `FKLD-SPEC.md` extends this. |
| `api.md` | `fold/doc/api.md` | FOLD library API reference. FKLD inherits this surface area unchanged for the `FKLD.geom`/`FKLD.filter`/`FKLD.convert`/`FKLD.file`/`FKLD.viewer` re-exports. |

## Test fixtures (`examples/fold-upstream/`)

The five `.fold` files in [`../../examples/fold-upstream/`](../../examples/fold-upstream/)
are FOLD's own example files. They serve as fixtures for the FKLD-↔-FOLD
interop tests called out in PLAN.md Step 20.

| File | Upstream | Purpose |
|---|---|---|
| `simple.fold` | `fold/examples/simple.fold` | Smallest 3D folded example (3-fold) |
| `diagonal-cp.fold` | `fold/examples/diagonal-cp.fold` | Diagonal crease pattern |
| `diagonal-folded.fold` | `fold/examples/diagonal-folded.fold` | Folded state of the diagonal example |
| `box.fold` | `fold/examples/box.fold` | Box folding |
| `squaretwist.fold` | `fold/examples/squaretwist.fold` | Classic square-twist crease pattern |

## Why vendor instead of `require 'fold'`?

1. **Source-level interop with the AKDE codebase.** AKDE uses Vite/TypeScript;
   pulling FOLD in via npm means consumers run a transitive `coffee-loader`
   pipeline. Vendoring the `.coffee` sources lets FKLD compile them once with
   its own `npm run coffee` step and ship a single `lib/` output.
2. **Pin against upstream churn.** FOLD is occasionally updated; vendoring
   lets FKLD lock to a known-good revision and re-vendor deliberately.
3. **Easier review.** Architectural-kirigami users can audit the geometry
   primitives they're trusting without chasing through `node_modules`.

## License

These files are MIT-licensed by the original FOLD authors. The full FOLD
MIT license is reproduced at the repository root in
[`../../LICENSE-FOLD`](../../LICENSE-FOLD). FKLD itself is also MIT-licensed
(see [`../../LICENSE`](../../LICENSE)).

## Re-vendoring procedure

When pulling in a new FOLD revision:

```sh
cd /Users/emredayangac/Documents/FKLD         # FKLD repo root
git -C ../fold-reference pull                 # update the FOLD clone
cp ../fold-reference/src/{geom,filter,convert,file,viewer,oripa}.coffee  src/fold/
cp ../fold-reference/bin/fold-convert.js                                 src/fold/bin/
cp ../fold-reference/doc/{spec,api}.md                                   src/fold/doc/
cp ../fold-reference/examples/*.fold                                     examples/fold-upstream/
git diff src/fold/ examples/fold-upstream/                               # review
npm test                                                                  # ensure round-trip
git commit src/fold/ examples/fold-upstream/ -m "Re-vendor FOLD vX.Y.Z"
```

Do not edit these files locally — local changes will be overwritten on the
next re-vendor. If FKLD needs to alter FOLD behaviour, write a wrapper
module in `../` (FKLD's own `src/`) that requires the FOLD module and
extends it, the way `cuts.coffee` extends FOLD's edge-filter pattern.
