# Specification

FKLD uses the `fkld:` namespace for all extension keys. The namespace is
defined in `src/spec.coffee`, and the version shipped in this repo is `0.1.0`.

## Registry

| Key | Scope | Type | Meaning |
|---|---|---|---|
| `fkld:meta_architecture` | file | object | Top-level architectural context for the project. |
| `fkld:meta_fkldSpec` | file | string | FKLD spec version recorded on the file. |
| `fkld:edges_cutType` | edges | string|null | Cut subtype for `C`-assigned edges. |
| `fkld:edges_moleculeTheta` | edges | number|null | Molecule opening angle in radians. |
| `fkld:edges_moleculeWidth` | edges | number|null | Molecule width in frame units. |
| `fkld:edges_moleculeDepth` | edges | number|null | Molecule tuck depth in frame units. |
| `fkld:edges_dihedralTarget` | edges | number|null | Target dihedral angle in radians. |
| `fkld:vertices_curvatureClass` | vertices | string | Curvature class: `positive`, `negative`, `flat`, or `boundary`. |
| `fkld:vertices_angleDefect` | vertices | number | Signed angle defect in radians. |
| `fkld:vertices_reliefStrategy` | vertices | string | Relief strategy: `molecule`, `cut`, `hybrid`, or `none`. |
| `fkld:faces_materialId` | faces | string | Material identifier for the face. |
| `fkld:faces_thickness` | faces | number | Face thickness in frame units. |
| `fkld:faces_structuralRole` | faces | string | Structural role: `skin`, `rib`, `reinforcement`, or `sacrificial`. |
| `fkld:faces_panelId` | faces | string | Fabrication panel or sheet grouping. |

## Module Surface

- `VERSION`
- `NAMESPACE`
- `KEYS`
- `isNamespacedKey(key)`
- `isFkld(file)`
- `fkldKeys(file)`
- `lookupKey(key)`
- `stamp(file)`
- `getStampedVersion(file)`

## Behavior

- `isFkld(file)` returns `true` when any key starts with `fkld:`.
- `fkldKeys(file)` returns only the namespaced keys present on the object.
- `lookupKey(key)` returns the registry entry or `undefined`.
- `stamp(file)` writes `fkld:meta_fkldSpec = '0.1.0'`.
- `getStampedVersion(file)` reads the stamped version back or returns `null`.

