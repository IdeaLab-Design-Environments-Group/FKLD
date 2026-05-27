###
FKLD Step 3 — per-edge molecule metadata.

Stores Tachi's tucking-molecule parameters [T, Lecture slide 16] for every
edge that participates in a molecule. AKDE's current uniform-pyramid model
collapses all of these to scalar inputs (one θ, one w for the whole pyramid).
The generalised per-edge form lets arbitrary triangulated meshes carry the
θ(i,j) and w(i,j) that come out of Tachi's two-step linear solve, so the
inverse process (PLAN.md Step 26 / AtoK Step 26) has somewhere to put its
results.

Four parallel arrays, one entry per edge, aligned with `edges_vertices`:

  fkld:edges_moleculeTheta    θ(i,j) — molecule opening angle (rad)
  fkld:edges_moleculeWidth    w(i,j) — molecule width (frame_unit, typically mm)
  fkld:edges_moleculeDepth    tuck depth behind the face (frame_unit)
  fkld:edges_dihedralTarget   target γ(i,j) when fully folded (rad)

Edges with no molecule (boundary, plain crease, cut) carry `null` so the
parallel-array invariant holds. The validator enforces:

  −π < θ < π                  Tachi Eq (3) — molecule is not degenerate
  w ≥ 0                       Tachi Eq (4) — width is non-negative
  depth ≥ 0                   geometric — tuck can't be "inside out"
  theta set ⇒ width set       both halves of (θ, w) come from the same solve
###

molecules = exports

###
Bounds enforced by `validate`. Exposed so callers can use the same tolerances
when generating molecule values (e.g. clamping a numerical solver's output to
strict `|θ| < π`).
###
molecules.MAX_THETA  = Math.PI - 1e-6   # |θ| < π (strict, with eps margin)
molecules.MIN_WIDTH  = 0                # w ≥ 0
molecules.MIN_DEPTH  = 0                # depth ≥ 0

###
Parallel-array key names so callers (and other FKLD modules) can iterate them
without hand-writing the strings — typo-resistant the same way `spec.KEYS` is.
###
molecules.FIELDS =
  theta:          'fkld:edges_moleculeTheta'
  width:          'fkld:edges_moleculeWidth'
  depth:          'fkld:edges_moleculeDepth'
  dihedralTarget: 'fkld:edges_dihedralTarget'

###
Read the four molecule parameters for edge `i`. Returns `null` when the edge
has no molecule recorded (theta or width unset). Returns an object with the
four fields otherwise — depth and dihedralTarget may still be null
individually, because they're optional refinements of the base (θ, w) record.
###
molecules.getMolecule = (file, i) ->
  return null unless file?
  theta = file[molecules.FIELDS.theta]?[i]
  width = file[molecules.FIELDS.width]?[i]
  return null unless theta? and theta isnt null
  return null unless width? and width isnt null
  theta:          theta
  width:          width
  depth:          file[molecules.FIELDS.depth]?[i] ? null
  dihedralTarget: file[molecules.FIELDS.dihedralTarget]?[i] ? null

###
Set molecule parameters on edge `i`. Creates the parallel arrays on demand
and pads them with `null` up to the file's edge count (or `i+1` if the file
has no `edges_vertices` yet — e.g. when building a new file incrementally).
Mutates `file` in place and returns it.

`params` may include any of: theta, width, depth, dihedralTarget. Unspecified
fields are stored as `null` so the parallel arrays stay aligned.
###
molecules.setMolecule = (file, i, params) ->
  throw new Error 'molecules.setMolecule requires a file object' unless file?
  unless params? and typeof params is 'object'
    throw new Error "molecules.setMolecule requires a params object on edge #{i}"
  numEdges = file.edges_vertices?.length ? (i + 1)
  desiredLen = Math.max numEdges, i + 1
  for key, field of molecules.FIELDS
    file[field] ?= []
    arr = file[field]
    arr[j] ?= null for j in [0...desiredLen]
    arr[i] = if params[key]? then params[key] else null
  file

###
Clear molecule parameters on edge `i` — set all four fields to `null`. Used
when an edge changes role (molecule edge becomes boundary, etc.).
###
molecules.clearMolecule = (file, i) ->
  molecules.setMolecule file, i,
    theta: null
    width: null
    depth: null
    dihedralTarget: null

###
Indices of edges that have a complete molecule record (theta + width both
non-null). Mirrors FOLD's `filter.mountainEdges` / `filter.valleyEdges`
naming so the two modules feel uniform to consumers.
###
molecules.moleculeEdges = (file) ->
  return [] unless file?
  thetas = file[molecules.FIELDS.theta]
  widths = file[molecules.FIELDS.width]
  return [] unless thetas? and widths?
  i for theta, i in thetas \
    when theta? and theta isnt null \
     and widths[i]? and widths[i] isnt null

###
Validate the molecule parallel arrays against the constraints in the module
docstring. Returns an array of problem strings; an empty array means valid.
Aimed at "useful diagnostics" — collect every problem in one pass rather
than throwing on the first violation, so the architect can fix them as a set.
###
molecules.validate = (file) ->
  problems = []
  return problems unless file?
  thetas = file[molecules.FIELDS.theta]
  widths = file[molecules.FIELDS.width]
  depths = file[molecules.FIELDS.depth]
  # If nothing is set, there's nothing to validate.
  return problems unless thetas? or widths? or depths?

  numEdges = file.edges_vertices?.length ?
    Math.max (thetas?.length ? 0), (widths?.length ? 0), (depths?.length ? 0)

  for i in [0...numEdges]
    theta = thetas?[i]
    width = widths?[i]
    depth = depths?[i]
    hasTheta = theta? and theta isnt null
    hasWidth = width? and width isnt null
    if hasTheta and not hasWidth
      problems.push "edge #{i}: moleculeTheta set but moleculeWidth missing"
    if hasWidth and not hasTheta
      problems.push "edge #{i}: moleculeWidth set but moleculeTheta missing"
    if hasTheta
      if typeof theta isnt 'number' or not isFinite(theta)
        problems.push "edge #{i}: moleculeTheta is not a finite number"
      else if Math.abs(theta) >= Math.PI
        problems.push "edge #{i}: moleculeTheta = #{theta} violates -π < θ < π (Tachi Eq 3)"
    if hasWidth
      if typeof width isnt 'number' or not isFinite(width)
        problems.push "edge #{i}: moleculeWidth is not a finite number"
      else if width < molecules.MIN_WIDTH
        problems.push "edge #{i}: moleculeWidth = #{width} violates w ≥ 0 (Tachi Eq 4)"
    if depth? and depth isnt null
      if typeof depth isnt 'number' or not isFinite(depth)
        problems.push "edge #{i}: moleculeDepth is not a finite number"
      else if depth < molecules.MIN_DEPTH
        problems.push "edge #{i}: moleculeDepth = #{depth} must be ≥ 0"

  problems

###
Remove all molecule parallel arrays from `file`. Parallel to
`cuts.stripSubtypes`: the "downgrade to plain FOLD" path for handing files
to tools that don't understand FKLD extensions.
###
molecules.stripMolecules = (file) ->
  return file unless file?
  delete file[field] for own _key, field of molecules.FIELDS
  file
