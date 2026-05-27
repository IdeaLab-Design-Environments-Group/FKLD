###
FKLD Step 9 — bridge between FKLD files and AKDE's FoldNet runtime shape.

AKDE represents its runtime mesh as a FoldNet (kirigami/sim/foldnet.ts):

  vertices:   Vec3[]                       (= [{x, y, z}, ...])
  faces:      [[a, b, c], ...]             triangle index triples
  edges:      [{a, b, assignment, rest?, faces?, cutType?}, ...]
  …          plus AKDE-only extras: base, basePairs, valleyOuter, tips, meta

FKLD/FOLD stores the same information as parallel arrays:

  vertices_coords:    [[x, y, z], ...]
  faces_vertices:     [[a, b, c], ...]
  edges_vertices:     [[a, b], ...]
  edges_assignment:   ['M' | 'V' | 'F' | 'B' | 'C' | 'U']
  fkld:edges_cutType: ['major' | 'minor' | ...] (parallel to edges_assignment)
  …plus the per-edge molecule / per-vertex curvature / per-face material data

This module is the *only* place that knows about AKDE's FoldNet shape. Every
other FKLD module is pure-data, never importing from AKDE. The bridge keeps
that separation clean — porting FKLD to another runtime requires editing
only this file.

  foldNetToFkld(net [, state] [, options])  — AKDE FoldNet → FKLD file
  fkldToFoldNet(file [, options])           — FKLD file → AKDE-shaped FoldNet

The reverse converter does NOT recover AKDE-specific extras (basePairs,
valleyOuter, tips, meta) — those are recomputed by AKDE after import. The
data it does return (fkldState) carries every FKLD extension the file
contained so AKDE's KirigamiState can be reconstructed.
###

bridge = exports

cuts         = require './cuts'
molecules    = require './molecules'
curvature    = require './curvature'
materials    = require './materials'
architecture = require './architecture'
spec         = require './spec'

###
Convert an AKDE FoldNet to a FKLD file. Accepts either:
  - Vec3-style vertices: [{x, y, z}, ...]
  - array-style vertices: [[x, y, z], ...]

`state` (optional) is a flat record of per-element FKLD extension arrays:
  state.moleculeTheta, state.moleculeWidth, state.moleculeDepth, state.dihedralTarget
  state.curvatureClass, state.angleDefect, state.reliefStrategy
  state.materialId, state.faceThickness, state.structuralRole, state.panelId
  state.architecture                          { ...meta_architecture block }

Each parallel to the relevant net.* array. When `state` is omitted, the
output FKLD file carries only structure + assignments — no FKLD extensions.

Options:
  creator:    string for file_creator   (default 'FKLD')
  frameTitle: string for frame_title    (default omitted)
  unit:       'mm' | 'cm' | 'in' | …    (default 'mm')
  twoD:       boolean — emit 2D coords  (default false)
###
bridge.foldNetToFkld = (net, state = null, options = {}) ->
  throw new Error 'bridge.foldNetToFkld requires a net object' unless net?
  unless Array.isArray(net.vertices) and Array.isArray(net.faces) and Array.isArray(net.edges)
    throw new Error 'net must have vertices, faces, edges arrays'

  file = {}
  file.file_spec    = 1
  file.file_creator = options.creator ? 'FKLD'
  file.frame_title  = options.frameTitle if options.frameTitle?
  file.frame_classes    = ['creasePattern']
  file.frame_attributes = if options.twoD then ['2D'] else ['3D']
  file.frame_unit       = options.unit ? 'mm'

  # Vertices: array-of-arrays in FOLD; AKDE uses Vec3 objects.
  file.vertices_coords = for v in net.vertices
    if Array.isArray v
      if options.twoD then [v[0], v[1]] else [v[0], v[1], v[2] ? 0]
    else if options.twoD
      [v.x, v.y]
    else
      [v.x, v.y, v.z ? 0]

  # Faces: AKDE [a, b, c] triangles map directly to FOLD faces_vertices.
  file.faces_vertices = ([face[0], face[1], face[2]] for face in net.faces)

  # Edges: split into edges_vertices + edges_assignment.
  file.edges_vertices  = ([e.a, e.b] for e in net.edges)
  file.edges_assignment = (e.assignment ? 'U' for e in net.edges)

  # Optional: edges_length when AKDE has recorded rest lengths.
  if net.edges.length > 0 and net.edges[0]?.rest?
    file.edges_length = (e.rest ? 0 for e in net.edges)

  # Cut subtypes from per-edge cutType field (if present on the FoldNet edge).
  for e, i in net.edges when e.assignment is 'C' and e.cutType?
    cuts.setCutType file, i, e.cutType

  # Per-element FKLD extensions from `state`.
  if state?
    if state.moleculeTheta? or state.moleculeWidth?
      thetas    = state.moleculeTheta  ? []
      widths    = state.moleculeWidth  ? []
      depths    = state.moleculeDepth  ? []
      dihedrals = state.dihedralTarget ? []
      for _e, i in net.edges
        if thetas[i]? or widths[i]?
          molecules.setMolecule file, i,
            theta:          thetas[i]    ? null
            width:          widths[i]    ? null
            depth:          depths[i]    ? null
            dihedralTarget: dihedrals[i] ? null

    if state.curvatureClass? or state.angleDefect? or state.reliefStrategy?
      for _v, i in net.vertices
        curvature.setVertex file, i,
          class:          state.curvatureClass?[i]  ? null
          defect:         state.angleDefect?[i]     ? null
          reliefStrategy: state.reliefStrategy?[i]  ? null

    if state.materialId? or state.faceThickness? or state.structuralRole? or state.panelId?
      for _f, i in net.faces
        materials.setFaceMaterial file, i,
          materialId:     state.materialId?[i]     ? null
          thickness:      state.faceThickness?[i]  ? null
          structuralRole: state.structuralRole?[i] ? null
          panelId:        state.panelId?[i]        ? null

    if state.architecture?
      architecture.set file, state.architecture

  spec.stamp file
  file

###
Convert a FKLD file to AKDE's FoldNet shape. Returns:

  vertices:   [{x, y, z}, …]                  Vec3-like (z=0 for 2D files)
  faces:      [[a, b, c], …]                  first 3 vertices per face;
                                              non-triangle faces are skipped
                                              unless options.triangulate
  edges:      [{a, b, assignment, rest, faces, cutType?}, …]
  fkldState:  flat record of every FKLD extension array (for AKDE to feed
              back into its KirigamiState)
  meta:       {}                              empty — AKDE recomputes its own

Options:
  triangulate: boolean — fan-triangulate n-gon faces (default false)
###
bridge.fkldToFoldNet = (file, options = {}) ->
  throw new Error 'bridge.fkldToFoldNet requires a file object' unless file?
  unless Array.isArray file.vertices_coords
    throw new Error 'file must have vertices_coords array'

  # Vertices: array-of-arrays → Vec3-like {x, y, z}.
  vertices = for coords in file.vertices_coords
    x: coords[0] ? 0
    y: coords[1] ? 0
    z: coords[2] ? 0

  # Faces: AKDE expects pure triangles. Skip n-gons unless triangulate.
  faces = []
  if Array.isArray file.faces_vertices
    for face in file.faces_vertices
      if face.length is 3
        faces.push [face[0], face[1], face[2]]
      else if face.length > 3 and options.triangulate
        # Fan triangulation from vertex 0.
        for k in [1...(face.length - 1)]
          faces.push [face[0], face[k], face[k + 1]]

  # Edges: pair edges_vertices with assignment + length + cutType.
  edges = []
  if Array.isArray file.edges_vertices
    assignments = file.edges_assignment ? []
    lengths     = file.edges_length     ? []
    for ev, i in file.edges_vertices
      edge =
        a: ev[0]
        b: ev[1]
        assignment: assignments[i] ? 'U'
        rest: lengths[i] ? null
        faces: []
      if edge.assignment is 'C'
        ct = cuts.getCutType file, i
        edge.cutType = ct if ct?
      edges.push edge

  # FKLD extensions: lifted as flat parallel arrays so AKDE's KirigamiState
  # can splice them in directly. Anything missing on the file becomes
  # `undefined` here — AKDE treats that as "no FKLD data for this dim".
  fkldState =
    moleculeTheta:   file['fkld:edges_moleculeTheta']
    moleculeWidth:   file['fkld:edges_moleculeWidth']
    moleculeDepth:   file['fkld:edges_moleculeDepth']
    dihedralTarget:  file['fkld:edges_dihedralTarget']
    curvatureClass:  file['fkld:vertices_curvatureClass']
    angleDefect:     file['fkld:vertices_angleDefect']
    reliefStrategy:  file['fkld:vertices_reliefStrategy']
    materialId:      file['fkld:faces_materialId']
    faceThickness:   file['fkld:faces_thickness']
    structuralRole:  file['fkld:faces_structuralRole']
    panelId:         file['fkld:faces_panelId']
    architecture:    architecture.get file

  {vertices, faces, edges, fkldState, meta: {}}
