###
FKLD circuit extension (optional, not part of the core).

Stores the electronics that sit on a pattern in one file-level block,
`fkld:meta_circuit`. The core neither loads nor requires this module, and files
with the block stay valid FOLD. See README.md for the fields.
###

circuit = exports

circuit.KEY = 'fkld:meta_circuit'
circuit.VERSION = '0.1.0'

isObject = (v) -> v? and typeof v is 'object' and not Array.isArray v
isName   = (v) -> typeof v is 'string' and v isnt ''
isNumber = (v) -> typeof v is 'number' and isFinite v
isIndex  = (v, count) -> Number.isInteger(v) and v >= 0 and (not count? or v < count)

circuit.empty = ->
  circuitSpec: circuit.VERSION
  parts: []
  nets: []
  pads: []
  connectors: []

circuit.get = (file) ->
  file?[circuit.KEY] ? null

###
Set the block on `file`. Throws if it is not valid for the file's geometry.
###
circuit.set = (file, block) ->
  throw new Error 'circuit.set requires a file object' unless isObject file
  problems = problemsOf file, block
  throw new Error "Invalid circuit:\n  #{problems.join '\n  '}" if problems.length > 0
  file[circuit.KEY] = block
  file

circuit.strip = (file) ->
  delete file[circuit.KEY] if file?
  file

###
Returns an array of problem strings; empty means valid. A file without the
block is valid.
###
circuit.validate = (file) ->
  return [] unless file?[circuit.KEY]?
  problemsOf file, file[circuit.KEY]

problemsOf = (file, block) ->
  return ['meta_circuit must be an object'] unless isObject block
  problems = []
  say = (at, what) -> problems.push "meta_circuit.#{at}: #{what}"

  unless typeof block.circuitSpec is 'string'
    say 'circuitSpec', 'must be a version string'
  else if block.circuitSpec.split('.')[...2].join('.') isnt circuit.VERSION.split('.')[...2].join('.')
    say 'circuitSpec', "is #{block.circuitSpec}, this reader knows #{circuit.VERSION}"

  each = (key, check) ->
    items = block[key]
    return say key, 'must be a list' unless Array.isArray items
    for item, i in items
      if isObject item then check item, "#{key}[#{i}]" else say "#{key}[#{i}]", 'must be an object'
    return
  unique = (seen, value, at) ->
    say at, "\"#{value}\" is used twice" if seen.has value
    seen.add value

  numFaces = file.faces_vertices?.length ? 0
  numEdges = file.edges_vertices?.length ? 0

  parts = new Set
  each 'parts', ({id, footprint, face, pos, rot}, at) ->
    if isName id then unique parts, id, "#{at}.id" else say "#{at}.id", 'must be a name'
    say "#{at}.footprint", 'must be a name' unless isName footprint
    say "#{at}.face", "must be a face index below #{numFaces}" unless isIndex face, numFaces
    say "#{at}.pos", 'must be 2 numbers' unless Array.isArray(pos) and pos.length is 2 and pos.every isNumber
    say "#{at}.rot", 'must be a number' unless isNumber rot

  nets = new Set
  each 'nets', ({name, color}, at) ->
    if isName name then unique nets, name, "#{at}.name" else say "#{at}.name", 'must be a name'
    say "#{at}.color", 'must be text' if color? and typeof color isnt 'string'

  wired = new Set
  each 'pads', ({part, pad, net}, at) ->
    say "#{at}.part", "no part is called \"#{part}\"" unless parts.has part
    say "#{at}.net", "no net is called \"#{net}\"" unless nets.has net
    return say "#{at}.pad", 'must be a name' unless isName pad
    key = JSON.stringify [part, pad]
    say at, "pad #{pad} of #{part} is listed twice" if wired.has key
    wired.add key

  joined = new Set
  each 'connectors', ({edge, pins}, at) ->
    if isIndex edge, numEdges
      unique joined, edge, "#{at}.edge"
    else
      say "#{at}.edge", "must be an edge index below #{numEdges}"
    say "#{at}.pins", 'must be a whole number from 1' unless Number.isInteger(pins) and pins >= 1

  if block.params?
    if isObject block.params
      say "params.#{key}", 'must be a number' for own key, value of block.params when not isNumber value
    else
      say 'params', 'must be an object'

  if block.routing?
    if isObject block.routing
      say 'routing.router', 'must be a name' unless isName block.routing.router
      say 'routing.result', 'must be an object' unless isObject block.routing.result
    else
      say 'routing', 'must be an object'

  problems
