# Cuts

`src/cuts.coffee` stores architectural cut subtypes on edges whose
`edges_assignment` value is `C`.

## Cut Types

```coffeescript
CUT_TYPES = [
  'major'
  'minor'
  'seam'
  'dart'
  'auxetic'
  'vent'
  'tab'
]
```

## Module Surface

- `CUT_TYPES`
- `isValidCutType(type)`
- `getCutType(file, i)`
- `setCutType(file, i, type)`
- `cutsOfType(file, type)`
- `majorCuts(file)`
- `minorCuts(file)`
- `seamCuts(file)`
- `dartCuts(file)`
- `auxeticCuts(file)`
- `ventCuts(file)`
- `tabCuts(file)`
- `validate(file)`
- `stripSubtypes(file)`

## Behavior

- `getCutType` reads `fkld:edges_cutType[i]` and returns `null` when the edge
  has no recorded subtype.
- `setCutType` only accepts a `C`-assigned edge and pads the subtype array
  with `null` to keep alignment with `edges_vertices`.
- `validate` checks that recorded subtypes are known and only appear on
  `C`-assigned edges.
- `stripSubtypes` removes the FKLD subtype array while leaving the FOLD
  `edges_assignment` values intact.

## Example

```coffeescript
file =
  edges_vertices: [[0,1]]
  edges_assignment: ['C']

FKLD.cuts.setCutType file, 0, 'major'
# file['fkld:edges_cutType'] == ['major']
```

