FKLD = require '..'
{bridge, cuts, molecules, curvature, materials, architecture} = FKLD

# A minimal AKDE-shaped FoldNet: a single triangle.
makeTriangleNet = ->
  vertices: [
    {x:0, y:0, z:0}
    {x:1, y:0, z:0}
    {x:0, y:1, z:0}
  ]
  faces: [[0,1,2]]
  edges: [
    {a:0, b:1, assignment:'B', rest:1.0,           faces:[0]}
    {a:1, b:2, assignment:'M', rest:Math.sqrt(2),  faces:[0]}
    {a:2, b:0, assignment:'C', rest:1.0,           faces:[0], cutType:'major'}
  ]
  base: [0,1,2]
  basePairs: []
  valleyOuter: []
  tips: []
  meta: {N:3, scale:1}

describe 'FKLD bridge — foldNetToFkld basics', ->
  test 'converts vertices, faces, edges into FOLD arrays', ->
    net = makeTriangleNet()
    f = bridge.foldNetToFkld net
    expect(f.vertices_coords).toEqual [[0,0,0],[1,0,0],[0,1,0]]
    expect(f.faces_vertices).toEqual [[0,1,2]]
    expect(f.edges_vertices).toEqual [[0,1],[1,2],[2,0]]
    expect(f.edges_assignment).toEqual ['B','M','C']

  test 'preserves rest lengths under edges_length', ->
    net = makeTriangleNet()
    f = bridge.foldNetToFkld net
    expect(f.edges_length.length).toBe 3
    expect(f.edges_length[0]).toBeCloseTo 1.0
    expect(f.edges_length[1]).toBeCloseTo Math.sqrt(2)

  test 'lifts per-edge cutType into fkld:edges_cutType', ->
    net = makeTriangleNet()
    f = bridge.foldNetToFkld net
    expect(cuts.getCutType f, 2).toBe 'major'

  test 'twoD option emits 2D vertex coords', ->
    net = makeTriangleNet()
    f = bridge.foldNetToFkld net, null, twoD: true
    expect(f.vertices_coords[0].length).toBe 2
    expect(f.frame_attributes).toContain '2D'

  test 'stamps the FKLD spec version', ->
    net = makeTriangleNet()
    f = bridge.foldNetToFkld net
    expect(f['fkld:meta_fkldSpec']).toBe FKLD.spec.VERSION

  test 'accepts array-style vertices [x,y,z]', ->
    net =
      vertices: [[0,0,0],[1,0,0],[0,1,0]]
      faces: [[0,1,2]]
      edges: [{a:0, b:1, assignment:'B', rest:1.0}]
    f = bridge.foldNetToFkld net
    expect(f.vertices_coords).toEqual [[0,0,0],[1,0,0],[0,1,0]]

  undefined

describe 'FKLD bridge — foldNetToFkld with state', ->
  test 'writes molecule parameters from state arrays', ->
    net = makeTriangleNet()
    state =
      moleculeTheta: [null, 0.5, null]
      moleculeWidth: [null, 10.0, null]
    f = bridge.foldNetToFkld net, state
    g = molecules.getMolecule f, 1
    expect(g.theta).toBe 0.5
    expect(g.width).toBe 10.0

  test 'writes curvature data from state arrays', ->
    net = makeTriangleNet()
    state =
      curvatureClass: ['boundary', 'boundary', 'boundary']
      angleDefect: [0.5, 0.5, 0.5]
    f = bridge.foldNetToFkld net, state
    expect(curvature.getVertex(f, 0).class).toBe 'boundary'

  test 'writes face material from state arrays', ->
    net = makeTriangleNet()
    state =
      materialId: ['alu-1.0']
      faceThickness: [1.0]
      structuralRole: ['skin']
      panelId: ['P-A']
    f = bridge.foldNetToFkld net, state
    g = materials.getFaceMaterial f, 0
    expect(g.materialId).toBe 'alu-1.0'
    expect(g.structuralRole).toBe 'skin'

  test 'writes architecture block from state', ->
    net = makeTriangleNet()
    state =
      architecture:
        targetUse: 'pavilion'
        scaleMeters: 0.001
    f = bridge.foldNetToFkld net, state
    expect(architecture.get(f).targetUse).toBe 'pavilion'

  undefined

describe 'FKLD bridge — fkldToFoldNet basics', ->
  test 'returns Vec3-shaped vertices', ->
    f =
      vertices_coords: [[1,2,3],[4,5,6]]
    net = bridge.fkldToFoldNet f
    expect(net.vertices[0]).toEqual {x:1, y:2, z:3}
    expect(net.vertices[1]).toEqual {x:4, y:5, z:6}

  test 'fills missing z with 0 for 2D files', ->
    f =
      vertices_coords: [[1,2],[3,4]]
    net = bridge.fkldToFoldNet f
    expect(net.vertices[0].z).toBe 0

  test 'returns triangle faces verbatim', ->
    f =
      vertices_coords: [[0,0],[1,0],[0,1],[1,1]]
      faces_vertices: [[0,1,2],[1,3,2]]
    net = bridge.fkldToFoldNet f
    expect(net.faces).toEqual [[0,1,2],[1,3,2]]

  test 'skips n-gon faces by default', ->
    f =
      vertices_coords: [[0,0],[1,0],[1,1],[0,1]]
      faces_vertices: [[0,1,2,3]]   # quad, not triangle
    net = bridge.fkldToFoldNet f
    expect(net.faces.length).toBe 0

  test 'triangulates n-gon faces when triangulate: true', ->
    f =
      vertices_coords: [[0,0],[1,0],[1,1],[0,1]]
      faces_vertices: [[0,1,2,3]]
    net = bridge.fkldToFoldNet f, triangulate: true
    expect(net.faces.length).toBe 2
    expect(net.faces[0]).toEqual [0,1,2]
    expect(net.faces[1]).toEqual [0,2,3]

  test 'returns edges with assignment + rest length', ->
    f =
      vertices_coords: [[0,0],[1,0]]
      edges_vertices: [[0,1]]
      edges_assignment: ['M']
      edges_length: [1.0]
    net = bridge.fkldToFoldNet f
    expect(net.edges[0].assignment).toBe 'M'
    expect(net.edges[0].rest).toBe 1.0

  test 'lifts cutType onto the FoldNet edge for "C" edges', ->
    f =
      vertices_coords: [[0,0],[1,0]]
      edges_vertices: [[0,1]]
      edges_assignment: ['C']
      'fkld:edges_cutType': ['major']
    net = bridge.fkldToFoldNet f
    expect(net.edges[0].cutType).toBe 'major'

  test 'extracts FKLD-extension data into fkldState', ->
    f =
      vertices_coords: [[0,0,0]]
      edges_vertices: []
      faces_vertices: []
      'fkld:edges_moleculeTheta': [0.5]
      'fkld:vertices_curvatureClass': ['positive']
      'fkld:faces_materialId': ['alu-1.0']
    architecture.set f, targetUse: 'roof'
    net = bridge.fkldToFoldNet f
    expect(net.fkldState.moleculeTheta).toEqual [0.5]
    expect(net.fkldState.curvatureClass).toEqual ['positive']
    expect(net.fkldState.materialId).toEqual ['alu-1.0']
    expect(net.fkldState.architecture.targetUse).toBe 'roof'

  undefined

describe 'FKLD bridge — full round trip', ->
  test 'foldNet → fkld → foldNet preserves geometry + assignments', ->
    net1 = makeTriangleNet()
    f = bridge.foldNetToFkld net1
    net2 = bridge.fkldToFoldNet f

    # Vertices preserved
    expect(net2.vertices.length).toBe net1.vertices.length
    for v, i in net1.vertices
      expect(net2.vertices[i].x).toBeCloseTo v.x
      expect(net2.vertices[i].y).toBeCloseTo v.y
      expect(net2.vertices[i].z).toBeCloseTo v.z

    # Faces preserved
    expect(net2.faces).toEqual net1.faces

    # Edges: assignments + cutType preserved (rest may be null where source
    # was null; here it survives).
    expect(net2.edges.length).toBe net1.edges.length
    for e, i in net1.edges
      expect(net2.edges[i].a).toBe e.a
      expect(net2.edges[i].b).toBe e.b
      expect(net2.edges[i].assignment).toBe e.assignment
      if e.assignment is 'C'
        expect(net2.edges[i].cutType).toBe e.cutType
    return

  test 'round trip preserves FKLD state through fkldState', ->
    net1 = makeTriangleNet()
    state1 =
      moleculeTheta: [null, 0.3, null]
      moleculeWidth: [null, 5.0, null]
      materialId: ['alu-1.0']
      architecture: { targetUse: 'pavilion' }

    f = bridge.foldNetToFkld net1, state1
    net2 = bridge.fkldToFoldNet f

    expect(net2.fkldState.moleculeTheta?[1]).toBeCloseTo 0.3
    expect(net2.fkldState.moleculeWidth?[1]).toBeCloseTo 5.0
    expect(net2.fkldState.materialId?[0]).toBe 'alu-1.0'
    expect(net2.fkldState.architecture?.targetUse).toBe 'pavilion'

  undefined

describe 'FKLD bridge — error handling', ->
  test 'foldNetToFkld throws on missing net', ->
    expect(-> bridge.foldNetToFkld null).toThrow /net object/

  test 'foldNetToFkld throws on net missing vertices/faces/edges', ->
    expect(-> bridge.foldNetToFkld {}).toThrow /vertices, faces, edges/

  test 'fkldToFoldNet throws on missing file', ->
    expect(-> bridge.fkldToFoldNet null).toThrow /file object/

  test 'fkldToFoldNet throws on file with no vertices_coords', ->
    expect(-> bridge.fkldToFoldNet {}).toThrow /vertices_coords/

  undefined
