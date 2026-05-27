###
FKLD Step 10 — unified edge filtering: FOLD's filter + FKLD subtype filters.

FOLD's `filter.coffee` (vendored in `src/fold/filter.coffee`) provides edge
filters by assignment letter:

  filter.mountainEdges(f)   → all 'M' edges
  filter.valleyEdges(f)     → all 'V' edges
  filter.cutEdges(f)        → all 'C' edges
  filter.boundaryEdges(f)   → all 'B' edges
  filter.flatEdges(f)       → all 'F' edges
  filter.unassignedEdges(f) → all 'U' edges
  filter.joinEdges(f)       → all 'J' edges

…plus generic remapping / transform / removal utilities for the parallel-array
discipline. This module re-exports all of those unchanged AND adds FKLD-aware
filters that refine `cutEdges` by architectural subtype (major/minor/seam/
dart/auxetic/vent/tab) and provide diagnostics for files that came from
FOLD-only tools (no `fkld:edges_cutType` to refine the cut intent).

Consumers should reach this module via `FKLD.filter` from the package barrel;
the vendored FOLD filter is still individually reachable as
`require './fold/filter'` for callers who explicitly want the unextended
upstream surface.
###

filter = exports

foldFilter = require './fold/filter'
cuts       = require './cuts'

###
Re-export every FOLD filter function verbatim so existing FOLD code can
target `FKLD.filter` as a drop-in replacement. The for-of preserves
function identity (no wrapping) so equality checks and stack traces match
upstream FOLD.
###
for own key, fn of foldFilter
  filter[key] = fn

###
FKLD-specific cut subtype filters. Each returns the indices of edges that
are BOTH 'C'-assigned in `edges_assignment` AND have the matching subtype
in `fkld:edges_cutType`. The names mirror FOLD's `*Edges` suffix so the
two layers feel uniform to consumers.
###
filter.majorCutEdges   = (file) -> cuts.majorCuts   file
filter.minorCutEdges   = (file) -> cuts.minorCuts   file
filter.seamCutEdges    = (file) -> cuts.seamCuts    file
filter.dartCutEdges    = (file) -> cuts.dartCuts    file
filter.auxeticCutEdges = (file) -> cuts.auxeticCuts file
filter.ventCutEdges    = (file) -> cuts.ventCuts    file
filter.tabCutEdges     = (file) -> cuts.tabCuts     file

###
Generic-by-subtype variant. Useful when iterating over `cuts.CUT_TYPES`.
###
filter.cutsOfType = (file, type) -> cuts.cutsOfType file, type

###
Diagnostic: edges assigned 'C' that have NO `fkld:edges_cutType` recorded.
These are the cuts that came in from a FOLD-only tool, or that the designer
hasn't yet classified architecturally. Downstream pipelines should treat
them either as a soft warning (assume 'minor') or hard error (require the
user to classify), depending on the architectural rigour the workflow needs.
###
filter.untypedCuts = (file) ->
  return [] unless file?
  cs = foldFilter.cutEdges file
  subs = file['fkld:edges_cutType']
  return cs unless subs?
  i for i in cs when not subs[i]?

###
Histogram of cut subtypes present on the file. Returns an object whose keys
are the subtype strings and values are the counts:

  filter.cutHistogram(file)  →  { major: 4, minor: 8, seam: 2 }

Untyped 'C' edges (no `fkld:edges_cutType` value) are NOT counted — use
`filter.untypedCuts` for those.
###
filter.cutHistogram = (file) ->
  hist = {}
  return hist unless file?['fkld:edges_cutType']?
  for v in file['fkld:edges_cutType']
    if v? and v isnt null
      hist[v] = (hist[v] ? 0) + 1
  hist

###
Count of edges whose assignment is `assignment`. Convenience for the
common "how many cuts are in this file?" question.
###
filter.countByAssignment = (file, assignment) ->
  return 0 unless file?.edges_assignment?
  n = 0
  for a in file.edges_assignment when a is assignment
    n += 1
  n
