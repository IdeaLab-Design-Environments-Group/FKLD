###
FKLD Step 2 — edge cut subtypes.

FOLD has a single edge assignment `"C"` for any kirigami cut. Architectural
kirigami needs to distinguish *why* an edge is cut, because different cut
subtypes have different fabrication, structural, and design implications:

  major       — vertex hole at positive Gaussian curvature; opens as the
                molecules tuck (the apex hole of a pyramid net is the canonical
                case)
  minor       — molecule dart-mouth slit; lets the trapezoid molecule fold
                flat without buckling at the outer chord
  seam        — layout split required to unfold a doubly-curved surface to a
                single flat sheet; carries an assembly tab on each side
  dart        — wedge removed at a *negative* Gaussian curvature vertex; the
                kirigami alternative to Demaine/Tachi's tuck proxy
  auxetic     — cut placed for mechanical (Poisson-ratio / lattice-hinge)
                reasons, not geometric curvature relief
  vent        — performance opening (ventilation, daylighting, drainage,
                light filtering). Geometry-neutral; performance-driven
  tab         — slit that leaves a flap (glue tab, alignment lug); the cut
                creates a deployable feature rather than removing material
  perforation — discontinuous / dashed cut (intentional weakness line,
                tearable separation, sub-critical pre-shear)

A subtype is stored on every edge whose `edges_assignment` is `"C"`. Edges with
any other assignment must have `null` in `fkld:edges_cutType` — enforcing this
parallel-array discipline is what `validate` checks.
###

spec = require './spec'

cuts = exports

###
The complete set of cut subtypes recognised by FKLD v0.1.0. New subtypes can
be added in future spec revisions, so consumers should treat an unknown string
as "future / custom" rather than crashing.
###
cuts.CUT_TYPES = [
  'major'
  'minor'
  'seam'
  'dart'
  'auxetic'
  'vent'
  'tab'
  'perforation'
]

cuts.isValidCutType = (type) ->
  type in cuts.CUT_TYPES

###
Returns the cut subtype assigned to edge `i`, or `null` if the edge is not
"C"-assigned, the edge is "C" but no subtype was recorded, or the array does
not exist. Callers can distinguish "no subtype recorded" from "edge isn't a
cut" by checking edges_assignment[i] themselves.
###
cuts.getCutType = (file, i) ->
  return null unless file?
  arr = file['fkld:edges_cutType']
  return null unless arr?
  value = arr[i]
  return null if not value? or value is null
  value

###
Record `type` as the cut subtype for edge `i`. Creates the parallel array
on demand and grows it to length `edges_vertices.length`, filling absent
entries with `null` so the array remains aligned with the other edge arrays.

Throws if the edge's assignment is not "C", because cut subtypes only apply to
cut edges by definition.
###
cuts.setCutType = (file, i, type) ->
  throw new Error 'cuts.setCutType requires a file object' unless file?
  unless cuts.isValidCutType type
    throw new Error "Unknown cut type: #{type}. Valid: #{cuts.CUT_TYPES.join ', '}"
  assignments = file.edges_assignment ? []
  unless assignments[i] is 'C'
    throw new Error "Cannot set cut type on edge #{i}: edges_assignment[#{i}] is #{assignments[i]}, expected 'C'"
  arr = file['fkld:edges_cutType'] ?= []
  numEdges = file.edges_vertices?.length ? (i + 1)
  arr[j] ?= null for j in [0...Math.max(numEdges, i + 1)]
  arr[i] = type
  file

###
Filter helpers, parallel to FOLD's filter.mountainEdges / filter.valleyEdges
naming. Each returns the indices of all "C" edges whose subtype matches.
###
cuts.cutsOfType = (file, type) ->
  return [] unless file? and file['fkld:edges_cutType']?
  arr = file['fkld:edges_cutType']
  i for v, i in arr when v is type

cuts.majorCuts       = (file) -> cuts.cutsOfType file, 'major'
cuts.minorCuts       = (file) -> cuts.cutsOfType file, 'minor'
cuts.seamCuts        = (file) -> cuts.cutsOfType file, 'seam'
cuts.dartCuts        = (file) -> cuts.cutsOfType file, 'dart'
cuts.auxeticCuts     = (file) -> cuts.cutsOfType file, 'auxetic'
cuts.ventCuts        = (file) -> cuts.cutsOfType file, 'vent'
cuts.tabCuts         = (file) -> cuts.cutsOfType file, 'tab'
cuts.perforationCuts = (file) -> cuts.cutsOfType file, 'perforation'

###
Validate the cut-type parallel array against edges_assignment. Returns an
array of human-readable problem strings; an empty array means valid. Used by
the round-trip and import paths so malformed files surface clear errors
instead of confusing downstream geometry bugs.
###
cuts.validate = (file) ->
  problems = []
  arr = file?['fkld:edges_cutType']
  return problems unless arr?
  assignments = file.edges_assignment ? []
  for value, i in arr
    continue if value is null or not value?
    unless cuts.isValidCutType value
      problems.push "edge #{i}: unknown cut type \"#{value}\""
      continue
    unless assignments[i] is 'C'
      problems.push "edge #{i}: has cut type \"#{value}\" but edges_assignment[#{i}] is \"#{assignments[i] ? 'undefined'}\" (expected \"C\")"
  problems

###
Drop the cut-type array from `file` and downgrade subtype-bearing cuts back
to FOLD's plain "C" assignment. Mirrors FOLD's `filter.splitCuts` philosophy:
a path for handing FKLD files to tools that only understand FOLD. Returns
`file` so calls can be chained.
###
cuts.stripSubtypes = (file) ->
  delete file['fkld:edges_cutType'] if file?
  file
