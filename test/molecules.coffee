FKLD = require '..'
{molecules} = FKLD

describe 'FKLD molecules — FIELDS + bounds', ->
  test 'FIELDS maps each logical name to its fkld:edges_ key', ->
    expect(molecules.FIELDS.theta).toBe 'fkld:edges_moleculeTheta'
    expect(molecules.FIELDS.width).toBe 'fkld:edges_moleculeWidth'
    expect(molecules.FIELDS.depth).toBe 'fkld:edges_moleculeDepth'
    expect(molecules.FIELDS.dihedralTarget).toBe 'fkld:edges_dihedralTarget'

  test 'MAX_THETA strictly below π (Tachi Eq 3)', ->
    expect(molecules.MAX_THETA).toBeLessThan Math.PI

  test 'MIN_WIDTH = 0 (Tachi Eq 4)', ->
    expect(molecules.MIN_WIDTH).toBe 0

  undefined

describe 'FKLD molecules — setMolecule / getMolecule round trip', ->
  test 'set then get returns the same values', ->
    f =
      edges_vertices: [[0,1],[1,2]]
      edges_assignment: ['M','V']
    molecules.setMolecule f, 0, theta: 0.5, width: 12.0, depth: 3.0, dihedralTarget: Math.PI/2
    g = molecules.getMolecule f, 0
    expect(g.theta).toBe 0.5
    expect(g.width).toBe 12.0
    expect(g.depth).toBe 3.0
    expect(g.dihedralTarget).toBe Math.PI / 2

  test 'setting only theta+width leaves depth and dihedralTarget null', ->
    f =
      edges_vertices: [[0,1]]
      edges_assignment: ['M']
    molecules.setMolecule f, 0, theta: 0.3, width: 5.0
    g = molecules.getMolecule f, 0
    expect(g.theta).toBe 0.3
    expect(g.width).toBe 5.0
    expect(g.depth).toBe null
    expect(g.dihedralTarget).toBe null

  test 'getMolecule returns null when theta or width is missing', ->
    expect(molecules.getMolecule null, 0).toBe null
    expect(molecules.getMolecule {}, 0).toBe null
    # width unset
    f = {edges_vertices: [[0,1]], 'fkld:edges_moleculeTheta': [0.5]}
    expect(molecules.getMolecule f, 0).toBe null

  test 'setMolecule pads parallel arrays with null up to edge count', ->
    f =
      edges_vertices: [[0,1],[1,2],[2,3]]
      edges_assignment: ['M','V','B']
    molecules.setMolecule f, 0, theta: 0.5, width: 10
    # All four FKLD arrays should have length 3, with null at positions 1, 2.
    for _key, field of molecules.FIELDS
      expect(f[field].length).toBe 3
      expect(f[field][1]).toBe null
      expect(f[field][2]).toBe null
    return

  test 'setMolecule throws on missing params object', ->
    f = {edges_vertices: [[0,1]]}
    expect(-> molecules.setMolecule f, 0, null).toThrow /params/

  undefined

describe 'FKLD molecules — clearMolecule', ->
  test 'wipes all four fields back to null', ->
    f =
      edges_vertices: [[0,1]]
      edges_assignment: ['M']
    molecules.setMolecule f, 0, theta: 0.5, width: 10, depth: 2, dihedralTarget: 1.0
    molecules.clearMolecule f, 0
    expect(molecules.getMolecule f, 0).toBe null

  undefined

describe 'FKLD molecules — moleculeEdges filter', ->
  test 'returns indices of edges with theta+width both set', ->
    f =
      edges_vertices: [[0,1],[1,2],[2,3],[3,0]]
      edges_assignment: ['M','V','B','C']
    molecules.setMolecule f, 0, theta: 0.3, width: 5
    molecules.setMolecule f, 1, theta: 0.4, width: 6
    # Edges 2 and 3 have no molecule recorded.
    expect(molecules.moleculeEdges f).toEqual [0, 1]

  test 'returns [] when no FKLD arrays present', ->
    expect(molecules.moleculeEdges {}).toEqual []
    expect(molecules.moleculeEdges null).toEqual []

  undefined

describe 'FKLD molecules — validate', ->
  test 'happy path: well-formed file produces no problems', ->
    f =
      edges_vertices: [[0,1],[1,2]]
      edges_assignment: ['M','V']
    molecules.setMolecule f, 0, theta: 0.5, width: 10, depth: 3
    molecules.setMolecule f, 1, theta: -0.5, width: 8
    expect(molecules.validate f).toEqual []

  test 'flags θ ≥ π (Tachi Eq 3 violation)', ->
    f =
      edges_vertices: [[0,1]]
      edges_assignment: ['M']
      'fkld:edges_moleculeTheta': [Math.PI]
      'fkld:edges_moleculeWidth': [5.0]
    problems = molecules.validate f
    expect(problems.length).toBe 1
    expect(problems[0]).toMatch /Eq 3/

  test 'flags θ ≤ -π', ->
    f =
      edges_vertices: [[0,1]]
      edges_assignment: ['M']
      'fkld:edges_moleculeTheta': [-Math.PI]
      'fkld:edges_moleculeWidth': [5.0]
    problems = molecules.validate f
    expect(problems[0]).toMatch /Eq 3/

  test 'flags w < 0 (Tachi Eq 4 violation)', ->
    f =
      edges_vertices: [[0,1]]
      edges_assignment: ['M']
      'fkld:edges_moleculeTheta': [0.3]
      'fkld:edges_moleculeWidth': [-1.0]
    problems = molecules.validate f
    expect(problems[0]).toMatch /Eq 4/

  test 'flags theta-set-but-width-missing inconsistency', ->
    f =
      edges_vertices: [[0,1]]
      edges_assignment: ['M']
      'fkld:edges_moleculeTheta': [0.3]
    problems = molecules.validate f
    expect(problems[0]).toMatch /moleculeWidth missing/

  test 'flags negative depth', ->
    f =
      edges_vertices: [[0,1]]
      edges_assignment: ['M']
      'fkld:edges_moleculeTheta': [0.3]
      'fkld:edges_moleculeWidth': [5.0]
      'fkld:edges_moleculeDepth': [-0.1]
    problems = molecules.validate f
    expect(problems[0]).toMatch /must be ≥ 0/

  test 'flags NaN theta as non-finite', ->
    f =
      edges_vertices: [[0,1]]
      edges_assignment: ['M']
      'fkld:edges_moleculeTheta': [NaN]
      'fkld:edges_moleculeWidth': [5.0]
    problems = molecules.validate f
    expect(problems[0]).toMatch /not a finite number/

  test 'returns [] when no FKLD molecule arrays are present', ->
    expect(molecules.validate {
      edges_vertices: [[0,1]]
      edges_assignment: ['M']
    }).toEqual []

  undefined

describe 'FKLD molecules — stripMolecules', ->
  test 'removes all four parallel arrays', ->
    f =
      edges_vertices: [[0,1]]
      edges_assignment: ['M']
    molecules.setMolecule f, 0, theta: 0.5, width: 10, depth: 3, dihedralTarget: 1.0
    molecules.stripMolecules f
    for _key, field of molecules.FIELDS
      expect(f[field]).toBeUndefined()
    return

  undefined
