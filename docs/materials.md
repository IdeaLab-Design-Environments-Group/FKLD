# Materials

`src/materials.coffee` stores face-level material and structural metadata.

## Structural Roles

- `skin`
- `rib`
- `reinforcement`
- `sacrificial`

## Module Surface

- `STRUCTURAL_ROLES`
- `FIELDS`
- `isValidRole(role)`
- `getFaceMaterial(file, i)`
- `setFaceMaterial(file, i, params)`
- `facesByMaterial(file, materialId)`
- `facesByRole(file, role)`
- `facesByPanel(file, panelId)`
- `facesByPanelMap(file)`
- `validate(file)`
- `stripMaterials(file)`

## Behavior

- `setFaceMaterial` pads all four parallel arrays with `null` so they stay aligned.
- `facesByPanelMap` returns a `Map` of panel id to face indices.
- `validate` checks `materialId` type, positive `thickness`, known `structuralRole`,
  and string `panelId` values.

