FKLD = require '../..'
file = FKLD.io.readFile './examples/akde-square-pyramid.fkld'
console.log "FKLD spec version stamped:  #{FKLD.spec.getStampedVersion file}"
console.log "Is FKLD file:               #{FKLD.spec.isFkld file}"
console.log ""
console.log "Mesh topology:"
console.log "  vertices: #{file.vertices_coords.length}"
console.log "  faces:    #{file.faces_vertices.length}"
console.log "  edges:    #{file.edges_vertices.length}"
console.log ""
console.log "Edge assignment histogram:"
counts = {}
for a in file.edges_assignment
  counts[a] = (counts[a] ? 0) + 1
for own k, v of counts
  console.log "  #{k}: #{v}"
console.log ""
console.log "Cut subtype histogram:       #{JSON.stringify FKLD.filter.cutHistogram file}"
console.log "Molecule edges (θ + w set):  #{FKLD.molecules.moleculeEdges(file).length}"
console.log "Positive-curvature verts:    #{FKLD.curvature.positiveVertices(file).length}"
console.log "Flat-curvature verts:        #{FKLD.curvature.flatVertices(file).length}"
console.log "Boundary verts:              #{FKLD.curvature.boundaryVertices(file).length}"
console.log "Faces using bristol-250:     #{FKLD.materials.facesByMaterial(file, 'bristol-250').length}"
console.log "Faces with role 'skin':      #{FKLD.materials.facesByRole(file, 'skin').length}"
console.log ""
console.log "Universal kirigami metadata:"
console.log JSON.stringify(FKLD.kirigami.get(file), null, 2).replace /^/gm, '  '
console.log ""
problems = FKLD.io.validate file
if problems.length is 0
  console.log "✓ Validation: passed (0 problems)"
else
  console.log "✗ Validation: #{problems.length} problems"
  for p in problems[0...10]
    console.log "  - #{p}"
