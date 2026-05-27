FKLD = require '..'
{materials} = FKLD

describe 'FKLD materials — FIELDS + STRUCTURAL_ROLES', ->
  test 'FIELDS maps logical names to fkld:faces_ keys', ->
    expect(materials.FIELDS.materialId).toBe 'fkld:faces_materialId'
    expect(materials.FIELDS.thickness).toBe 'fkld:faces_thickness'
    expect(materials.FIELDS.structuralRole).toBe 'fkld:faces_structuralRole'
    expect(materials.FIELDS.panelId).toBe 'fkld:faces_panelId'

  test 'STRUCTURAL_ROLES contains the four standard roles', ->
    expect(materials.STRUCTURAL_ROLES).toEqual [
      'skin', 'rib', 'reinforcement', 'sacrificial'
    ]

  test 'isValidRole accepts every enum member', ->
    for r in materials.STRUCTURAL_ROLES
      expect(materials.isValidRole r).toBe true
    return

  test 'isValidRole rejects unknown strings', ->
    expect(materials.isValidRole 'glass').toBe false
    expect(materials.isValidRole '').toBe false
    expect(materials.isValidRole null).toBe false

  undefined

describe 'FKLD materials — setFaceMaterial / getFaceMaterial', ->
  test 'records and reads back all four fields', ->
    f = faces_vertices: [[0,1,2],[1,2,3]]
    materials.setFaceMaterial f, 0,
      materialId: 'alu-1.0'
      thickness: 1.0
      structuralRole: 'skin'
      panelId: 'P-A1'
    g = materials.getFaceMaterial f, 0
    expect(g.materialId).toBe 'alu-1.0'
    expect(g.thickness).toBe 1.0
    expect(g.structuralRole).toBe 'skin'
    expect(g.panelId).toBe 'P-A1'

  test 'unrecorded face returns all-null object', ->
    f = faces_vertices: [[0,1,2]]
    g = materials.getFaceMaterial f, 0
    expect(g.materialId).toBe null
    expect(g.thickness).toBe null
    expect(g.structuralRole).toBe null
    expect(g.panelId).toBe null

  test 'partial set keeps other fields null', ->
    f = faces_vertices: [[0,1,2]]
    materials.setFaceMaterial f, 0, materialId: 'alu-1.0'
    g = materials.getFaceMaterial f, 0
    expect(g.materialId).toBe 'alu-1.0'
    expect(g.thickness).toBe null
    expect(g.structuralRole).toBe null

  test 'setFaceMaterial pads up to face count', ->
    f = faces_vertices: [[0,1,2],[1,2,3],[2,3,4]]
    materials.setFaceMaterial f, 0, materialId: 'alu-1.0'
    for _key, field of materials.FIELDS
      expect(f[field].length).toBe 3
    return

  test 'setFaceMaterial throws on unknown structural role', ->
    f = faces_vertices: [[0,1,2]]
    expect(-> materials.setFaceMaterial f, 0, structuralRole: 'glass').toThrow /structural role/

  undefined

describe 'FKLD materials — filter helpers', ->
  build = ->
    f = faces_vertices: [[0,1,2],[1,2,3],[2,3,4],[3,4,5]]
    materials.setFaceMaterial f, 0, materialId: 'alu-1.0', structuralRole: 'skin', panelId: 'P-A'
    materials.setFaceMaterial f, 1, materialId: 'alu-1.0', structuralRole: 'rib',  panelId: 'P-A'
    materials.setFaceMaterial f, 2, materialId: 'pc-2.0',  structuralRole: 'skin', panelId: 'P-B'
    materials.setFaceMaterial f, 3, materialId: 'pc-2.0',  structuralRole: 'sacrificial', panelId: 'P-B'
    f

  test 'facesByMaterial groups by material id', ->
    f = build()
    expect(materials.facesByMaterial f, 'alu-1.0').toEqual [0, 1]
    expect(materials.facesByMaterial f, 'pc-2.0').toEqual [2, 3]

  test 'facesByRole groups by structural role', ->
    f = build()
    expect(materials.facesByRole f, 'skin').toEqual [0, 2]
    expect(materials.facesByRole f, 'rib').toEqual  [1]
    expect(materials.facesByRole f, 'sacrificial').toEqual [3]
    expect(materials.facesByRole f, 'reinforcement').toEqual []

  test 'facesByPanel returns the face list for a panel id', ->
    f = build()
    expect(materials.facesByPanel f, 'P-A').toEqual [0, 1]
    expect(materials.facesByPanel f, 'P-B').toEqual [2, 3]

  test 'facesByPanelMap returns a Map of panel → face list', ->
    f = build()
    m = materials.facesByPanelMap f
    expect(m instanceof Map).toBe true
    expect(m.size).toBe 2
    expect(m.get 'P-A').toEqual [0, 1]
    expect(m.get 'P-B').toEqual [2, 3]

  test 'filter helpers safe on empty file', ->
    expect(materials.facesByMaterial {}, 'x').toEqual []
    expect(materials.facesByRole     {}, 'skin').toEqual []
    expect(materials.facesByPanel    {}, 'P').toEqual []
    expect(materials.facesByPanelMap({}).size).toBe 0

  undefined

describe 'FKLD materials — validate', ->
  test 'happy path returns no problems', ->
    f = faces_vertices: [[0,1,2]]
    materials.setFaceMaterial f, 0,
      materialId: 'alu-1.0'
      thickness: 1.0
      structuralRole: 'skin'
      panelId: 'P-A'
    expect(materials.validate f).toEqual []

  test 'flags non-string materialId', ->
    f =
      faces_vertices: [[0,1,2]]
      'fkld:faces_materialId': [42]
    problems = materials.validate f
    expect(problems[0]).toMatch /materialId must be a string/

  test 'flags thickness ≤ 0', ->
    f =
      faces_vertices: [[0,1,2]]
      'fkld:faces_thickness': [0]
    problems = materials.validate f
    expect(problems[0]).toMatch /thickness/

  test 'flags non-finite thickness', ->
    f =
      faces_vertices: [[0,1,2]]
      'fkld:faces_thickness': [NaN]
    problems = materials.validate f
    expect(problems[0]).toMatch /not a finite number/

  test 'flags unknown structuralRole', ->
    f =
      faces_vertices: [[0,1,2]]
      'fkld:faces_structuralRole': ['glass']
    problems = materials.validate f
    expect(problems[0]).toMatch /unknown structuralRole/

  test 'returns [] when no FKLD material arrays present', ->
    expect(materials.validate {faces_vertices: [[0,1,2]]}).toEqual []

  undefined

describe 'FKLD materials — stripMaterials', ->
  test 'removes all four parallel arrays', ->
    f = faces_vertices: [[0,1,2]]
    materials.setFaceMaterial f, 0, materialId: 'alu-1.0', thickness: 1.0, structuralRole: 'skin', panelId: 'P-A'
    materials.stripMaterials f
    for _key, field of materials.FIELDS
      expect(f[field]).toBeUndefined()
    return

  undefined
