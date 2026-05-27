###
FKLD Step 1 — namespace + key registry.

FKLD (Flexible Kirigami List Datastructure) is a superset of FOLD. All FKLD
extensions live under the `fkld:` colon-namespaced prefix, which is FOLD's
standard convention for third-party extensions. Standard FOLD readers ignore
unknown keys, so an FKLD file remains a valid FOLD file.

This module owns the version constant, the namespace prefix, and the canonical
registry of every `fkld:` key recognised by the FKLD spec. Other modules
(cuts, molecules, curvature, materials) consume these constants — they do not
hand-author key strings, so a typo at any call site fails the spec round-trip
test instead of silently writing an unreadable file.
###

spec = exports

spec.VERSION = '0.1.0'
spec.NAMESPACE = 'fkld:'

###
Canonical registry of every key FKLD defines. Each entry records:
  - key:      the JSON property name as it appears in a .fkld file
  - dim:      'file' | 'frame' | 'vertices' | 'edges' | 'faces' — which
              parallel array (or top-level dict) the key belongs to
  - type:     a short type tag for the value (used by validators)
  - describes: prose meaning, sufficient to write a parser without re-reading
              the spec
###
spec.KEYS = [
  # File / frame metadata --------------------------------------------------
  { key: 'fkld:meta_kirigami',             dim: 'file',     type: 'object',
    describes: 'Universal kirigami metadata: scale, application, actuation, fabrication, material library' }
  { key: 'fkld:meta_architecture',         dim: 'file',     type: 'object',
    describes: 'Optional architecture-specific extension: targetUse, siteLocation, designLoads' }
  { key: 'fkld:meta_fkldSpec',             dim: 'file',     type: 'string',
    describes: 'FKLD spec version the file conforms to (e.g. "0.1.0")' }

  # Edge cut subtypes (Step 2) --------------------------------------------
  { key: 'fkld:edges_cutType',             dim: 'edges',    type: 'string|null',
    describes: 'Subtype of a "C"-assigned edge: major|minor|seam|dart|auxetic|vent|tab|perforation' }

  # Per-edge actuation metadata -------------------------------------------
  { key: 'fkld:edges_actuationType',       dim: 'edges',    type: 'string|null',
    describes: 'Per-edge actuation stimulus: thermal | hygroscopic | magnetic | electrical | pneumatic | enzymatic | light | chemical | pressure | self | manual' }
  { key: 'fkld:edges_actuationParam',      dim: 'edges',    type: 'number|null',
    describes: 'Per-edge actuation threshold parameter (unit depends on type: °C, %RH, kPa, T, mW/cm², …)' }

  # Per-edge molecule metadata (Step 3) -----------------------------------
  { key: 'fkld:edges_moleculeTheta',       dim: 'edges',    type: 'number|null',
    describes: 'Tachi molecule angle θ(i,j) in radians, for "M"/"V" molecule edges' }
  { key: 'fkld:edges_moleculeWidth',       dim: 'edges',    type: 'number|null',
    describes: 'Tachi molecule width w(i,j) in the frame_unit (typically mm)' }
  { key: 'fkld:edges_moleculeDepth',       dim: 'edges',    type: 'number|null',
    describes: 'Depth the molecule tucks behind its adjacent face when folded (frame_unit)' }
  { key: 'fkld:edges_dihedralTarget',      dim: 'edges',    type: 'number|null',
    describes: 'Target dihedral angle γ(i,j) of the fold in the goal 3D state (radians)' }

  # Vertex curvature classification (Step 4) ------------------------------
  { key: 'fkld:vertices_curvatureClass',   dim: 'vertices', type: 'string',
    describes: 'positive | negative | flat | boundary — sign of discrete Gaussian curvature' }
  { key: 'fkld:vertices_angleDefect',      dim: 'vertices', type: 'number',
    describes: 'Signed angle defect G_v = 2π − Σθ_face at the vertex (radians)' }
  { key: 'fkld:vertices_reliefStrategy',   dim: 'vertices', type: 'string',
    describes: 'molecule | cut | hybrid | none — how the angle defect is absorbed' }

  # Face material + structural metadata (Step 5) --------------------------
  { key: 'fkld:faces_materialId',          dim: 'faces',    type: 'string',
    describes: 'Identifier into the material library (e.g. "alu-1.0", "bristol-250")' }
  { key: 'fkld:faces_thickness',           dim: 'faces',    type: 'number',
    describes: 'Material thickness T for this face in the frame_unit; overrides material default' }
  { key: 'fkld:faces_structuralRole',      dim: 'faces',    type: 'string',
    describes: 'skin | rib | reinforcement | sacrificial — load-path classification' }
  { key: 'fkld:faces_panelId',             dim: 'faces',    type: 'string',
    describes: 'Fabrication grouping — which physical sheet/panel this face belongs to' }
]

###
True if `key` is in the FKLD namespace (starts with the `fkld:` prefix).
###
spec.isNamespacedKey = (key) ->
  typeof key is 'string' and key[...spec.NAMESPACE.length] is spec.NAMESPACE

###
True if `file` has any FKLD-namespaced keys. Used by callers to decide whether
to invoke the FKLD-aware path or treat the input as plain FOLD.
###
spec.isFkld = (file) ->
  return false unless file? and typeof file is 'object'
  for own key of file when spec.isNamespacedKey key
    return true
  false

###
Return all FKLD keys present on `file`. Useful for diagnostics ("which FKLD
extensions does this file carry?") and for the export round-trip test.
###
spec.fkldKeys = (file) ->
  return [] unless file? and typeof file is 'object'
  key for own key of file when spec.isNamespacedKey key

###
Look up a registered key. Returns the registry entry (with dim/type/describes)
or undefined if the key is unknown to this spec version.
###
spec.lookupKey = (key) ->
  for entry in spec.KEYS when entry.key is key
    return entry
  undefined

###
Stamp the spec version into the file. Should be called when writing an FKLD
file so consumers can verify they can read it.
###
spec.stamp = (file) ->
  file['fkld:meta_fkldSpec'] = spec.VERSION
  file

###
Return the spec version recorded on a file, or `null` if the file pre-dates
spec versioning or was written without stamping.
###
spec.getStampedVersion = (file) ->
  return null unless file? and typeof file is 'object'
  v = file['fkld:meta_fkldSpec']
  if typeof v is 'string' then v else null
