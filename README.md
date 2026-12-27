# FKLD

FKLD, the Flexible Kirigami List Datastructure, is a CoffeeScript library and
JSON data model for adding kirigami-specific metadata on top of the
[FOLD](https://github.com/edemaine/fold) file format.

This repository now keeps the root README intentionally short. The full
documentation is split into module-level files under [`docs/`](docs/index.md):

- [Overview](docs/index.md)
- [Specification](docs/spec.md)
- [Cuts](docs/cuts.md)
- [Molecules](docs/molecules.md)
- [Curvature](docs/curvature.md)
- [Materials](docs/materials.md)
- [Architecture](docs/architecture.md)
- [Types](docs/types.md)
- [IO](docs/io.md)
- [Bridge](docs/bridge.md)
- [Filter](docs/filter.md)
- [Vendored FOLD](docs/fold.md)

Extensions live in [`extensions/`](extensions/), outside the core:

- [Circuit](extensions/circuit/README.md): parts, nets, connectors and routing on a pattern

Use `npm test` to compile the CoffeeScript sources and run the test suite.
