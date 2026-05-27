# Filter

`src/filter.coffee` re-exports the vendored FOLD filter API and adds FKLD
cut-subtype helpers.

## Module Surface

- All functions from `src/fold/filter.coffee`
- `majorCutEdges(file)`
- `minorCutEdges(file)`
- `seamCutEdges(file)`
- `dartCutEdges(file)`
- `auxeticCutEdges(file)`
- `ventCutEdges(file)`
- `tabCutEdges(file)`
- `cutsOfType(file, type)`
- `untypedCuts(file)`
- `cutHistogram(file)`
- `countByAssignment(file, assignment)`

## Behavior

- The FKLD-specific helpers refine FOLD's `cutEdges` result by subtype.
- `untypedCuts` returns `C` edges without a recorded FKLD subtype.
- `cutHistogram` counts only typed FKLD cut subtypes.
- `countByAssignment` is a convenience wrapper for FOLD-style edge counts.

