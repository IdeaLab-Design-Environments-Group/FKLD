###
FKLD Step 4 — vertex curvature classification.

For every vertex, record the discrete Gaussian curvature class, the signed
angle defect G_v = 2π − Σθ_face, and the relief strategy the designer chose.
This is the key divergence from origami: origami forces every interior vertex
to use a tucking molecule, because cuts are forbidden. Kirigami can choose
between molecule (tuck), cut (remove material), or hybrid (both) [LS §3.1].

Negative-curvature vertices are where this matters most: origami needs
Demaine/Tachi's tuck-proxy / waffle construction [DT §3] to absorb the
excess angle. Kirigami just cuts a dart there.

  fkld:vertices_curvatureClass    'positive' | 'negative' | 'flat' | 'boundary'
  fkld:vertices_angleDefect       G_v in radians, signed
  fkld:vertices_reliefStrategy    'molecule' | 'cut' | 'hybrid' | 'none'

`positive` (G_v > 0) means the surface caps inward at this vertex (mountain
of curvature); the molecules around it tuck. `negative` (G_v < 0) is a saddle
vertex; a kirigami dart absorbs the angle excess. `flat` (|G_v| < eps) needs
no relief. `boundary` vertices are on the surface boundary — their angle
sum is intrinsically less than 2π so the defect-sign rule doesn't apply and
the class must be set explicitly.
###

curvature = exports

curvature.CURVATURE_CLASSES = ['positive', 'negative', 'flat', 'boundary']
curvature.RELIEF_STRATEGIES = ['molecule', 'cut', 'hybrid', 'none']

###
Tolerance for the flat classification: |G_v| ≤ eps counts as flat. Default
of 1e-6 rad ≈ 5.7e-5°, well below any architectural mesh's discretisation
noise.
###
curvature.DEFAULT_FLAT_EPSILON = 1e-6

curvature.FIELDS =
  class:          'fkld:vertices_curvatureClass'
  defect:         'fkld:vertices_angleDefect'
  reliefStrategy: 'fkld:vertices_reliefStrategy'

curvature.isValidClass    = (cls) -> cls in curvature.CURVATURE_CLASSES
curvature.isValidStrategy = (s)   -> s in curvature.RELIEF_STRATEGIES

###
Classify an interior vertex by its angle defect G_v.

  G_v >  eps   →  'positive'
  G_v < -eps   →  'negative'
  |G_v| ≤ eps  →  'flat'

Boundary vertices are *not* inferred by this function — their angle sum is
intrinsically less than 2π by topology, so the defect sign is meaningless.
Pass `'boundary'` explicitly to `setVertex` for boundary vertices.
###
curvature.classifyByDefect = (defect, eps = curvature.DEFAULT_FLAT_EPSILON) ->
  return 'flat' unless typeof defect is 'number' and isFinite(defect)
  if defect > eps
    'positive'
  else if defect < -eps
    'negative'
  else
    'flat'

###
Read the three curvature fields for vertex `i`. Returns an object with all
three fields, individually nullable. Unlike `molecules.getMolecule`, this
always returns an object even if all fields are null — every vertex has *a*
curvature classification semantically, even if the file hasn't recorded it.
###
curvature.getVertex = (file, i) ->
  return null unless file?
  class:          file[curvature.FIELDS.class]?[i]          ? null
  defect:         file[curvature.FIELDS.defect]?[i]         ? null
  reliefStrategy: file[curvature.FIELDS.reliefStrategy]?[i] ? null

###
Set curvature fields on vertex `i`. Validates the class and strategy strings
against the registered enums up front so a typo fails loud at the call site,
not deep inside a later analysis.
###
curvature.setVertex = (file, i, params) ->
  throw new Error 'curvature.setVertex requires a file object' unless file?
  unless params? and typeof params is 'object'
    throw new Error "curvature.setVertex requires a params object on vertex #{i}"
  if params.class? and not curvature.isValidClass(params.class)
    throw new Error "Unknown curvature class: \"#{params.class}\". Valid: #{curvature.CURVATURE_CLASSES.join ', '}"
  if params.reliefStrategy? and not curvature.isValidStrategy(params.reliefStrategy)
    throw new Error "Unknown relief strategy: \"#{params.reliefStrategy}\". Valid: #{curvature.RELIEF_STRATEGIES.join ', '}"

  numV = file.vertices_coords?.length ? (i + 1)
  desiredLen = Math.max numV, i + 1
  for key, field of curvature.FIELDS
    file[field] ?= []
    arr = file[field]
    arr[j] ?= null for j in [0...desiredLen]
    arr[i] = if params[key]? then params[key] else null
  file

###
Indices of every vertex with the given class. Mirrors the
`molecules.moleculeEdges` / `cuts.majorCuts` filter style.
###
curvature.verticesByClass = (file, cls) ->
  return [] unless file?
  arr = file[curvature.FIELDS.class]
  return [] unless arr?
  i for v, i in arr when v is cls

curvature.positiveVertices = (file) -> curvature.verticesByClass file, 'positive'
curvature.negativeVertices = (file) -> curvature.verticesByClass file, 'negative'
curvature.flatVertices     = (file) -> curvature.verticesByClass file, 'flat'
curvature.boundaryVertices = (file) -> curvature.verticesByClass file, 'boundary'

###
Indices of every vertex using the given relief strategy.
###
curvature.verticesByStrategy = (file, strategy) ->
  return [] unless file?
  arr = file[curvature.FIELDS.reliefStrategy]
  return [] unless arr?
  i for v, i in arr when v is strategy

###
Validate the three curvature arrays. Returns an array of problem strings;
empty means valid. Checks:
  - class strings are in CURVATURE_CLASSES
  - relief strings are in RELIEF_STRATEGIES
  - angleDefect is a finite number
  - (sign-consistency warning) the class matches classifyByDefect(defect)
    for non-boundary vertices when both class and defect are recorded
###
curvature.validate = (file) ->
  problems = []
  return problems unless file?
  classes    = file[curvature.FIELDS.class]
  defects    = file[curvature.FIELDS.defect]
  strategies = file[curvature.FIELDS.reliefStrategy]
  return problems unless classes? or defects? or strategies?

  numV = file.vertices_coords?.length ?
    Math.max (classes?.length ? 0), (defects?.length ? 0), (strategies?.length ? 0)

  for i in [0...numV]
    cls = classes?[i]
    def = defects?[i]
    rel = strategies?[i]
    if cls? and cls isnt null and not curvature.isValidClass(cls)
      problems.push "vertex #{i}: unknown curvatureClass \"#{cls}\""
    if def? and def isnt null
      if typeof def isnt 'number' or not isFinite(def)
        problems.push "vertex #{i}: angleDefect is not a finite number"
    if rel? and rel isnt null and not curvature.isValidStrategy(rel)
      problems.push "vertex #{i}: unknown reliefStrategy \"#{rel}\""
    # Sign consistency: when both class and defect are set, the class should
    # agree with classifyByDefect — except for 'boundary' (defect doesn't
    # encode boundary status) and 'flat' (small nonzero defects allowed).
    if cls? and def? and typeof def is 'number' and isFinite(def) \
       and cls isnt 'boundary' and cls isnt 'flat'
      expected = curvature.classifyByDefect def
      if expected isnt cls
        problems.push "vertex #{i}: curvatureClass \"#{cls}\" inconsistent with angleDefect=#{def} (defect suggests \"#{expected}\")"

  problems

###
Drop all curvature arrays — the "downgrade to plain FOLD" path.
###
curvature.stripCurvature = (file) ->
  return file unless file?
  delete file[field] for own _key, field of curvature.FIELDS
  file
