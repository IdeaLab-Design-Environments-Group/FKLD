FKLD = require '..'
{actuation, kirigami} = FKLD

describe 'FKLD actuation — FIELDS + enum delegation', ->
  test 'FIELDS map carries the parallel-array keys', ->
    expect(actuation.FIELDS.type).toBe 'fkld:edges_actuationType'
    expect(actuation.FIELDS.param).toBe 'fkld:edges_actuationParam'

  test 'isValidType delegates to kirigami.ACTUATIONS', ->
    for t in kirigami.ACTUATIONS
      expect(actuation.isValidType t).toBe true
    expect(actuation.isValidType 'wishful').toBe false
    return

  undefined

describe 'FKLD actuation — set / get', ->
  test 'set then get returns recorded values', ->
    f = edges_vertices: [[0,1]]
    actuation.setActuation f, 0, type: 'thermal', param: 30
    a = actuation.getActuation f, 0
    expect(a.type).toBe 'thermal'
    expect(a.param).toBe 30

  test 'get returns null when no actuation recorded', ->
    expect(actuation.getActuation {}, 0).toBe null
    f = edges_vertices: [[0,1]]
    expect(actuation.getActuation f, 0).toBe null

  test 'setActuation pads parallel arrays to edge count', ->
    f = edges_vertices: [[0,1],[1,2],[2,0]]
    actuation.setActuation f, 0, type: 'thermal', param: 30
    expect(f[actuation.FIELDS.type].length).toBe 3
    expect(f[actuation.FIELDS.type][1]).toBe null
    expect(f[actuation.FIELDS.type][2]).toBe null

  test 'setActuation rejects unknown type', ->
    f = edges_vertices: [[0,1]]
    expect(-> actuation.setActuation f, 0, type: 'wishful').toThrow /actuation type/

  undefined

describe 'FKLD actuation — filter helpers', ->
  build = ->
    f = edges_vertices: [[0,1],[1,2],[2,3],[3,0]]
    actuation.setActuation f, 0, type: 'thermal',   param: 30
    actuation.setActuation f, 1, type: 'magnetic',  param: 0.5
    actuation.setActuation f, 2, type: 'thermal',   param: 30
    # edge 3 left passive (no actuation)
    f

  test 'actuatedEdges returns edges with non-null type', ->
    f = build()
    expect(actuation.actuatedEdges f).toEqual [0, 1, 2]

  test 'edgesByType returns only matching stimulus', ->
    f = build()
    expect(actuation.edgesByType(f, 'thermal')).toEqual  [0, 2]
    expect(actuation.edgesByType(f, 'magnetic')).toEqual [1]
    expect(actuation.edgesByType(f, 'enzymatic')).toEqual []

  test 'helpers safe on empty file', ->
    expect(actuation.actuatedEdges {}).toEqual []
    expect(actuation.edgesByType   {}, 'thermal').toEqual []

  undefined

describe 'FKLD actuation — validate', ->
  test 'happy path', ->
    f = edges_vertices: [[0,1]]
    actuation.setActuation f, 0, type: 'thermal', param: 30
    expect(actuation.validate f).toEqual []

  test 'flags unknown actuation type', ->
    f =
      edges_vertices: [[0,1]]
      'fkld:edges_actuationType': ['wishful']
    expect(actuation.validate(f)[0]).toMatch /unknown actuationType/

  test 'flags non-finite param', ->
    f =
      edges_vertices: [[0,1]]
      'fkld:edges_actuationParam': [NaN]
    expect(actuation.validate(f)[0]).toMatch /finite number/

  test 'no problems on empty file', ->
    expect(actuation.validate {}).toEqual []

  undefined

describe 'FKLD actuation — stripActuation', ->
  test 'removes both parallel arrays', ->
    f = edges_vertices: [[0,1]]
    actuation.setActuation f, 0, type: 'thermal', param: 30
    actuation.stripActuation f
    for _key, field of actuation.FIELDS
      expect(f[field]).toBeUndefined()
    return

  undefined
