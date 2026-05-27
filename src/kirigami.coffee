###
FKLD Step 6 — universal kirigami metadata.

The single top-level key `fkld:meta_kirigami` carries the universal
metadata that every kirigami file wants, regardless of scale or
application:

  scale            'nano' | 'micro' | 'meso' | 'macro' | 'architectural'
  scaleMeters      number — 1 frame_unit = X metres
  application      string — free-form application label
  actuation        array of ActuationMechanism strings
  fabrication      { method, kerf?, minFeature?, maxSheetSize? }
  materialLibrary  [MaterialDef]

This is the layer that lets a single format describe a DNA-hydrogel
kirigami carrier (nano scale, enzymatic actuation, enzyme-cleavage
fabrication, hydrogel materials) and a pavilion canopy (architectural
scale, manual actuation, laser fabrication, aluminum materials) in the
same vocabulary. Application-specific extras — building loads, biomed
biocompatibility, aerospace thermal envelopes — live in their own
optional top-level blocks (e.g. `fkld:meta_architecture`) and read from
this universal block for context.

The whole block is OPTIONAL: a file without it still describes a valid
kirigami pattern. Recording it makes the file self-explanatory across
scales, applications, and actuation mechanisms.
###

kirigami = exports

kirigami.KEY = 'fkld:meta_kirigami'

###
Five scale categories spanning 9 orders of magnitude. Each name is the
informal label used in the kirigami research literature; `scaleMeters`
carries the precise conversion factor.

  nano           — atomic / molecular scale (DNA, graphene, ~1e-9 m)
  micro          — cellular / MEMS scale (~1e-6 m)
  meso           — paper / fabric / sheet plastic (~1e-4 m)
  macro          — hand-sized / consumer (~1e-2 m to 1 m)
  architectural  — building / infrastructure (≥ 1 m)
###
kirigami.SCALES = ['nano', 'micro', 'meso', 'macro', 'architectural']

###
Recognized actuation mechanisms. These are the standard categories from the
self-folding kirigami literature. The `actuation` field is an *array*
because a single design can combine mechanisms (e.g. thermal SMA hinges
plus manual final assembly).

  manual         — human-folded / hand-actuated
  thermal        — temperature-driven (SMA, hydrogel, bimetal)
  hygroscopic    — moisture-driven (wood, certain polymers)
  magnetic       — magnetic field
  electrical     — electric field / current (dielectric elastomers)
  pneumatic      — pressure-driven (soft robotics)
  enzymatic      — enzymatic cleavage (DNA gels)
  light          — photochemical / photothermal
  chemical       — pH / solvent driven
  pressure       — mechanical pressure / impact
  self           — pre-stressed self-actuating
###
kirigami.ACTUATIONS = [
  'manual'
  'thermal'
  'hygroscopic'
  'magnetic'
  'electrical'
  'pneumatic'
  'enzymatic'
  'light'
  'chemical'
  'pressure'
  'self'
]

###
Recognized fabrication methods. Spans every scale from molecular to
building.

  manual            — knife / scissors / hand
  cricut            — hobby digital cutter (paper, vinyl)
  laser             — laser cutter
  cnc               — CNC router / mill
  waterjet          — water-jet cutter
  punch             — die / press / punch tooling
  lithography       — photolithography (PCB, MEMS, IC scale)
  mems              — micro-electro-mechanical fabrication
  nanolithography   — e-beam / ion-beam patterning
  enzyme-cleavage   — enzymatic cutting of DNA / protein gels
  electrochemical   — electrochemical etching
  3d-print-assist   — 3D-printed scaffold guides manual assembly
###
kirigami.FAB_METHODS = [
  'manual'
  'cricut'
  'laser'
  'cnc'
  'waterjet'
  'punch'
  'lithography'
  'mems'
  'nanolithography'
  'enzyme-cleavage'
  'electrochemical'
  '3d-print-assist'
]

kirigami.isValidScale     = (s) -> s in kirigami.SCALES
kirigami.isValidActuation = (a) -> a in kirigami.ACTUATIONS
kirigami.isValidFabMethod = (m) -> m in kirigami.FAB_METHODS

###
Read the universal kirigami metadata block, or null if absent.
###
kirigami.get = (file) ->
  return null unless file?
  file[kirigami.KEY] ? null

###
Set the universal kirigami metadata block. Validates scale, actuation
mechanisms, and fabrication method enums up front.
###
kirigami.set = (file, meta) ->
  throw new Error 'kirigami.set requires a file object' unless file?
  unless meta? and typeof meta is 'object'
    throw new Error 'kirigami.set requires a meta object'

  if meta.scale? and not kirigami.isValidScale(meta.scale)
    throw new Error "Unknown scale: \"#{meta.scale}\". Valid: #{kirigami.SCALES.join ', '}"

  if meta.actuation?
    unless Array.isArray meta.actuation
      throw new Error 'kirigami meta.actuation must be an array'
    for a in meta.actuation when not kirigami.isValidActuation(a)
      throw new Error "Unknown actuation: \"#{a}\". Valid: #{kirigami.ACTUATIONS.join ', '}"

  if meta.fabrication?.method? and not kirigami.isValidFabMethod(meta.fabrication.method)
    throw new Error "Unknown fabrication method: \"#{meta.fabrication.method}\". Valid: #{kirigami.FAB_METHODS.join ', '}"

  file[kirigami.KEY] = meta
  file

###
Convenience setter for the fabrication sub-block. Creates the meta block
on demand and merges (does not replace) any existing fabrication fields.
###
kirigami.setFabrication = (file, fab) ->
  throw new Error 'kirigami.setFabrication requires a file object' unless file?
  unless fab? and typeof fab is 'object'
    throw new Error 'kirigami.setFabrication requires a fabrication object'
  if fab.method? and not kirigami.isValidFabMethod(fab.method)
    throw new Error "Unknown fabrication method: \"#{fab.method}\""
  file[kirigami.KEY] ?= {}
  file[kirigami.KEY].fabrication ?= {}
  for own key, value of fab
    file[kirigami.KEY].fabrication[key] = value
  file

kirigami.getFabrication = (file) ->
  return null unless file?
  file[kirigami.KEY]?.fabrication ? null

###
Add a material definition to the universal materialLibrary. Materials are
universal across scales and applications — a hydrogel material is in the
same library as a sheet aluminum one, with different per-material fields.

The MaterialDef shape is open:
  id: string                       — REQUIRED, referenced by faces_materialId
  name?: string                    — human-readable
  E?, sigmaY?, density?, ...       — physical properties (free-form, depends
                                     on scale and application)

Throws if a material with the same id already exists in the library.
###
kirigami.addMaterial = (file, materialDef) ->
  throw new Error 'kirigami.addMaterial requires a file object' unless file?
  unless materialDef? and typeof materialDef.id is 'string'
    throw new Error 'materialDef must have a string id'
  file[kirigami.KEY] ?= {}
  file[kirigami.KEY].materialLibrary ?= []
  for existing in file[kirigami.KEY].materialLibrary
    if existing.id is materialDef.id
      throw new Error "Material id \"#{materialDef.id}\" already exists in library"
  file[kirigami.KEY].materialLibrary.push materialDef
  file

kirigami.getMaterial = (file, materialId) ->
  return null unless file?
  lib = file[kirigami.KEY]?.materialLibrary
  return null unless Array.isArray lib
  for m in lib
    return m if m.id is materialId
  null

kirigami.materials = (file) ->
  return [] unless file?
  file[kirigami.KEY]?.materialLibrary ? []

###
Validate the universal kirigami metadata block. Returns array of problem
strings; empty means valid. Empty file (no block) is fine.
###
kirigami.validate = (file) ->
  problems = []
  return problems unless file?
  meta = file[kirigami.KEY]
  return problems unless meta?

  unless typeof meta is 'object' and meta isnt null
    problems.push "fkld:meta_kirigami must be an object"
    return problems

  if meta.scale? and not kirigami.isValidScale(meta.scale)
    problems.push "meta_kirigami.scale: unknown value \"#{meta.scale}\""

  if meta.scaleMeters?
    if typeof meta.scaleMeters isnt 'number' or not isFinite(meta.scaleMeters)
      problems.push "meta_kirigami.scaleMeters: must be a finite number"
    else if meta.scaleMeters <= 0
      problems.push "meta_kirigami.scaleMeters = #{meta.scaleMeters} must be > 0"

  if meta.application? and typeof meta.application isnt 'string'
    problems.push "meta_kirigami.application: must be a string"

  if meta.actuation?
    unless Array.isArray meta.actuation
      problems.push "meta_kirigami.actuation: must be an array"
    else
      for a, i in meta.actuation
        unless kirigami.isValidActuation a
          problems.push "meta_kirigami.actuation[#{i}]: unknown \"#{a}\""

  if meta.fabrication?
    fab = meta.fabrication
    unless typeof fab is 'object' and fab isnt null
      problems.push "meta_kirigami.fabrication: must be an object"
    else
      if fab.method? and not kirigami.isValidFabMethod(fab.method)
        problems.push "meta_kirigami.fabrication.method: unknown \"#{fab.method}\""
      for key in ['kerf', 'minFeature']
        v = fab[key]
        if v?
          if typeof v isnt 'number' or not isFinite(v)
            problems.push "meta_kirigami.fabrication.#{key}: must be a finite number"
          else if v < 0
            problems.push "meta_kirigami.fabrication.#{key} = #{v} must be ≥ 0"
      if fab.maxSheetSize?
        unless Array.isArray(fab.maxSheetSize) and fab.maxSheetSize.length is 2
          problems.push "meta_kirigami.fabrication.maxSheetSize: must be [width, height]"
        else
          for v, i in fab.maxSheetSize
            if typeof v isnt 'number' or not isFinite(v) or v <= 0
              problems.push "meta_kirigami.fabrication.maxSheetSize[#{i}]: must be a positive number"

  if meta.materialLibrary?
    unless Array.isArray meta.materialLibrary
      problems.push "meta_kirigami.materialLibrary: must be an array"
    else
      seenIds = new Set()
      for m, i in meta.materialLibrary
        unless m? and typeof m.id is 'string'
          problems.push "materialLibrary[#{i}]: must have a string id"
          continue
        if seenIds.has m.id
          problems.push "materialLibrary[#{i}]: duplicate id \"#{m.id}\""
        seenIds.add m.id

  problems

###
Remove the universal kirigami metadata block — downgrade path.
###
kirigami.strip = (file) ->
  return file unless file?
  delete file[kirigami.KEY]
  file
