# Bridge

`src/bridge.coffee` is the adapter between FKLD files and AKDE-style
FoldNet objects.

## Module Surface

- `foldNetToFkld(net, state, options)`
- `fkldToFoldNet(file, options)`

## FoldNet To FKLD

`foldNetToFkld` accepts a runtime mesh object with:

- `vertices`
- `faces`
- `edges`

It writes standard FOLD arrays and can attach FKLD extension arrays from the
optional `state` object.

## FKLD To FoldNet

`fkldToFoldNet` converts a FKLD file back into AKDE-style shapes:

- vertices become `{x, y, z}` objects
- faces become triangle index triples
- edges become `{a, b, assignment, rest, faces, cutType?}`
- FKLD extension arrays are returned inside `fkldState`

## Notes

- The bridge is the only module that knows AKDE's runtime shape.
- Non-triangular faces are skipped unless `options.triangulate` is enabled.
- The reverse conversion does not reconstruct AKDE-specific extras.

