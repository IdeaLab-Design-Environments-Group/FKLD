###
FKLD — architecture-specific extension (optional).

This is an *application-specific* extension on top of the universal
kirigami metadata block (`fkld:meta_kirigami` in `kirigami.coffee`).
Use it when the kirigami is a building element — roof, facade, pavilion,
partition, canopy, furniture — and you need to record building-code
context that doesn't apply at smaller scales:

  targetUse        'roof' | 'facade' | 'pavilion' | 'partition' | 'canopy' | 'furniture'
  siteLocation     { lat, lng, elevation }                  (deg, deg, m)
  designLoads      { deadLoad, liveLoad, windPressure }     (kN/m²)

Universal concerns — scale, materials, fabrication method — live in
`fkld:meta_kirigami`, not here. A DNA-hydrogel kirigami has materials and
a fabrication method but no architectural "target use" or "design loads".
A pavilion has all of them; this module covers the pavilion-only fields.

Other application-specific extensions (biomedical, aerospace…) follow the
same pattern: their own `fkld:meta_<domain>` block, optional, layered on
top of the universal `fkld:meta_kirigami`.
###

architecture = exports

architecture.KEY = 'fkld:meta_architecture'

architecture.TARGET_USES = [
  'roof'
  'facade'
  'pavilion'
  'partition'
  'canopy'
  'furniture'
]

architecture.isValidTargetUse = (use) -> use in architecture.TARGET_USES

###
Get the architecture metadata block, or null if absent.
###
architecture.get = (file) ->
  return null unless file?
  file[architecture.KEY] ? null

###
Set the architecture metadata block. Validates targetUse up front.
###
architecture.set = (file, meta) ->
  throw new Error 'architecture.set requires a file object' unless file?
  unless meta? and typeof meta is 'object'
    throw new Error 'architecture.set requires a meta object'
  if meta.targetUse? and not architecture.isValidTargetUse(meta.targetUse)
    throw new Error "Unknown targetUse: \"#{meta.targetUse}\". Valid: #{architecture.TARGET_USES.join ', '}"
  file[architecture.KEY] = meta
  file

###
Validate the architecture metadata block. Returns array of problem strings;
empty means valid.
###
architecture.validate = (file) ->
  problems = []
  return problems unless file?
  meta = file[architecture.KEY]
  return problems unless meta?

  unless typeof meta is 'object' and meta isnt null
    problems.push "fkld:meta_architecture must be an object"
    return problems

  if meta.targetUse? and not architecture.isValidTargetUse(meta.targetUse)
    problems.push "meta_architecture.targetUse: unknown value \"#{meta.targetUse}\""

  if meta.siteLocation?
    loc = meta.siteLocation
    unless typeof loc is 'object' and loc isnt null
      problems.push "meta_architecture.siteLocation must be an object"
    else
      for key in ['lat', 'lng', 'elevation']
        v = loc[key]
        if v? and (typeof v isnt 'number' or not isFinite(v))
          problems.push "meta_architecture.siteLocation.#{key}: must be a finite number"
      if loc.lat? and (loc.lat < -90 or loc.lat > 90)
        problems.push "meta_architecture.siteLocation.lat = #{loc.lat} out of range [-90, 90]"
      if loc.lng? and (loc.lng < -180 or loc.lng > 180)
        problems.push "meta_architecture.siteLocation.lng = #{loc.lng} out of range [-180, 180]"

  if meta.designLoads?
    loads = meta.designLoads
    unless typeof loads is 'object' and loads isnt null
      problems.push "meta_architecture.designLoads must be an object"
    else
      for key in ['deadLoad', 'liveLoad', 'windPressure']
        v = loads[key]
        if v?
          if typeof v isnt 'number' or not isFinite(v)
            problems.push "meta_architecture.designLoads.#{key}: must be a finite number"
          else if v < 0
            problems.push "meta_architecture.designLoads.#{key} = #{v} must be ≥ 0"

  problems

###
Remove the architecture metadata block — downgrade path.
###
architecture.strip = (file) ->
  return file unless file?
  delete file[architecture.KEY]
  file
