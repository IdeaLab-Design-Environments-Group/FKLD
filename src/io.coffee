###
FKLD Step 8 — file I/O for .fkld and .fold files.

Parses, serializes, reads, and writes FKLD files. An FKLD file is JSON, so
parsing is just JSON.parse plus optional FKLD-aware validation. The library
accepts both plain FOLD files (no fkld: keys) and FKLD files; the only
external difference is the .fkld extension convention — FOLD-aware tools
that ignore unknown keys can consume either.

  parse(jsonString [, options])           — string → file object
  serialize(file [, options])             — file object → string
  readFile(path [, options])              — Node fs path → file object
  writeFile(file, path [, options])       — file object → Node fs path
  empty([options])                        — construct an empty FKLD skeleton
  validate(file)                          — full multi-layer validation
  isFkld(file)                            — re-export of spec.isFkld

Options:
  validate: true | false   — run validate() during parse, throwing on errors
  stamp:    true | false   — stamp fkld:meta_fkldSpec during serialize
  pretty:   true | false   — JSON.stringify(..., null, 2) during serialize
  creator:  string         — file_creator string for empty()
###

io = exports

spec         = require './spec'
schema       = require './types'
cuts         = require './cuts'
molecules    = require './molecules'
curvature    = require './curvature'
materials    = require './materials'
kirigami     = require './kirigami'
actuation    = require './actuation'
architecture = require './architecture'

###
Parse a JSON string into a FKLD file object. Throws on JSON parse failure or
if the result is not a plain object. If options.validate is true, also runs
io.validate and throws if any problems are found.
###
io.parse = (jsonString, options = {}) ->
  unless typeof jsonString is 'string'
    throw new Error 'io.parse requires a JSON string'
  file = JSON.parse jsonString
  unless file? and typeof file is 'object' and not Array.isArray(file)
    throw new Error 'io.parse: JSON did not yield a plain object'
  if options.validate
    problems = io.validate file
    if problems.length > 0
      throw new Error "FKLD validation failed:\n  " + problems.join '\n  '
  file

###
Serialize a FKLD file object to a JSON string. By default stamps the FKLD
spec version and pretty-prints with 2-space indentation, so that diffs
between consecutive saves are line-by-line readable.
###
io.serialize = (file, options = {}) ->
  unless file? and typeof file is 'object'
    throw new Error 'io.serialize requires a file object'
  stampIt = options.stamp ? true
  pretty  = options.pretty ? true
  spec.stamp file if stampIt
  if pretty
    JSON.stringify file, null, 2
  else
    JSON.stringify file

###
Read a .fkld / .fold file from the filesystem (Node only).
###
io.readFile = (path, options = {}) ->
  fs = require 'fs'
  contents = fs.readFileSync path, 'utf8'
  io.parse contents, options

###
Write a FKLD file object to the filesystem (Node only). Returns the path
written to, for fluent call chaining.
###
io.writeFile = (file, path, options = {}) ->
  fs = require 'fs'
  fs.writeFileSync path, io.serialize(file, options)
  path

###
Construct an empty FKLD file with sensible defaults — the JSON skeleton a
new design starts from. Stamps the FKLD version so consumers can tell what
spec it was written against.
###
io.empty = (options = {}) ->
  file =
    file_spec: 1
    file_creator:    options.creator    ? 'FKLD'
    frame_classes:   [options.frameClass ? 'creasePattern']
    frame_unit:      options.unit       ? 'mm'
    vertices_coords: []
    edges_vertices:  []
    edges_assignment: []
    faces_vertices:  []
  spec.stamp file
  file

###
Full validation pipeline:
  1. structural — parallel-array length consistency
  2. schema     — type-level checks (types.validateAll)
  3. semantic   — every per-module validator (cuts / molecules / curvature /
                  materials / architecture)
Returns array of problem strings; empty means valid.
###
io.validate = (file) ->
  return ['file is null/undefined'] unless file?
  return ['file is not an object']  unless typeof file is 'object'
  return ['file is an array, expected object'] if Array.isArray file

  problems = []

  # 1. Structural: parallel arrays must be no longer than their dim's count.
  numV = file.vertices_coords?.length
  numE = file.edges_vertices?.length
  numF = file.faces_vertices?.length

  for own key of file when spec.isNamespacedKey key
    s = schema.getSchema key
    continue unless s?.shape is 'array'
    arr = file[key]
    continue unless Array.isArray arr
    expected = switch s.dim
      when 'vertices' then numV
      when 'edges'    then numE
      when 'faces'    then numF
      else null
    if expected? and arr.length > expected
      problems.push "#{key}: length #{arr.length} > #{s.dim} count #{expected}"

  # 2. Schema-level validation (types).
  problems = problems.concat schema.validateAll(file)

  # 3. Per-module semantic validation.
  problems = problems.concat cuts.validate(file)
  problems = problems.concat molecules.validate(file)
  problems = problems.concat curvature.validate(file)
  problems = problems.concat materials.validate(file)
  problems = problems.concat actuation.validate(file)
  problems = problems.concat kirigami.validate(file)
  problems = problems.concat architecture.validate(file)

  problems

###
Re-export of spec.isFkld so consumers only need to import io.
###
io.isFkld = spec.isFkld
