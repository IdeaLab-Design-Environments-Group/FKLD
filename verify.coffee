FKLD = require '..'
file = FKLD.io.readFile './examples/akde-square-pyramid.fkld'
console.log "FKLD spec version stamped:  #{FKLD.spec.getStampedVersion file}"
console.log "Is FKLD file:               #{FKLD.spec.isFkld file}"
console.log
console.log "Mesh:"
console.log "  vertices: #{file.vertices_coords.length}"
console.log "  faces:    #{file.faces_vertices.length}"
console.log "  edges:    #{file.edges_vertices.length}"
console.log
console.log "Edge assignment histogram:"
counts = {}
for a in file.edges_assignment
  counts[a] = (counts[a] ? 0) + 1
for own k, v of counts
  console.log "  #{k}: #{v}"
console.log
console.log "Cut subtype histogram:        ", FKLD.filter.cutHistogram file
console.log "Molecule edges (have θ,w):    ", FKLD.molecules.moleculeEdges(file).length
console.log "Positive-curvature vertices:  ", FKLD.curvature.positiveVertices(file).length
console.log "Faces by material id 'bristol-250': ", FKLD.materials.facesByMaterial(file, 'bristol-250').length
console.log
console.log "Universal kirigami metadata:"
console.log "  ", JSON.stringify(FKLD.kirigami.get(file), null, 2).replace /\n/g, '\n   '
console.log
problems = FKLD.io.validate file
if problems.length is 0
  console.log "✓ Validation passed: 0 problems"
else
  console.log "✗ Validation problems (#{problems.length}):"
  console.log "  - #{p}" for p in problems[0...20]
return
