# Molecules

`src/molecules.coffee` stores per-edge molecule metadata for edges that are
part of a Tachi-style tucking molecule.

## Fields

- `fkld:edges_moleculeTheta`
- `fkld:edges_moleculeWidth`
- `fkld:edges_moleculeDepth`
- `fkld:edges_dihedralTarget`

## Module Surface

- `MAX_THETA`
- `MIN_WIDTH`
- `MIN_DEPTH`
- `FIELDS`
- `getMolecule(file, i)`
- `setMolecule(file, i, params)`
- `clearMolecule(file, i)`
- `moleculeEdges(file)`
- `validate(file)`
- `stripMolecules(file)`

## Behavior

- `theta` and `width` are the required pair.
- `depth` and `dihedralTarget` are optional refinements.
- Missing molecule data is represented with `null` so the arrays stay aligned.
- `validate` enforces `-π < theta < π`, `width >= 0`, and `depth >= 0`.
- `clearMolecule` writes `null` across all four fields for the target edge.

## Example

```coffeescript
file =
  edges_vertices: [[0,1]]
  edges_assignment: ['M']

FKLD.molecules.setMolecule file, 0,
  theta: 0.5
  width: 10
  depth: 2
  dihedralTarget: Math.PI / 2
```

