###
FKLD Step 7 — programmatic schema for every fkld: key.

CoffeeScript has no compile-time type system. This module plays that role
at runtime: every FKLD key has a schema entry describing the expected value
shape, allowable range, and per-element constraints. The validator modules
(cuts, molecules, curvature, materials, architecture) handle the
semantic-level checks; this module handles the *type-level* discipline —
"is this an array of strings drawn from a fixed enum?" — uniformly across
every key, so adding a new key requires only a SCHEMA entry, not a new
hand-written type-check routine.

Each schema entry:
  dim         'file' | 'frame' | 'vertices' | 'edges' | 'faces'
  shape       'scalar' | 'array' | 'object'
  elementType for arrays: 'number' | 'string' | 'enum'
              for scalars: 'number' | 'string' | 'enum'
              for objects: omitted (use a module-level validator instead)
  nullable    arrays: whether individual entries may be null
              scalars: whether the whole value may be null
  enum        for 'enum' elementType: list of valid string values
  numberRange for 'number' elementType: { min?, max?, strict? }
              strict means use < / > instead of ≤ / ≥
###

types = exports

spec = require './spec'

types.SCHEMA =
  'fkld:meta_fkldSpec':
    dim: 'file', shape: 'scalar', elementType: 'string', nullable: false

  'fkld:meta_kirigami':
    dim: 'file', shape: 'object', nullable: false
    # Object internals validated by kirigami.validate

  'fkld:meta_architecture':
    dim: 'file', shape: 'object', nullable: false
    # Object internals validated by architecture.validate

  'fkld:edges_cutType':
    dim: 'edges', shape: 'array', elementType: 'enum', nullable: true
    enum: ['major', 'minor', 'seam', 'dart', 'auxetic', 'vent', 'tab', 'perforation']

  'fkld:edges_actuationType':
    dim: 'edges', shape: 'array', elementType: 'enum', nullable: true
    enum: ['manual', 'thermal', 'hygroscopic', 'magnetic', 'electrical', 'pneumatic', 'enzymatic', 'light', 'chemical', 'pressure', 'self']

  'fkld:edges_actuationParam':
    dim: 'edges', shape: 'array', elementType: 'number', nullable: true

  'fkld:edges_moleculeTheta':
    dim: 'edges', shape: 'array', elementType: 'number', nullable: true
    numberRange: { min: -Math.PI, max: Math.PI, strict: true }

  'fkld:edges_moleculeWidth':
    dim: 'edges', shape: 'array', elementType: 'number', nullable: true
    numberRange: { min: 0 }

  'fkld:edges_moleculeDepth':
    dim: 'edges', shape: 'array', elementType: 'number', nullable: true
    numberRange: { min: 0 }

  'fkld:edges_dihedralTarget':
    dim: 'edges', shape: 'array', elementType: 'number', nullable: true

  'fkld:vertices_curvatureClass':
    dim: 'vertices', shape: 'array', elementType: 'enum', nullable: true
    enum: ['positive', 'negative', 'flat', 'boundary']

  'fkld:vertices_angleDefect':
    dim: 'vertices', shape: 'array', elementType: 'number', nullable: true

  'fkld:vertices_reliefStrategy':
    dim: 'vertices', shape: 'array', elementType: 'enum', nullable: true
    enum: ['molecule', 'cut', 'hybrid', 'none']

  'fkld:faces_materialId':
    dim: 'faces', shape: 'array', elementType: 'string', nullable: true

  'fkld:faces_thickness':
    dim: 'faces', shape: 'array', elementType: 'number', nullable: true
    numberRange: { min: 0, strict: true }

  'fkld:faces_structuralRole':
    dim: 'faces', shape: 'array', elementType: 'enum', nullable: true
    enum: ['skin', 'rib', 'reinforcement', 'sacrificial']

  'fkld:faces_panelId':
    dim: 'faces', shape: 'array', elementType: 'string', nullable: true

###
Type-check a single value against the element-level schema. Returns null if
ok, or a problem-string explaining the violation. Used by validateKey for
both array elements and scalar values.
###
checkElement = (value, schema, position) ->
  if value is null or value is undefined
    if schema.nullable
      return null
    else
      return "#{position}: null/undefined but key is non-nullable"

  switch schema.elementType
    when 'number'
      unless typeof value is 'number' and isFinite(value)
        return "#{position}: expected finite number, got #{typeof value}"
      if schema.numberRange?
        {min, max, strict} = schema.numberRange
        if min?
          if strict
            if value <= min
              return "#{position}: value #{value} ≤ min #{min} (strict bound)"
          else
            if value < min
              return "#{position}: value #{value} < min #{min}"
        if max?
          if strict
            if value >= max
              return "#{position}: value #{value} ≥ max #{max} (strict bound)"
          else
            if value > max
              return "#{position}: value #{value} > max #{max}"
    when 'string'
      unless typeof value is 'string'
        return "#{position}: expected string, got #{typeof value}"
    when 'enum'
      unless value in schema.enum
        return "#{position}: \"#{value}\" not in [#{schema.enum.join ', '}]"

  null

###
Validate a single FKLD key on a file. Returns array of problem strings.
Unknown keys produce one problem ("not in schema"). Absent keys produce no
problems (every fkld: key is optional).
###
types.validateKey = (file, key) ->
  problems = []
  schema = types.SCHEMA[key]
  unless schema?
    problems.push "#{key}: unknown FKLD key (not in schema)"
    return problems

  value = file[key]
  return problems unless value?

  switch schema.shape
    when 'scalar'
      p = checkElement value, schema, key
      problems.push p if p?
    when 'array'
      unless Array.isArray value
        problems.push "#{key}: expected array, got #{typeof value}"
      else
        for el, i in value
          p = checkElement el, schema, "#{key}[#{i}]"
          problems.push p if p?
    when 'object'
      unless typeof value is 'object' and not Array.isArray(value) and value isnt null
        problems.push "#{key}: expected object, got #{typeof value}"

  problems

###
Validate every FKLD key on a file. Returns array of problem strings; empty
means every schema-level constraint is satisfied. Semantic constraints
(e.g. Tachi's vector closure equation) are checked by the per-module
validators, not this one.
###
types.validateAll = (file) ->
  problems = []
  return problems unless file? and typeof file is 'object'
  for own key of file when spec.isNamespacedKey key
    problems = problems.concat types.validateKey(file, key)
  problems

###
Look up a schema entry by key. Returns undefined for unknown keys.
###
types.getSchema = (key) -> types.SCHEMA[key]

###
Every FKLD key known to the schema, in registration order.
###
types.knownKeys = -> (key for own key of types.SCHEMA)
