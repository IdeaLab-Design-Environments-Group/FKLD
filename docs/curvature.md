# Curvature

`src/curvature.coffee` stores discrete curvature metadata per vertex.

## Classes And Strategies

- Curvature classes: `positive`, `negative`, `flat`, `boundary`
- Relief strategies: `molecule`, `cut`, `hybrid`, `none`

## Module Surface

- `CURVATURE_CLASSES`
- `RELIEF_STRATEGIES`
- `DEFAULT_FLAT_EPSILON`
- `FIELDS`
- `isValidClass(cls)`
- `isValidStrategy(strategy)`
- `classifyByDefect(defect, eps)`
- `getVertex(file, i)`
- `setVertex(file, i, params)`
- `verticesByClass(file, cls)`
- `positiveVertices(file)`
- `negativeVertices(file)`
- `flatVertices(file)`
- `boundaryVertices(file)`
- `verticesByStrategy(file, strategy)`
- `validate(file)`
- `stripCurvature(file)`

## Behavior

- `classifyByDefect` maps signed defect to `positive`, `negative`, or `flat`.
- `boundary` is recorded explicitly rather than inferred from defect.
- `validate` checks enum membership, numeric defect values, and consistency
  between recorded class and defect when both are present.

