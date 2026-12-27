# FKLD Docs

FKLD extends FOLD with `fkld:`-namespaced metadata for kirigami-oriented
workflows. The code in this repository is split into small modules, each with
its own responsibility and validation rules.

## What Shipped

- [Specification](spec.md): namespace, version stamp, and key registry.
- [Cuts](cuts.md): architectural cut subtypes on `edges_assignment === 'C'`.
- [Molecules](molecules.md): per-edge molecule parameters.
- [Curvature](curvature.md): per-vertex curvature class, defect, and relief strategy.
- [Materials](materials.md): per-face material and structural metadata.
- [Architecture](architecture.md): file-level project metadata and material library.
- [Types](types.md): schema-level key validation.
- [IO](io.md): parse, serialize, read, write, and validate FKLD files.
- [Bridge](bridge.md): convert between FKLD files and AKDE-style FoldNet data.
- [Filter](filter.md): FOLD filter re-export plus FKLD cut-subtype helpers.
- [Circuit extension](../extensions/circuit/README.md): electronics on a pattern, not part of the core.
- [Vendored FOLD](fold.md): the upstream FOLD source tree and how it is used here.

## Data Model

All FKLD extensions use the `fkld:` prefix and remain valid FOLD files.
The current registry is documented in [Specification](spec.md).

Parallel-array discipline is preserved:

- edge arrays align to `edges_vertices`
- vertex arrays align to `vertices_coords`
- face arrays align to `faces_vertices`

## Public Barrel

```coffeescript
FKLD = require 'fkld'

FKLD.spec
FKLD.cuts
FKLD.molecules
FKLD.curvature
FKLD.materials
FKLD.architecture
FKLD.types
FKLD.io
FKLD.bridge
FKLD.filter
```

## Working Files

- `src/` contains the CoffeeScript source.
- `extensions/` contains optional extensions that the core does not load.
- `lib/` contains compiled JavaScript.
- `test/` covers the exported behavior.
- `examples/fold-upstream/` contains upstream FOLD fixtures used for interop checks.

