###
FKLD — per-edge actuation metadata.

Most modern kirigami self-actuates: a stimulus (heat, moisture, light,
enzyme, magnet, electric field, pneumatic pressure) drives the cuts to
open and the folds to close. Different edges in the same pattern can
respond to different stimuli, so the actuation belongs *per edge*, not
just in the universal kirigami metadata block.

Two parallel arrays, one entry per edge, aligned with `edges_vertices`:

  fkld:edges_actuationType   string | null
                              from kirigami.ACTUATIONS — which stimulus
                              drives this edge to fold/open
  fkld:edges_actuationParam  number | null
                              threshold parameter relevant to the stimulus
                              (e.g. fold-onset temperature in °C for
                              'thermal', enzyme concentration for
                              'enzymatic', moisture % for 'hygroscopic')

The semantic meaning of `actuationParam` depends on the actuation type
and is intentionally not constrained by the schema — different actuators
need different units. Common pairs:

  thermal      → °C
  hygroscopic  → % relative humidity
  pressure     → kPa
  magnetic     → Tesla
  light        → mW/cm² or nm wavelength
  chemical     → pH or molarity

Edges that are passive (driven by neighbouring actuated edges, or
hand-folded) carry `null` so the parallel-array invariant holds.
###

actuation = exports

kirigami = require './kirigami'

actuation.FIELDS =
  type:  'fkld:edges_actuationType'
  param: 'fkld:edges_actuationParam'

###
Validity helpers — delegate to kirigami.ACTUATIONS so there's a single
source of truth for the actuation enum across the library.
###
actuation.isValidType = (t) -> kirigami.isValidActuation t

###
Read the actuation record for edge `i`. Returns `null` when no actuation
is recorded (passive edge) or `{type, param}` otherwise.
###
actuation.getActuation = (file, i) ->
  return null unless file?
  type = file[actuation.FIELDS.type]?[i]
  return null unless type? and type isnt null
  type:  type
  param: file[actuation.FIELDS.param]?[i] ? null

###
Set actuation on edge `i`. Validates the type against the universal
ACTUATIONS enum up front.
###
actuation.setActuation = (file, i, params) ->
  throw new Error 'actuation.setActuation requires a file object' unless file?
  unless params? and typeof params is 'object'
    throw new Error "actuation.setActuation requires a params object on edge #{i}"
  if params.type? and not actuation.isValidType(params.type)
    throw new Error "Unknown actuation type: \"#{params.type}\". Valid: #{kirigami.ACTUATIONS.join ', '}"

  numEdges = file.edges_vertices?.length ? (i + 1)
  desiredLen = Math.max numEdges, i + 1
  for key, field of actuation.FIELDS
    file[field] ?= []
    arr = file[field]
    arr[j] ?= null for j in [0...desiredLen]
    arr[i] = if params[key]? then params[key] else null
  file

###
Edges with a recorded actuation type — the "active" edges that drive
folding when the stimulus is applied.
###
actuation.actuatedEdges = (file) ->
  return [] unless file?
  arr = file[actuation.FIELDS.type]
  return [] unless arr?
  i for v, i in arr when v? and v isnt null

###
Edges driven by a specific stimulus. Useful when one pattern combines
multiple actuation mechanisms (e.g. thermal hinges + magnetic latches).
###
actuation.edgesByType = (file, type) ->
  return [] unless file?
  arr = file[actuation.FIELDS.type]
  return [] unless arr?
  i for v, i in arr when v is type

###
Validate the actuation arrays. Returns array of problem strings.
###
actuation.validate = (file) ->
  problems = []
  return problems unless file?
  types  = file[actuation.FIELDS.type]
  params = file[actuation.FIELDS.param]
  return problems unless types? or params?

  numEdges = file.edges_vertices?.length ?
    Math.max (types?.length ? 0), (params?.length ? 0)

  for i in [0...numEdges]
    t = types?[i]
    p = params?[i]
    if t? and t isnt null and not actuation.isValidType(t)
      problems.push "edge #{i}: unknown actuationType \"#{t}\""
    if p? and p isnt null
      if typeof p isnt 'number' or not isFinite(p)
        problems.push "edge #{i}: actuationParam is not a finite number"

  problems

actuation.stripActuation = (file) ->
  return file unless file?
  delete file[field] for own _key, field of actuation.FIELDS
  file
