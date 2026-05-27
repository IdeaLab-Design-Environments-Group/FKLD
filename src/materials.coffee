###
FKLD Step 5 — face material and structural metadata.

Per-face material assignment lets architectural kirigami mix sheet materials
within one structure: heavy aluminum at load-bearing zones, transparent
polycarbonate at daylight zones, perforated foil at ventilation zones. The
`structuralRole` field records which load path the face participates in,
so downstream structural analysis knows whether the face must satisfy a
stress check (skin / rib / reinforcement) or is only there for enclosure
or sacrificial purposes.

  fkld:faces_materialId       string id into the material library (Step 15)
  fkld:faces_thickness        T (frame_unit) — overrides the material's default
  fkld:faces_structuralRole   'skin' | 'rib' | 'reinforcement' | 'sacrificial'
  fkld:faces_panelId          string id — which physical sheet/panel
                              this face is cut from at fabrication time

The library itself (the table mapping materialId → properties like Young's
modulus, yield stress, density) lives in `materials-library.coffee` (Step 15).
This module owns only the per-face assignment of those ids.
###

materials = exports

materials.STRUCTURAL_ROLES = ['skin', 'rib', 'reinforcement', 'sacrificial']

materials.FIELDS =
  materialId:     'fkld:faces_materialId'
  thickness:      'fkld:faces_thickness'
  structuralRole: 'fkld:faces_structuralRole'
  panelId:        'fkld:faces_panelId'

materials.isValidRole = (role) -> role in materials.STRUCTURAL_ROLES

###
Read the four material fields for face `i`. Always returns an object — every
face has a material identity semantically, even if the file has not yet
recorded one (in which case all fields are null and the consumer should
fall back to the file-level default material).
###
materials.getFaceMaterial = (file, i) ->
  return null unless file?
  materialId:     file[materials.FIELDS.materialId]?[i]     ? null
  thickness:      file[materials.FIELDS.thickness]?[i]      ? null
  structuralRole: file[materials.FIELDS.structuralRole]?[i] ? null
  panelId:        file[materials.FIELDS.panelId]?[i]        ? null

###
Set material fields on face `i`. Validates `structuralRole` against the enum
up front, so a typo fails loud here rather than confusing the structural
analysis later.
###
materials.setFaceMaterial = (file, i, params) ->
  throw new Error 'materials.setFaceMaterial requires a file object' unless file?
  unless params? and typeof params is 'object'
    throw new Error "materials.setFaceMaterial requires a params object on face #{i}"
  if params.structuralRole? and not materials.isValidRole(params.structuralRole)
    throw new Error "Unknown structural role: \"#{params.structuralRole}\". Valid: #{materials.STRUCTURAL_ROLES.join ', '}"

  numF = file.faces_vertices?.length ? (i + 1)
  desiredLen = Math.max numF, i + 1
  for key, field of materials.FIELDS
    file[field] ?= []
    arr = file[field]
    arr[j] ?= null for j in [0...desiredLen]
    arr[i] = if params[key]? then params[key] else null
  file

###
Indices of every face assigned to a given material / role / panel. Mirrors
the filter pattern used elsewhere in FKLD and FOLD.
###
materials.facesByMaterial = (file, materialId) ->
  return [] unless file?
  arr = file[materials.FIELDS.materialId]
  return [] unless arr?
  i for v, i in arr when v is materialId

materials.facesByRole = (file, role) ->
  return [] unless file?
  arr = file[materials.FIELDS.structuralRole]
  return [] unless arr?
  i for v, i in arr when v is role

materials.facesByPanel = (file, panelId) ->
  return [] unless file?
  arr = file[materials.FIELDS.panelId]
  return [] unless arr?
  i for v, i in arr when v is panelId

###
Group every face by its panelId. Returns a Map from panelId → list of face
indices. This is the structure the fabrication pipeline consumes: each
panelId becomes one sheet on the laser/CNC/waterjet bed, the face list
becomes its layout. Faces with no panelId are skipped.
###
materials.facesByPanelMap = (file) ->
  result = new Map()
  return result unless file?
  arr = file[materials.FIELDS.panelId]
  return result unless arr?
  for v, i in arr when v? and v isnt null
    list = result.get(v) ? []
    list.push i
    result.set v, list
  result

###
Validate material parallel arrays. Returns an array of problem strings;
empty means valid. Checks:
  - materialId is a string (when set)
  - thickness is a finite positive number (when set)
  - structuralRole is in STRUCTURAL_ROLES (when set)
  - panelId is a string (when set)

Cross-referencing materialId against an actual material library is the job
of `materials-library.validate` (Step 15) — this module only checks the
parallel-array discipline.
###
materials.validate = (file) ->
  problems = []
  return problems unless file?
  matIds = file[materials.FIELDS.materialId]
  thicks = file[materials.FIELDS.thickness]
  roles  = file[materials.FIELDS.structuralRole]
  panels = file[materials.FIELDS.panelId]
  return problems unless matIds? or thicks? or roles? or panels?

  numF = file.faces_vertices?.length ?
    Math.max (matIds?.length ? 0), (thicks?.length ? 0), \
             (roles?.length ? 0),  (panels?.length ? 0)

  for i in [0...numF]
    matId = matIds?[i]
    thick = thicks?[i]
    role  = roles?[i]
    panel = panels?[i]
    if matId? and matId isnt null and typeof matId isnt 'string'
      problems.push "face #{i}: materialId must be a string"
    if thick? and thick isnt null
      if typeof thick isnt 'number' or not isFinite(thick)
        problems.push "face #{i}: thickness is not a finite number"
      else if thick <= 0
        problems.push "face #{i}: thickness = #{thick} must be > 0"
    if role? and role isnt null and not materials.isValidRole(role)
      problems.push "face #{i}: unknown structuralRole \"#{role}\""
    if panel? and panel isnt null and typeof panel isnt 'string'
      problems.push "face #{i}: panelId must be a string"

  problems

###
Drop all material parallel arrays — the "downgrade to plain FOLD" path.
###
materials.stripMaterials = (file) ->
  return file unless file?
  delete file[field] for own _key, field of materials.FIELDS
  file
