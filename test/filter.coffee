FKLD = require '..'
{filter, cuts} = FKLD

# A mesh fixture that exercises every edge subtype.
fixture = ->
  edges_vertices:   [[0,1],[1,2],[2,3],[3,4],[4,5],[5,6],[6,0],[0,2],[1,3],[3,5]]
  edges_assignment: ['M',  'V',  'C',  'C',  'C',  'C',  'B',  'F',  'U',  'C']
  'fkld:edges_cutType': [
    null, null, 'major', 'minor', 'seam', 'dart', null, null, null, null
    # Note: edge 9 is 'C' but has no subtype recorded — an untyped cut.
  ]

describe 'FKLD filter — vendored FOLD filters are re-exported intact', ->
  test 'mountainEdges / valleyEdges / boundaryEdges / flatEdges work', ->
    f = fixture()
    expect(filter.mountainEdges f).toEqual [0]
    expect(filter.valleyEdges f).toEqual [1]
    expect(filter.boundaryEdges f).toEqual [6]
    expect(filter.flatEdges f).toEqual [7]

  test 'cutEdges returns every "C" edge regardless of subtype', ->
    f = fixture()
    expect(filter.cutEdges f).toEqual [2, 3, 4, 5, 9]

  test 'unassignedEdges returns "U" edges', ->
    f = fixture()
    expect(filter.unassignedEdges f).toEqual [8]

  test 'keysStartingWith / keysEndingWith / numType are reachable', ->
    expect(typeof filter.keysStartingWith).toBe 'function'
    expect(typeof filter.keysEndingWith).toBe 'function'
    expect(typeof filter.numType).toBe 'function'

  undefined

describe 'FKLD filter — cut-subtype filters', ->
  test 'majorCutEdges / minorCutEdges / seamCutEdges / dartCutEdges', ->
    f = fixture()
    expect(filter.majorCutEdges f).toEqual [2]
    expect(filter.minorCutEdges f).toEqual [3]
    expect(filter.seamCutEdges  f).toEqual [4]
    expect(filter.dartCutEdges  f).toEqual [5]

  test 'auxeticCutEdges / ventCutEdges / tabCutEdges return [] when absent', ->
    f = fixture()
    expect(filter.auxeticCutEdges f).toEqual []
    expect(filter.ventCutEdges    f).toEqual []
    expect(filter.tabCutEdges     f).toEqual []

  test 'cutsOfType delegates to cuts.cutsOfType', ->
    f = fixture()
    expect(filter.cutsOfType(f, 'major')).toEqual [2]
    expect(filter.cutsOfType(f, 'lollipop')).toEqual []

  undefined

describe 'FKLD filter — untypedCuts diagnostic', ->
  test 'reports "C" edges that have no fkld subtype', ->
    f = fixture()
    expect(filter.untypedCuts f).toEqual [9]

  test 'returns all "C" edges when no subtype array exists', ->
    f =
      edges_vertices: [[0,1],[1,2],[2,0]]
      edges_assignment: ['C', 'M', 'C']
    expect(filter.untypedCuts f).toEqual [0, 2]

  test 'returns [] on a file with no cuts at all', ->
    f =
      edges_vertices: [[0,1]]
      edges_assignment: ['M']
    expect(filter.untypedCuts f).toEqual []

  undefined

describe 'FKLD filter — cutHistogram', ->
  test 'tabulates subtype counts', ->
    f = fixture()
    h = filter.cutHistogram f
    expect(h.major).toBe 1
    expect(h.minor).toBe 1
    expect(h.seam).toBe 1
    expect(h.dart).toBe 1
    expect(h.auxetic).toBeUndefined()

  test 'returns empty object when no subtypes recorded', ->
    expect(filter.cutHistogram {}).toEqual {}
    expect(filter.cutHistogram null).toEqual {}

  undefined

describe 'FKLD filter — countByAssignment', ->
  test 'counts edges with each assignment letter', ->
    f = fixture()
    expect(filter.countByAssignment(f, 'M')).toBe 1
    expect(filter.countByAssignment(f, 'C')).toBe 5
    expect(filter.countByAssignment(f, 'B')).toBe 1
    expect(filter.countByAssignment(f, 'U')).toBe 1

  test 'returns 0 for absent assignment array', ->
    expect(filter.countByAssignment({}, 'C')).toBe 0

  undefined
