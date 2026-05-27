#!/usr/bin/env coffee
###
build-akde-pyramid.coffee
=========================

Generates an FKLD example file representing an AKDE-style kirigami pyramid
pattern. Mirrors AKDE's actual geometry pipeline:

  AKDE/kirigami/model/geometry.ts  — scalar geometry (R, s, η, θ, w, …)
  AKDE/kirigami/sim/foldnet.ts     — flat-net topology (vertices/faces/edges)

The pattern is a regular N-gon pyramid kirigami: N lateral-face triangles
arranged in an apex-centered fan, separated by N edge molecules (Tachi tucking
trapezoids) with minor cuts that let each molecule tuck flat behind the apex.

Inputs (matching AKDE's `KirigamiInputs`):
  N           edge count            e.g. 4 (square pyramid)
  L           base edge length      mm
  H           apex altitude         mm
  T           material thickness    mm

Run from the FKLD repo root:
  coffee examples/scripts/build-akde-pyramid.coffee > examples/akde-square-pyramid.fkld
###

FKLD = require '../..'
{bridge, kirigami, architecture, materials, cuts, molecules, curvature, spec} = FKLD

# ---------------------------------------------------------------------------
# Pattern inputs — chosen to be a small, hand-buildable Bristol-board demo.
# Match AKDE's defaults in `KirigamiInputs`.
# ---------------------------------------------------------------------------
N = 4         # edge count   — square pyramid
L = 50        # base edge length (mm)
L0 = L        # outer polygon edge length (mm) — default same as L
H = 30        # apex altitude (mm)
T = 0.31      # material thickness (mm) — Bristol board 250 gsm

# ---------------------------------------------------------------------------
# Derived geometry — verbatim translation of AKDE/kirigami/model/geometry.ts.
# ---------------------------------------------------------------------------
TAU = 2 * Math.PI

R = L / (2 * Math.sin(Math.PI / N))
s = Math.sqrt(R*R + H*H)
psi   = Math.atan2 H, R
kappa = H / R
eta   = 2 * Math.asin(Math.min(1, R * Math.sin(Math.PI / N) / s))
deltaApex = TAU - N * eta
theta = deltaApex / N
tau   = TAU / N
w     = 2 * s * Math.sin(theta / 2)

# Major-cut radius clamped to 0.4·s as in AKDE.
rApexPhysical = T / Math.sin(theta / 2)
rApex = Math.min rApexPhysical, 0.4 * s

# Minor-cut length: fold-reach formula from AKDE.
minorCutLength = Math.hypot(w/2, rApex)

# Dihedral γ between adjacent lateral faces meeting at a base edge.
# Computed from the 3D pyramid: face normals at the base edge cross-product.
# Closed-form for a regular N-gon pyramid:
#   The face at index k has normal in the direction roughly (cos(α), sin(α), R/s)
#   adjusted for the radial-tangential geometry. We compute the half-angle and
#   double it. The exact formula (from cross-product of two adjacent normals):
gammaHalf = Math.atan2 H * Math.sin(Math.PI/N), R  # not exact; below is correct
# Exact: angle between two adjacent slant faces at a base edge.
# n_k cross n_{k+1} -> use the spherical relation.
# Using the spherical-triangle relation for a regular pyramid:
#   cos(γ) = (cos(2·η) - cos²(τ)) / sin²(τ)         — false, let me derive
# Take two adjacent lateral faces sharing a base edge. The dihedral angle between
# them is what bends the paper at the base edge. For a regular N-pyramid:
#   tan(γ/2) = (H / R) · tan(π/N)        — this is the standard result
gammaHalf = Math.atan((H / R) * Math.tan(Math.PI / N))
gamma = 2 * gammaHalf
gamma = Math.PI - gamma   # convention: γ ∈ (0, π), π = flat, 0 = closed

# ---------------------------------------------------------------------------
# Flat-net topology — verbatim from AKDE/kirigami/sim/foldnet.ts buildFoldNet.
# ---------------------------------------------------------------------------
phaseOffset = -Math.PI/2 - eta/2
ring = (radius, angle) -> {x: radius * Math.cos(angle), y: radius * Math.sin(angle)}
angleLeft  = (k) -> k * tau + phaseOffset
angleRight = (k) -> k * tau + eta + phaseOffset
polyOuterBisector = (k) -> k * tau + eta/2 + phaseOffset

maxOuterHalf = tau/2 - 1e-3
outerHalf = Math.min(
  Math.max(Math.asin(Math.min(1, L0 / (2 * s))), 1e-4)
  maxOuterHalf
)

polyInnerL = []
polyInnerR = []
polyOuterL = []
polyOuterR = []
tip = []
for k in [0...N]
  polyInnerL.push ring rApex, angleLeft(k)
  polyInnerR.push ring rApex, angleRight(k)
  polyOuterL.push ring s, polyOuterBisector(k) - outerHalf
  polyOuterR.push ring s, polyOuterBisector(k) + outerHalf
  iL = polyInnerL[k]
  iR = polyInnerR[k]
  tip.push {x: (iL.x + iR.x)/2, y: (iL.y + iR.y)/2}

mid = (a, b) -> {x: (a.x + b.x)/2, y: (a.y + b.y)/2}
pdist = (a, b) -> Math.hypot(a.x - b.x, a.y - b.y)

# Vertex weld by position key (mirrors AKDE's vid()).
vertices = []      # list of Vec3-like {x, y, z}
lookup = new Map()
key = (p) -> "#{Math.round(p.x * 1e4)},#{Math.round(p.y * 1e4)}"
vid = (p) ->
  posKey = key p
  e = lookup.get posKey
  return e if e?
  id = vertices.length
  vertices.push {x: p.x, y: p.y, z: 0}
  lookup.set posKey, id
  id

# Faces and edge classification.
faces = []
mountainKeys = new Set()
valleyKeys   = new Set()
cutMinorKeys = new Set()
basePairs    = []
valleyOuter  = []
ekey = (a, b) -> if a < b then "#{a}_#{b}" else "#{b}_#{a}"
addTri = (a, b, c) -> faces.push [vid(a), vid(b), vid(c)]

for k in [0...N]
  kp = (k + 1) % N

  # Lateral face triangle [tip, outerL, outerR].
  addTri tip[k], polyOuterL[k], polyOuterR[k]
  mountainKeys.add ekey(vid(tip[k]), vid(polyOuterL[k]))
  mountainKeys.add ekey(vid(tip[k]), vid(polyOuterR[k]))

  # Edge molecule between polygon k (right slant) and polygon k+1 (left slant).
  innerL = polyInnerR[k]
  innerR = polyInnerL[kp]
  outerR1 = polyOuterR[k]
  outerL2 = polyOuterL[kp]
  innerMid = mid innerL, innerR
  outerMid = mid outerR1, outerL2

  basePairs.push [vid(outerR1), vid(outerL2)]

  chordHalf = pdist outerR1, outerMid
  valLen = pdist(innerMid, outerMid) or 1
  depth = Math.min(
    Math.sqrt(Math.max(0, minorCutLength * minorCutLength - chordHalf * chordHalf))
    valLen * 0.9
  )
  vdir = {x: (innerMid.x - outerMid.x) / valLen, y: (innerMid.y - outerMid.y) / valLen}
  foldPt = {x: outerMid.x + vdir.x * depth, y: outerMid.y + vdir.y * depth}
  valleyOuter.push vid(foldPt)

  valleyKeys.add ekey(vid(innerMid), vid(foldPt))
  cutMinorKeys.add ekey(vid(outerR1), vid(foldPt))
  cutMinorKeys.add ekey(vid(outerL2), vid(foldPt))

  # Fan of 6 triangles around innerMid for the molecule.
  addTri innerMid, foldPt, outerR1
  addTri innerMid, outerR1, tip[k]
  addTri innerMid, tip[k], innerL
  addTri innerMid, innerR, tip[kp]
  addTri innerMid, tip[kp], outerL2
  addTri innerMid, outerL2, foldPt

# Derive unique edges with adjacency, classify by membership in the key sets.
edgeMap = new Map()
edist = (i, j) ->
  a = vertices[i]; b = vertices[j]
  Math.hypot a.x - b.x, a.y - b.y, a.z - b.z

for face, fi in faces
  [i, j, kk] = face
  for [a, b] in [[i,j], [j,kk], [kk,i]]
    ek = ekey a, b
    e = edgeMap.get ek
    unless e?
      e = {a: Math.min(a,b), b: Math.max(a,b), assignment: 'B', rest: edist(a,b), faces: []}
      edgeMap.set ek, e
    e.faces.push fi

# Inner-rim threshold for major cut detection — AKDE's heuristic.
innerRimR = rApex * 1.4
radius = (i) -> Math.hypot vertices[i].x, vertices[i].y

edges = []
for [ek, e] from edgeMap
  if e.faces.length >= 2
    e.assignment =
      if valleyKeys.has ek then 'V'
      else if mountainKeys.has ek then 'M'
      else 'F'
  else if cutMinorKeys.has ek
    e.assignment = 'C'
    e.cutType = 'minor'
  else if radius(e.a) <= innerRimR and radius(e.b) <= innerRimR
    e.assignment = 'C'
    e.cutType = 'major'
  else
    e.assignment = 'B'
  edges.push e

# ---------------------------------------------------------------------------
# AKDE's FoldNet shape and accompanying flat-state record. The FKLD bridge
# converts these into a FKLD file directly.
# ---------------------------------------------------------------------------

# Apex tips converge at the same 3D point when folded; in the flat net they
# are N distinct nodes (one per polygon). Both their positive Gaussian
# curvature and the molecule angle absorbed at each apex tip are uniform.
classifyVertex = (i) ->
  r = radius(i)
  # Apex-tip vertices live at radius ≈ 0 (the polygon tips).
  if r < rApex * 0.5
    'positive'
  # Outer-corner vertices live on the base ring (radius ≈ s).
  else if Math.abs(r - s) < rApex
    'flat'
  # Inner-ring corners that the cuts sit between — boundary of the apex hole.
  else if r <= innerRimR
    'boundary'
  else
    'flat'

net =
  vertices: vertices
  faces: faces
  edges: edges
  base: []
  basePairs: basePairs
  valleyOuter: valleyOuter
  tips: (vid(t) for t in tip)
  meta: { N, R, s, H, gamma, theta, rApex, scale: 1 }

# Build the flat state: per-element FKLD extension arrays AKDE would carry in
# its KirigamiState. Every molecule edge gets uniform θ/w (since this is the
# v1 uniform pyramid).
flatState =
  moleculeTheta:   []
  moleculeWidth:   []
  moleculeDepth:   []
  dihedralTarget:  []
  curvatureClass:  (classifyVertex(i) for v, i in vertices)
  angleDefect:     null
  reliefStrategy:  null
  materialId:      []
  faceThickness:   []
  structuralRole:  []
  panelId:         []
  architecture:    null

# Mountain creases (M, between polygon and molecule) record the per-edge
# molecule angle θ and width w; valley creases (V) record the same on the
# molecule centerline. Facet creases (F) and boundary edges carry null.
for e, i in edges
  switch e.assignment
    when 'M', 'V'
      flatState.moleculeTheta[i]  = theta
      flatState.moleculeWidth[i]  = w
      flatState.moleculeDepth[i]  = rApex
      # Mountain fold angle: π − γ (the fold goes from flat to dihedral γ).
      # Valley fold angle: tuck the molecule nearly flat behind (≈ −π).
      flatState.dihedralTarget[i] = if e.assignment is 'M' then (Math.PI - gamma) else -(Math.PI - 0.3)
    else
      flatState.moleculeTheta[i]  = null
      flatState.moleculeWidth[i]  = null
      flatState.moleculeDepth[i]  = null
      flatState.dihedralTarget[i] = null

# Compute per-vertex angle defect for each vertex (sum of incident face angles).
angleDefects = (2 * Math.PI for v, i in vertices)
for face in faces
  [i, j, k] = face
  vA = vertices[i]; vB = vertices[j]; vC = vertices[k]
  # Compute interior angle at each vertex of the triangle.
  d = (p, q) -> Math.hypot(p.x - q.x, p.y - q.y)
  a = d vB, vC
  b = d vA, vC
  c = d vA, vB
  # Law of cosines.
  cosI = Math.max(-1, Math.min(1, (b*b + c*c - a*a) / (2*b*c)))
  cosJ = Math.max(-1, Math.min(1, (a*a + c*c - b*b) / (2*a*c)))
  cosK = Math.max(-1, Math.min(1, (a*a + b*b - c*c) / (2*a*b)))
  angleDefects[i] -= Math.acos cosI
  angleDefects[j] -= Math.acos cosJ
  angleDefects[k] -= Math.acos cosK
flatState.angleDefect = angleDefects

# Relief strategy: tip vertices use molecule tucking; outer base vertices and
# foldPt vertices use cuts.
flatState.reliefStrategy = ((->
  cls = flatState.curvatureClass[i]
  switch cls
    when 'positive' then 'molecule'
    when 'negative' then 'cut'
    when 'boundary' then 'cut'
    else 'none')() for v, i in vertices)

# Single material across the pattern (uniform Bristol).
for face, i in faces
  flatState.materialId[i]     = 'bristol-250'
  flatState.faceThickness[i]  = T
  flatState.structuralRole[i] = 'skin'
  flatState.panelId[i]        = 'P-1'

# Universal kirigami metadata block.
flatState.kirigamiMeta =
  scale: 'meso'
  scaleMeters: 0.001                # 1 mm = 1e-3 m
  application: 'AKDE regular-N-gon pyramid kirigami'
  actuation: ['manual']
  fabrication:
    method: 'cricut'
    kerf: 0.1
    minFeature: 0.5
    maxSheetSize: [305, 305]        # Cricut standard mat
  materialLibrary: [
    { id: 'bristol-250', name: 'Bristol Board 250 gsm', E: 4500, sigmaY: 35,
      thickness: 0.31, density: 800, bendRadius: 1.5 }
  ]

# ---------------------------------------------------------------------------
# Construct the FKLD file. We use the bridge to lift the FoldNet, then add
# universal kirigami metadata that the bridge doesn't know about.
# ---------------------------------------------------------------------------
file = bridge.foldNetToFkld net, flatState,
  creator:    'AKDE/buildFoldNet → FKLD/bridge.foldNetToFkld'
  frameTitle: "AKDE square-pyramid kirigami (N=#{N}, L=#{L}mm, H=#{H}mm, T=#{T}mm)"
  twoD:       true
  unit:       'mm'

# Set universal kirigami block manually since the bridge's state field is
# scoped to per-element data, not file-level metadata.
kirigami.set file, flatState.kirigamiMeta

# Stamp with a description of the source.
file.file_description = """
  Generated by FKLD examples/scripts/build-akde-pyramid.coffee.
  Mirrors AKDE/kirigami/sim/foldnet.ts buildFoldNet for the inputs above.
  Numerical values:
    R (base radius) = #{R.toFixed(4)} mm
    s (slant)       = #{s.toFixed(4)} mm
    η (face angle)  = #{eta.toFixed(4)} rad = #{(eta * 180/Math.PI).toFixed(2)}°
    θ (molecule)    = #{theta.toFixed(4)} rad = #{(theta * 180/Math.PI).toFixed(2)}°
    w (mol. width)  = #{w.toFixed(4)} mm
    γ (dihedral)    = #{gamma.toFixed(4)} rad = #{(gamma * 180/Math.PI).toFixed(2)}°
    rApex           = #{rApex.toFixed(4)} mm
    minorCutLength  = #{minorCutLength.toFixed(4)} mm
    vertices/faces/edges = #{vertices.length}/#{faces.length}/#{edges.length}
"""

# Emit the FKLD file as pretty-printed JSON to stdout.
process.stdout.write FKLD.io.serialize file, pretty: true
