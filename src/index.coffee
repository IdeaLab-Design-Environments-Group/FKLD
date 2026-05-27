###
FKLD — Flexible Kirigami List Datastructure.

A file format and JavaScript library for representing kirigami patterns with
architectural metadata. FKLD is a strict superset of FOLD: every FKLD file is
a valid FOLD file with additional `fkld:`-namespaced keys, so origami software
can read FKLD files (ignoring the extras) and FKLD-aware software can
seamlessly consume FOLD files.

This barrel re-exports two layers:

  1. Vendored FOLD modules (src/fold/*) — byte-identical with upstream FOLD.
     Reached via FKLD.geom, FKLD.filter, FKLD.convert, FKLD.file, FKLD.viewer.
     These provide the geometry primitives, parallel-array discipline, and
     SVG rendering that FKLD inherits unchanged.

  2. FKLD extensions (src/*) — kirigami- and architecture-specific modules
     defined in PLAN.md Steps 1–20. Reached via FKLD.spec, FKLD.cuts, etc.

The two layers compose: FKLD.filter.cutEdges(file) returns every "C" edge
(FOLD's view); FKLD.cuts.majorCuts(file) returns only the "C" edges marked
with cut subtype "major" (FKLD's refinement).
###

module.exports =
  # --- Vendored FOLD library (MIT — Demaine, Ku, Lang) ---------------------
  # The vendored modules are reachable directly under their FOLD names.
  # `filter` is composed below — FKLD's wrapper re-exports every FOLD
  # filter function plus the cut-subtype refinements.
  geom:    require './fold/geom'
  convert: require './fold/convert'
  file:    require './fold/file'
  viewer:  require './fold/viewer'

  # --- FKLD extensions -----------------------------------------------------
  # Universal kirigami layer
  spec:         require './spec'
  cuts:         require './cuts'
  molecules:    require './molecules'
  curvature:    require './curvature'
  materials:    require './materials'
  actuation:    require './actuation'
  kirigami:     require './kirigami'        # universal metadata
  # Optional application-specific extensions
  architecture: require './architecture'    # OPTIONAL — building-scale extras
  # Format infrastructure
  types:        require './types'
  io:           require './io'
  bridge:       require './bridge'
  filter:       require './filter'          # composed: FOLD filter + FKLD subtype filters
