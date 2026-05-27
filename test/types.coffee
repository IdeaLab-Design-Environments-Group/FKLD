FKLD = require '..'
{types} = FKLD

describe 'FKLD types — SCHEMA registry', ->
  test 'every schema entry has dim and shape', ->
    for own _key, entry of types.SCHEMA
      expect(typeof entry.dim).toBe 'string'
      expect(typeof entry.shape).toBe 'string'
    return

  test 'every enum-typed entry carries an enum array', ->
    for own key, entry of types.SCHEMA when entry.elementType is 'enum'
      expect(Array.isArray entry.enum).toBe true
      expect(entry.enum.length).toBeGreaterThan 0
    return

  test 'getSchema returns the entry for a known key', ->
    e = types.getSchema 'fkld:edges_cutType'
    expect(e?).toBe true
    expect(e.shape).toBe 'array'
    expect(e.elementType).toBe 'enum'

  test 'getSchema returns undefined for an unknown key', ->
    expect(types.getSchema 'fkld:does_not_exist').toBeUndefined()

  test 'knownKeys returns every registered key', ->
    keys = types.knownKeys()
    expect(keys).toContain 'fkld:edges_cutType'
    expect(keys).toContain 'fkld:vertices_curvatureClass'
    expect(keys).toContain 'fkld:faces_materialId'

  undefined

describe 'FKLD types — validateKey', ->
  test 'returns no problems on a valid enum array', ->
    f = 'fkld:edges_cutType': ['major', null, 'minor']
    expect(types.validateKey f, 'fkld:edges_cutType').toEqual []

  test 'flags a string not in the enum', ->
    f = 'fkld:edges_cutType': ['major', 'lollipop']
    problems = types.validateKey f, 'fkld:edges_cutType'
    expect(problems[0]).toMatch /not in/

  test 'flags a number out of range (strict bound)', ->
    f = 'fkld:edges_moleculeTheta': [Math.PI]   # exactly π, strict bound
    problems = types.validateKey f, 'fkld:edges_moleculeTheta'
    expect(problems[0]).toMatch /strict bound/

  test 'allows a number at the inclusive boundary', ->
    f = 'fkld:edges_moleculeWidth': [0]         # min=0, non-strict
    expect(types.validateKey f, 'fkld:edges_moleculeWidth').toEqual []

  test 'flags non-finite numbers', ->
    f = 'fkld:edges_moleculeTheta': [NaN]
    problems = types.validateKey f, 'fkld:edges_moleculeTheta'
    expect(problems[0]).toMatch /finite number/

  test 'flags non-array value where array expected', ->
    f = 'fkld:edges_cutType': 'major'
    problems = types.validateKey f, 'fkld:edges_cutType'
    expect(problems[0]).toMatch /expected array/

  test 'flags unknown key', ->
    problems = types.validateKey {}, 'fkld:made_up_key'
    expect(problems[0]).toMatch /unknown FKLD key/

  test 'allows null entries when nullable', ->
    f = 'fkld:edges_cutType': [null, null, 'major']
    expect(types.validateKey f, 'fkld:edges_cutType').toEqual []

  undefined

describe 'FKLD types — validateAll', ->
  test 'returns no problems on a well-typed file', ->
    f =
      'fkld:edges_cutType': ['major', 'minor']
      'fkld:edges_moleculeTheta': [0.5, -0.3]
      'fkld:edges_moleculeWidth': [10.0, 8.0]
    expect(types.validateAll f).toEqual []

  test 'aggregates problems across multiple keys', ->
    f =
      'fkld:edges_cutType': ['lollipop']
      'fkld:edges_moleculeTheta': [NaN]
    problems = types.validateAll f
    expect(problems.length).toBeGreaterThanOrEqual 2

  test 'ignores non-FKLD keys', ->
    f =
      vertices_coords: [[0,0,0]]
      edges_assignment: ['M']
    expect(types.validateAll f).toEqual []

  test 'safe on null/undefined input', ->
    expect(types.validateAll null).toEqual []
    expect(types.validateAll undefined).toEqual []

  undefined
