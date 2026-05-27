FKLD = require '..'
{cuts, filter} = FKLD

# Helper to build a small mesh-shaped fixture with edges of every assignment.
fixture = ->
  edges_vertices: [[0,1],[1,2],[2,3],[3,4],[4,5],[5,0]]
  edges_assignment: ['M', 'V', 'C', 'B', 'C', 'C']
  'fkld:edges_cutType': [null, null, 'major', null, 'minor', 'seam']

describe 'FKLD cuts — CUT_TYPES enum', ->
  test 'exposes the eight general-kirigami subtypes', ->
    expect(cuts.CUT_TYPES).toEqual [
      'major', 'minor', 'seam', 'dart', 'auxetic', 'vent', 'tab', 'perforation'
    ]

  test 'isValidCutType accepts every enum member', ->
    for t in cuts.CUT_TYPES
      expect(cuts.isValidCutType t).toBe true
    return

  test 'isValidCutType rejects unknown strings', ->
    expect(cuts.isValidCutType 'lollipop').toBe false
    expect(cuts.isValidCutType '').toBe false
    expect(cuts.isValidCutType null).toBe false

  undefined

describe 'FKLD cuts — getCutType', ->
  f = fixture()

  test 'returns the recorded subtype for "C" edges with subtypes', ->
    expect(cuts.getCutType f, 2).toBe 'major'
    expect(cuts.getCutType f, 4).toBe 'minor'
    expect(cuts.getCutType f, 5).toBe 'seam'

  test 'returns null for non-"C" edges', ->
    expect(cuts.getCutType f, 0).toBe null   # 'M' edge
    expect(cuts.getCutType f, 3).toBe null   # 'B' edge

  test 'returns null when file or array is absent', ->
    expect(cuts.getCutType null, 0).toBe null
    expect(cuts.getCutType {}, 0).toBe null

  undefined

describe 'FKLD cuts — setCutType', ->
  test 'records subtype on a "C" edge', ->
    f =
      edges_vertices: [[0,1],[1,2]]
      edges_assignment: ['C', 'M']
    cuts.setCutType f, 0, 'major'
    expect(f['fkld:edges_cutType'][0]).toBe 'major'
    expect(f['fkld:edges_cutType'][1]).toBe null   # padded with null

  test 'throws on a non-"C" edge', ->
    f =
      edges_vertices: [[0,1]]
      edges_assignment: ['M']
    expect(-> cuts.setCutType f, 0, 'major').toThrow /expected 'C'/

  test 'throws on an unknown cut type', ->
    f =
      edges_vertices: [[0,1]]
      edges_assignment: ['C']
    expect(-> cuts.setCutType f, 0, 'lollipop').toThrow /Unknown cut type/

  undefined

describe 'FKLD cuts — filter helpers complement FOLD filter.cutEdges', ->
  f = fixture()

  test 'FOLD filter.cutEdges returns every "C" edge', ->
    expect(filter.cutEdges f).toEqual [2, 4, 5]

  test 'FKLD cuts.majorCuts returns only major-typed "C" edges', ->
    expect(cuts.majorCuts f).toEqual [2]
    expect(cuts.minorCuts f).toEqual [4]
    expect(cuts.seamCuts f).toEqual  [5]
    expect(cuts.dartCuts f).toEqual  []
    expect(cuts.auxeticCuts f).toEqual []
    expect(cuts.ventCuts f).toEqual []
    expect(cuts.tabCuts f).toEqual  []
    expect(cuts.perforationCuts f).toEqual []

  test 'cutsOfType handles missing array gracefully', ->
    expect(cuts.cutsOfType {}, 'major').toEqual []

  undefined

describe 'FKLD cuts — validate', ->
  test 'reports no problems on a well-formed file', ->
    expect(cuts.validate fixture()).toEqual []

  test 'flags a subtype on a non-"C" edge', ->
    bad =
      edges_vertices: [[0,1]]
      edges_assignment: ['M']
      'fkld:edges_cutType': ['major']
    problems = cuts.validate bad
    expect(problems.length).toBe 1
    expect(problems[0]).toMatch /edge 0:/
    expect(problems[0]).toMatch /major/

  test 'flags an unknown cut type', ->
    bad =
      edges_vertices: [[0,1]]
      edges_assignment: ['C']
      'fkld:edges_cutType': ['lollipop']
    problems = cuts.validate bad
    expect(problems.length).toBe 1
    expect(problems[0]).toMatch /unknown cut type/

  test 'reports no problems on a file with no FKLD subtypes', ->
    expect(cuts.validate
      edges_vertices: [[0,1]]
      edges_assignment: ['C']
    ).toEqual []

  undefined

describe 'FKLD cuts — stripSubtypes', ->
  test 'removes the parallel array without touching "C" assignments', ->
    f = fixture()
    cuts.stripSubtypes f
    expect(f['fkld:edges_cutType']).toBeUndefined()
    # The "C" edges are still there in FOLD layer.
    expect(filter.cutEdges f).toEqual [2, 4, 5]

  undefined
