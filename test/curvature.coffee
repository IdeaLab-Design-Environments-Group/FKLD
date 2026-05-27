FKLD = require '..'
{curvature} = FKLD

describe 'FKLD curvature — enums + tolerance', ->
  test 'CURVATURE_CLASSES contains exactly the four labels', ->
    expect(curvature.CURVATURE_CLASSES).toEqual ['positive','negative','flat','boundary']

  test 'RELIEF_STRATEGIES contains exactly the four labels', ->
    expect(curvature.RELIEF_STRATEGIES).toEqual ['molecule','cut','hybrid','none']

  test 'DEFAULT_FLAT_EPSILON is a small positive number', ->
    expect(curvature.DEFAULT_FLAT_EPSILON).toBeGreaterThan 0
    expect(curvature.DEFAULT_FLAT_EPSILON).toBeLessThan 1e-3

  test 'isValidClass / isValidStrategy', ->
    expect(curvature.isValidClass 'positive').toBe true
    expect(curvature.isValidClass 'sideways').toBe false
    expect(curvature.isValidStrategy 'cut').toBe true
    expect(curvature.isValidStrategy 'wishful').toBe false

  undefined

describe 'FKLD curvature — classifyByDefect', ->
  test 'positive defect → "positive"', ->
    expect(curvature.classifyByDefect 0.1).toBe 'positive'

  test 'negative defect → "negative"', ->
    expect(curvature.classifyByDefect -0.1).toBe 'negative'

  test 'tiny defect (below epsilon) → "flat"', ->
    expect(curvature.classifyByDefect 0).toBe 'flat'
    expect(curvature.classifyByDefect 1e-9).toBe 'flat'
    expect(curvature.classifyByDefect -1e-9).toBe 'flat'

  test 'custom epsilon shifts the flat band', ->
    expect(curvature.classifyByDefect 0.05, 0.1).toBe 'flat'
    expect(curvature.classifyByDefect 0.15, 0.1).toBe 'positive'

  test 'NaN / non-number falls back to "flat"', ->
    expect(curvature.classifyByDefect NaN).toBe 'flat'
    expect(curvature.classifyByDefect 'oops').toBe 'flat'

  undefined

describe 'FKLD curvature — setVertex / getVertex round trip', ->
  test 'records and reads back all three fields', ->
    f = vertices_coords: [[0,0,0],[1,0,0],[0,1,0]]
    curvature.setVertex f, 0,
      class: 'positive'
      defect: 0.3
      reliefStrategy: 'molecule'
    g = curvature.getVertex f, 0
    expect(g.class).toBe 'positive'
    expect(g.defect).toBe 0.3
    expect(g.reliefStrategy).toBe 'molecule'

  test 'unrecorded vertex returns all-null object', ->
    f = vertices_coords: [[0,0,0]]
    g = curvature.getVertex f, 0
    expect(g.class).toBe null
    expect(g.defect).toBe null
    expect(g.reliefStrategy).toBe null

  test 'setVertex pads up to vertex count', ->
    f = vertices_coords: [[0,0,0],[1,0,0],[0,1,0]]
    curvature.setVertex f, 0, class: 'positive', defect: 0.1
    for _key, field of curvature.FIELDS
      expect(f[field].length).toBe 3
    return

  test 'setVertex throws on unknown class', ->
    f = vertices_coords: [[0,0,0]]
    expect(-> curvature.setVertex f, 0, class: 'sideways').toThrow /curvature class/

  test 'setVertex throws on unknown relief strategy', ->
    f = vertices_coords: [[0,0,0]]
    expect(-> curvature.setVertex f, 0, reliefStrategy: 'wishful').toThrow /relief strategy/

  undefined

describe 'FKLD curvature — filter helpers', ->
  test 'positiveVertices / negativeVertices / boundaryVertices', ->
    f = vertices_coords: [[0,0,0],[1,0,0],[0,1,0],[1,1,0]]
    curvature.setVertex f, 0, class: 'positive'
    curvature.setVertex f, 1, class: 'negative'
    curvature.setVertex f, 2, class: 'flat'
    curvature.setVertex f, 3, class: 'boundary'
    expect(curvature.positiveVertices f).toEqual [0]
    expect(curvature.negativeVertices f).toEqual [1]
    expect(curvature.flatVertices     f).toEqual [2]
    expect(curvature.boundaryVertices f).toEqual [3]

  test 'verticesByStrategy returns vertices using a given relief', ->
    f = vertices_coords: [[0,0,0],[1,0,0]]
    curvature.setVertex f, 0, reliefStrategy: 'molecule'
    curvature.setVertex f, 1, reliefStrategy: 'cut'
    expect(curvature.verticesByStrategy f, 'molecule').toEqual [0]
    expect(curvature.verticesByStrategy f, 'cut').toEqual [1]

  undefined

describe 'FKLD curvature — validate', ->
  test 'happy path returns no problems', ->
    f = vertices_coords: [[0,0,0]]
    curvature.setVertex f, 0,
      class: 'positive'
      defect: 0.5
      reliefStrategy: 'molecule'
    expect(curvature.validate f).toEqual []

  test 'flags non-finite defect', ->
    f =
      vertices_coords: [[0,0,0]]
      'fkld:vertices_angleDefect': [NaN]
    problems = curvature.validate f
    expect(problems[0]).toMatch /not a finite number/

  test 'flags sign inconsistency between class and defect', ->
    # class says positive but defect is negative → flagged
    f =
      vertices_coords: [[0,0,0]]
      'fkld:vertices_curvatureClass': ['positive']
      'fkld:vertices_angleDefect': [-0.5]
    problems = curvature.validate f
    expect(problems[0]).toMatch /inconsistent/

  test 'does not flag class="boundary" against any defect (boundary is intrinsic)', ->
    f =
      vertices_coords: [[0,0,0]]
      'fkld:vertices_curvatureClass': ['boundary']
      'fkld:vertices_angleDefect': [-1.0]
    expect(curvature.validate f).toEqual []

  test 'returns [] when no FKLD curvature arrays present', ->
    expect(curvature.validate {vertices_coords: [[0,0,0]]}).toEqual []

  undefined

describe 'FKLD curvature — stripCurvature', ->
  test 'removes all three parallel arrays', ->
    f = vertices_coords: [[0,0,0]]
    curvature.setVertex f, 0, class: 'positive', defect: 0.3, reliefStrategy: 'molecule'
    curvature.stripCurvature f
    for _key, field of curvature.FIELDS
      expect(f[field]).toBeUndefined()
    return

  undefined
