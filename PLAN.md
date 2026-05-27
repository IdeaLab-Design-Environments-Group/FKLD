# FKLD Development Plan — Part I (Steps 1–20)

This is the FKLD-specific portion of the larger
[AtoK 120-step plan](../AKDE/AtoK.md) for transforming AKDE into a full
architectural Kirigamizer. Part I (this document) originally defined the
**file format and the CoffeeScript reference library**. The repo currently
contains the implemented FKLD modules described in
[`README.md`](README.md) and [`FKLD-SPEC.md`](FKLD-SPEC.md); the remaining
steps below are the longer-term roadmap.

---

## Foundations

**Goal:** A file format and library that captures every artefact an
architectural kirigami design needs — geometry, molecule parameters, cut
intents, materials, structural loads, fabrication profile — while remaining a
strict superset of FOLD so the existing origami software ecosystem keeps
working without modification.

**Not the goal:** A new origami file format. FOLD already handles paper
folding well. FKLD only adds what FOLD lacks for *kirigami architecture*.

**Foundation papers (cited throughout as [T], [DT], [LS], [FOLD]):**

- **[T]** Tachi, "Architectural Origami" lecture (L23) — Origamizer tucking
  molecules, freeform origami constraints, rigid origami simulation
- **[DT]** Demaine & Tachi, "Origamizer: A Practical Algorithm for Folding Any
  Polyhedron" (SoCG 2017, CC-BY) — tuck proxy, waffle, Voronoi layout,
  pocket squashing
- **[LS]** Liu, Chuang, Sang & Sabin, "Programmable Kirigami" (DETC2019-97557)
  — inverse/forward kirigami workflow, FEA feedback, auxetic cells,
  responsive modules
- **[FOLD]** Demaine, Ku & Lang, FOLD file format (MIT license) — the parent
  format FKLD extends

**Why CoffeeScript:** FOLD is written in CoffeeScript with Jest +
`jest-preset-coffeescript`. FKLD matches this toolchain exactly so the two
codebases interoperate at the *source* level — tests can `require '..'` the
same way, edge-case handling stays consistent, and bug fixes/PRs can flow
between projects with minimal translation.

**Current repo layout:**

```
src/
  index.coffee         — barrel re-exporting the modules below
  spec.coffee          — Step 1: namespace, key registry, version
  cuts.coffee          — Step 2: edge cut subtypes
  molecules.coffee     — Step 3: per-edge molecule metadata
  curvature.coffee     — Step 4: vertex curvature classification
  materials.coffee     — Step 5: face material / structural metadata
  architecture.coffee  — file-level architectural context
  types.coffee         — programmatic schema
  io.coffee            — parser / serializer / validation pipeline
  bridge.coffee        — FoldNet ↔ FKLD adapter
  filter.coffee        — cut filters, FOLD compatibility
test/
  spec.coffee, cuts.coffee, molecules.coffee, curvature.coffee, materials.coffee
examples/
  fold-upstream/       — upstream FOLD fixtures used for interop tests
FKLD-SPEC.md           — human-readable spec
PLAN.md                — this file
README.md              — current usage overview
```

---

## Step 1 — Define the FKLD namespace prefix

Create `src/spec.coffee`. All FKLD-specific keys use the prefix `fkld:`
following FOLD's extension convention (custom keys with a colon-separated
namespace are ignored by standard parsers). Document the namespace in a
`FKLD-SPEC.md` file alongside.

Keys to register up front (later steps add more):
`fkld:edges_cutType`, `fkld:edges_moleculeTheta`, `fkld:edges_moleculeWidth`,
`fkld:vertices_curvatureClass`, `fkld:faces_materialId`,
`fkld:meta_architecture`.

The module exports `VERSION`, `NAMESPACE`, `KEYS` (the registry), plus
helpers `isNamespacedKey`, `isFkld`, `fkldKeys`, `lookupKey`, `stamp`,
`getStampedVersion`.

---

## Step 2 — Define FKLD edge cut subtypes

FOLD has a single `"C"` assignment for cuts. Kirigami architecture needs to
distinguish cut *intent*:

```coffee
CUT_TYPES = [
  'major'    # vertex hole (angle-defect relief at positive curvature)
  'minor'    # molecule dart-mouth (tuck clearance slit)
  'seam'     # layout split (surface unfolded across multiple sheets)
  'dart'     # negative-curvature wedge removal
  'auxetic'  # mechanical/Poisson cut, not geometric relief
  'vent'     # ventilation / daylighting / drainage opening
  'tab'      # alignment/assembly tab (flap left after cutting)
]
```

Store in `fkld:edges_cutType` parallel to `edges_assignment`. Each cut
subtype implies different fabrication rules (kerf compensation, edge
finishing) and different structural treatment (load-bearing or relief).

Module: `src/cuts.coffee` exporting `CUT_TYPES`, `getCutType`, `setCutType`,
filter helpers (`majorCuts`, `minorCuts`, ...), `validate`, `stripSubtypes`
(downgrade FKLD subtypes to plain FOLD `"C"` for tools that don't understand
them).

---

## Step 3 — Define FKLD molecule metadata per edge

For every edge that belongs to a Tachi-style tucking molecule, store:

```coffee
'fkld:edges_moleculeTheta'  # θ(i,j) — molecule opening angle (rad)
'fkld:edges_moleculeWidth'  # w(i,j) — molecule width (frame_unit)
'fkld:edges_moleculeDepth'  # tuck depth behind the face (frame_unit)
'fkld:edges_dihedralTarget' # target dihedral γ(i,j) when fully folded (rad)
```

These are Tachi's per-edge parameters [T, Lecture slide 16] generalized from
AKDE's current uniform θ and w. Edges with no molecule (boundary, plain
crease, or cut) carry `null` in these arrays so the parallel-array discipline
holds.

Module: `src/molecules.coffee` exporting `getMolecule`, `setMolecule`,
`moleculeEdges`, `validate` (checks `-π < θ < π`, `w ≥ 0`, depth ≥ 0).

---

## Step 4 — Define FKLD vertex curvature classification

For every vertex, store:

```coffee
'fkld:vertices_curvatureClass'  # 'positive' | 'negative' | 'flat' | 'boundary'
'fkld:vertices_angleDefect'     # G_v = 2π − Σθ_face (rad), signed
'fkld:vertices_reliefStrategy'  # 'molecule' | 'cut' | 'hybrid' | 'none'
```

This is the key divergence from origami: origami forces all vertices to use
molecules (tucking). Kirigami allows cuts at negative-curvature vertices
[LS §3.1] — the relief strategy field records which approach the designer
chose for each vertex.

Module: `src/curvature.coffee` exporting `CURVATURE_CLASSES`,
`RELIEF_STRATEGIES`, `classifyByDefect`, `getVertex`, `setVertex`,
`positiveVertices`, `negativeVertices`, `boundaryVertices`, `validate`.

---

## Step 5 — Define FKLD face material and structural metadata

```coffee
'fkld:faces_materialId'      # identifier into the material library
'fkld:faces_thickness'       # T — can override the material default (frame_unit)
'fkld:faces_structuralRole'  # 'skin' | 'rib' | 'reinforcement' | 'sacrificial'
'fkld:faces_panelId'         # fabrication grouping — which sheet/panel
```

Architecture needs heterogeneous materials — a roof panel might be 3 mm
aluminum while a vent flap is 0.5 mm polypropylene. The `structuralRole`
field carries the designer's intent about how each face participates in the
load path; downstream analysis (Part IV of AtoK) uses this to know which
faces matter for stiffness vs. just enclosure.

Module: `src/materials.coffee` exporting `STRUCTURAL_ROLES`, `getFaceMaterial`,
`setFaceMaterial`, `facesByRole`, `facesByPanel`, `validate`.

---

## Step 6 — Define FKLD architecture metadata block

Top-level metadata for the architectural context, stored at the file root
(not per-frame, since it describes the *project* not any single fold state):

```coffee
'fkld:meta_architecture':
  targetUse: 'roof' | 'facade' | 'pavilion' | 'partition' | 'canopy' | 'furniture'
  siteLocation: { lat, lng, elevation }
  designLoads:
    deadLoad: number       # kN/m² (self-weight)
    liveLoad: number       # kN/m² (occupancy/snow)
    windPressure: number   # kN/m² (design wind)
  materialLibrary: [...]   # array of MaterialDef objects
  scaleMeters: number      # real-world scale (1 frame unit = X metres)
  buildMethod: 'laser' | 'cnc' | 'waterjet' | 'cricut' | 'manual'
```

Module: `src/architecture.coffee`. Holds the design intent that drives the
later analysis stages (solar shading, structural check, drainage). Cleanly
optional — files without this block still describe a valid kirigami.

---

## Step 7 — Define the FKLD schema programmatically

Create `src/types.coffee` — runtime-checkable type descriptors for every
FKLD key (since CoffeeScript has no compile-time types, the equivalent role
is filled by a schema object that validators consume). Each entry mirrors
the `spec.KEYS` registry but adds the value constructor (`Number`, `String`,
`Array`, `Object`) and per-element constraints.

This is what lets `validate.coffee` (Step 17) check an arbitrary parsed JSON
file against the FKLD spec without hand-coded per-key validators.

---

## Step 8 — Implement the FKLD parser + serializer

Create `src/io.coffee`. Parse `.fold` / `.fkld` JSON files. Validate against
the FOLD spec (vertices_coords length matches, edges_vertices references
valid indices, etc.). Round-trip: parse → internal representation → serialize
without data loss.

Uses the MIT-licensed `fold` npm package (declared as a peer dependency) for
the FOLD baseline; FKLD owns only the namespaced extensions.

Functions: `parse(jsonString)`, `parseFile(filename)`, `serialize(file)`,
`writeFile(file, filename)`.

---

## Step 9 — Bridge FoldNet ↔ FKLD

Create `src/bridge.coffee`. Two conversion functions for AKDE consumers:

- `foldNetToFkld(net, state)` — export AKDE's internal `FoldNet`
  (struct-of-arrays, `Vec3`) to an FKLD file (parallel arrays, `[x,y,z]`).
- `fkldToFoldNet(file)` — import an external FKLD or FOLD file into the
  simulation mesh.

This is the only module that has explicit knowledge of AKDE's runtime
shapes; everything else in FKLD is dependency-free.

---

## Step 10 — Map AKDE EdgeAssignment to FOLD edges_assignment

AKDE uses `'M' | 'V' | 'F' | 'B' | 'C'`. FOLD uses the same alphabet plus
`'U'` (unassigned). Map directly:

| AKDE | FOLD | FKLD extension |
|------|------|----------------|
| `'M'`  | `'M'`  | — |
| `'V'`  | `'V'`  | — |
| `'F'`  | `'F'`  | — |
| `'B'`  | `'B'`  | — |
| `'C'`  | `'C'`  | `fkld:edges_cutType` distinguishes major/minor/seam/dart/... |

FOLD's `filter.splitCuts` converts `'C'`→`'B'` for tools that can't handle
cuts. FKLD preserves `'C'` with rich subtypes; `cuts.stripSubtypes` is the
downgrade path.

Code path lives in `src/filter.coffee`, parallel to FOLD's own
`filter.coffee` and consuming it directly via `require 'fold'`.

---

## Step 11 — Implement FKLD import in the AKDE UI

Add a "Load .fold / .fkld" button to the AKDE app header (next to Export).
On file load:

1. Parse JSON via `FKLD.io.parse`
2. Detect FKLD vs. plain FOLD via `FKLD.spec.isFkld`
3. Convert to AKDE's FoldNet via `FKLD.bridge.fkldToFoldNet`
4. Populate the pattern canvas with the 2D layout (if `vertices_coords` is 2D)
5. Populate the sim modal with the 3D folded state (if a folded frame exists)

This step lives in AKDE, not FKLD, but it consumes FKLD's exports.

---

## Step 12 — Implement FKLD export alongside SVG

Extend AKDE's ExportModal to offer `.fkld` download in addition to the
existing SVG/ZIP. The FKLD file captures everything the SVG does (cut vs.
score layers) plus the topology, molecule parameters, material assignments,
and structural metadata — so a roundtrip preserves design intent that SVG
loses.

Like Step 11, this lives in AKDE but consumes FKLD.

---

## Step 13 — Add multi-frame support

FOLD supports multiple "frames" — different states of the same mesh. FKLD
uses the same mechanism, with a recommended convention for kirigami
architecture:

- **Frame 0:** flat crease+cut pattern (2D coords) — what the laser cuts
- **Frame 1:** target 3D surface (the goal mesh from CAD)
- **Frame 2:** simulated folded state (output of the bar-and-hinge solver)
- **Frame 3+:** intermediate fold states (deployment animation keyframes)

This enables round-tripping between design and simulation, and lets the
deployment-sequence planner (AtoK Step 63) store its intermediate states in
the same file as the design itself.

---

## Step 14 — Define FKLD stacking order for kirigami

FOLD has `faceOrders` for overlapping faces in flat-folded states. Extend
for kirigami: when molecules tuck, faces stack in a specific tuck group.
Add:

```coffee
'fkld:faceOrders_tuckGroup'  # which molecule tuck each overlap belongs to
```

This matters for fabrication: the stacking order determines which layers
are physically accessible for adhesive or mechanical fastening. The tuck
group also helps the assembly-instruction generator (AtoK Step 106)
identify which folds happen together.

---

## Step 15 — Implement the material library as an FKLD resource

Create `src/materials-library.coffee` with built-in architectural materials:

```coffee
MATERIALS = [
  { id: 'bristol-250',  name: 'Bristol Board 250 gsm',
    E: 4500,    sigmaY: 35,  thickness: 0.31, density: 800,  bendRadius: 1.5 }
  { id: 'pp-0.8',       name: 'Polypropylene 0.8 mm',
    E: 1500,    sigmaY: 35,  thickness: 0.8,  density: 900,  bendRadius: 3.0 }
  { id: 'alu-1.0',      name: 'Aluminum 5052-H32 1 mm',
    E: 70000,   sigmaY: 193, thickness: 1.0,  density: 2680, bendRadius: 2.0 }
  { id: 'steel-0.5',    name: 'Galvanized Steel 0.5 mm',
    E: 200000,  sigmaY: 250, thickness: 0.5,  density: 7850, bendRadius: 1.5 }
  { id: 'ply-3',        name: 'Birch Plywood 3 mm',
    E: 12000,   sigmaY: 40,  thickness: 3.0,  density: 680,  bendRadius: 15.0 }
  { id: 'coroplast-4',  name: 'Corrugated PP 4 mm',
    E: 1200,    sigmaY: 20,  thickness: 4.0,  density: 450,  bendRadius: 8.0 }
]
```

Each material carries Young's modulus E (MPa), yield stress σ_y (MPa),
density (kg/m³), and minimum bend radius (mm) — all needed for structural
and fabrication feasibility checks (AtoK Steps 68–74).

---

## Step 16 — Implement fabrication method profiles

Create `src/fabrication.coffee` — profiles for each cutting method:

```coffee
FabProfile =
  id: 'cricut' | 'laser' | 'cnc' | 'waterjet' | 'manual'
  name: string
  kerf: number              # cut width (mm)
  minFeature: number        # smallest cut/slot (mm)
  maxSheetSize: [w, h]      # mm
  supportedMaterials: [...]
  cutFileFormat: 'svg' | 'dxf' | 'gcode'
  scoreSupported: boolean
```

Profiles ship for Cricut (current AKDE export target), laser cutter, CNC
router, waterjet, and manual (knife/scoring board). The fabrication profile
combined with the material gates which exports are valid.

---

## Step 17 — Add the FKLD validation layer

Create `src/validate.coffee`. Validates a FKLD file beyond FOLD's structural
rules:

- All `fkld:edges_cutType` entries match a `'C'`-assigned edge (Step 2)
- Molecule θ and w satisfy Tachi's Eqs (1)–(4) at every vertex [T]
- Material thickness is consistent with molecule geometry (`r_apex ≤ 0.4·s`)
- No face area is below the fabrication minimum feature size
- Stacking order is physically consistent (no impossible overlaps)
- Architecture metadata is internally consistent (loads positive, scale > 0)

Returns an array of problem strings; empty means valid. The aim is "useful
diagnostics" not "throw on first error" — the architect needs to see *all*
violations at once.

---

## Step 18 — Implement FKLD diff/merge for design iteration

Create `src/diff.coffee`. When the architect adjusts the pattern (moves a
vertex, changes a cut, swaps a material), compute a minimal diff against
the previous FKLD state. This enables undo/redo and version history without
storing full snapshots.

A diff is a list of `(path, oldValue, newValue)` tuples where `path` is a
key + index (`['fkld:edges_cutType', 17]`). Applying a diff is reversible.

---

## Step 19 — Test FKLD round-trip with existing AKDE patterns

Write tests in `test/`: generate a pyramid pattern (N=4, N=6) with the
current AKDE pipeline, export to FKLD via `bridge.foldNetToFkld`, re-import
via `bridge.fkldToFoldNet`, and verify the FoldNet is identical (vertex
positions, edge assignments, molecule parameters, cut subtypes).

This is the regression gate before any later step ships — FKLD has done its
job if and only if AKDE patterns survive the round-trip exactly.

---

## Step 20 — Test FKLD interop with external FOLD files

Download example `.fold` files from the FOLD repo (`examples/box.fold`,
`examples/diagonal-cp.fold`, `examples/squaretwist.fold`). Import them into
AKDE via `FKLD.bridge.fkldToFoldNet`. Verify that:

- Standard FOLD files load without errors (FKLD keys are simply absent)
- Edge assignments render correctly on AKDE's pattern canvas
- The sim modal can fold the mesh (even without FKLD metadata, using sensible
  defaults — uniform material, no cuts, no architectural context)

This proves the "FKLD is a superset of FOLD" claim materially: anything that
works in a FOLD pipeline works in the FKLD pipeline unchanged.

---

## What comes after Step 20

Steps 21–120 live in [AtoK.md](../AKDE/AtoK.md). They build the
**geometry engine** (Part II), **inverse process** (Part III), **forward
process** (Part IV), **architectural integration** (Part V), and
**fabrication + digital twin** (Part VI) — all consuming FKLD as the data
interchange format defined here.

The FKLD repo stays focused on Part I (the format and library). It will
gain new modules over time only when the format itself needs to grow (a new
edge subtype, a new vertex classification, etc.), not when AKDE adds a new
analysis or export feature.
