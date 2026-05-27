# Architecture

`src/architecture.coffee` stores file-level project metadata under
`fkld:meta_architecture`.

## Module Surface

- `KEY`
- `TARGET_USES`
- `BUILD_METHODS`
- `isValidTargetUse(use)`
- `isValidBuildMethod(method)`
- `get(file)`
- `set(file, meta)`
- `addMaterial(file, materialDef)`
- `getMaterial(file, materialId)`
- `materials(file)`
- `validate(file)`
- `strip(file)`

## Supported Values

- Target use: `roof`, `facade`, `pavilion`, `partition`, `canopy`, `furniture`
- Build method: `laser`, `cnc`, `waterjet`, `cricut`, `manual`

## Behavior

- `get` returns the metadata block or `null`.
- `set` validates `targetUse` and `buildMethod` before writing.
- `addMaterial` appends to `materialLibrary` and rejects duplicate ids.
- `validate` checks project metadata shape, numeric ranges, and duplicate
  material ids.
- `strip` removes the `fkld:meta_architecture` block.

