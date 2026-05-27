# FKLD Viewer

A single-file HTML viewer that mirrors the UX of
[`foldviewer.html`](https://edemaine.github.io/fold/examples/foldviewer.html)
from the FOLD reference repo, extended for FKLD's cut subtypes, molecule
metadata, vertex curvature, and architectural-kirigami sidebar.

```
examples/viewer/index.html
```

## Running it

The viewer is dependency-free and runs from a `file://` URL — no server
required:

```sh
open examples/viewer/index.html        # macOS
xdg-open examples/viewer/index.html    # Linux
start examples/viewer/index.html       # Windows
```

It auto-loads the bundled **AKDE square-pyramid** example on first open.

## Controls

The toolbar mirrors `foldviewer.html`'s vocabulary one-for-one and adds
three FKLD-specific toggles:

| Control | Behaviour |
|---|---|
| **Toggle:** `Faces` / `Edges` / `Vertices` / `Face Text` | Standard FOLD-viewer layer toggles |
| **Toggle:** `Cuts` | When on, `"C"`-assigned edges are coloured by their FKLD subtype (`major`/`minor`/`seam`/`dart`/`auxetic`/`vent`/`tab`/`perforation`). When off, all cuts render in plain red. |
| **Toggle:** `Molecules` | Overlays the per-edge θ value at each molecule edge's midpoint |
| **Toggle:** `Curvature` | Colours vertex dots by their `fkld:vertices_curvatureClass` (red = positive, blue = negative, white = flat, black = boundary) — only takes effect when Vertices are visible |
| **View:** `x` / `y` / `z` | Snaps the camera to look along the corresponding world axis (same convention as FOLD's viewer) |
| **Zoom:** `+` / `−` / `Fit` | Zoom step-in / step-out (× 1.25) and reset to the natural framing |
| **Example:** dropdown | Picks one of the bundled examples |
| **Import:** file picker | Loads a local `.fkld` / `.fold` / `.json` file |
| **Property:** dropdown + data preview | Lists every top-level key in the current file and shows its JSON value inline (mirrors FOLD's property explorer) |
| **Toggle sidebar** | Collapses the FKLD metadata sidebar to maximise the canvas |
| Mouse drag on canvas | Rotates the camera (FOLD-style) |
| Shift-drag / right-drag | Pans the camera in screen-space |
| Mouse wheel on canvas | Zooms in / out, anchored on the cursor position |
| Keyboard `+` / `−` / `0` | Zoom in / out / fit-to-view |

Drag-and-drop is also enabled: drop a `.fkld` file anywhere on the page to
load it.

## Bundled examples

The dropdown ships with one FKLD example and five FOLD upstream examples,
all **inlined into the HTML** so the viewer works from `file://`:

| Label | File | Class | Geometry |
|---|---|---|---|
| AKDE square pyramid | `examples/akde-square-pyramid.fkld` | FKLD | 2D, 28 V · 28 F · 56 E |
| Simple 3D fold | `examples/fold-upstream/simple.fold` | FOLD | 3D, 6 V · 4 F · 9 E |
| Box folding | `examples/fold-upstream/box.fold` | FOLD | 3D, 39 V · 42 F · 80 E |
| Square twist crease | `examples/fold-upstream/squaretwist.fold` | FOLD | 3D, 16 V · 9 F · 24 E |
| Diagonal CP | `examples/fold-upstream/diagonal-cp.fold` | FOLD | 2D, 4 V · 2 F · 5 E |
| Diagonal folded | `examples/fold-upstream/diagonal-folded.fold` | FOLD | 2D, 4 V · 2 F · 5 E |

The FOLD examples demonstrate that the FKLD viewer **renders plain FOLD
files unchanged** — FKLD is a strict superset, and the viewer falls back to
FOLD's edge-class colouring (M = red dashed, V = blue dashed, B = black,
F = grey) when no FKLD extensions are present.

## Edge styling

| Class | Style | Colour |
|---|---|---|
| Mountain (`M`) | long dashed | red `--mountain` |
| Valley (`V`) | short dashed | blue `--valley` |
| Facet (`F`) | thin solid | grey `--facet` |
| Boundary (`B`) | solid | black `--boundary` |
| Unassigned (`U`) | solid | grey `--unassigned` |
| Cut `major` | thick solid | dark red `--major` |
| Cut `minor` | thick solid | orange `--minor` |
| Cut `seam` | thick dashed | purple `--seam` |
| Cut `dart` | thick solid | green `--dart` |
| Cut `auxetic` | thick solid | teal `--auxetic` |
| Cut `vent` | thick solid | mustard `--vent` |
| Cut `tab` | thick solid | pink `--tab` |
| Cut `perforation` | thick dotted | red-orange `--perforation` |

Hover any edge to read the assignment, cut subtype, θ, w, and actuation
type in the SVG tooltip.

## Sidebar

The right-hand sidebar (320 px wide, toggleable) summarises every layer of
FKLD metadata:

| Section | Shows |
|---|---|
| File | `file_creator`, `frame_title`, `frame_unit`, `frame_attributes`, FKLD spec stamp |
| Topology | vertex / face / edge counts |
| Edge assignments | histogram over M / V / F / B / C / U / J |
| Cut subtypes | histogram over the eight FKLD cut intents |
| Vertex curvature | histogram over the four curvature classes |
| Molecules | edges with `θ + w` recorded, plus θ range |
| Materials | face count per `materialId` |
| Universal kirigami | full `fkld:meta_kirigami` block (pretty-printed JSON) |
| Architecture extension | full `fkld:meta_architecture` block (when present) |
| Validation | parallel-array length checks, cut-subtype sanity, θ / w bounds — mirrors `FKLD.io.validate` in pure browser JS |
| Legend | colour key for every edge class |

## Updating the embedded examples

Whenever you regenerate the AKDE example or pull in new FOLD upstream
fixtures, re-run the embed script:

```sh
npx coffee examples/scripts/build-akde-pyramid.coffee > examples/akde-square-pyramid.fkld
npx coffee examples/scripts/embed-example.coffee
```

The embed script does six surgical replacements (one per
`<script id="example-…" …>` tag in the viewer HTML) and reports the total
bytes inlined.

## Architecture vs. FOLD's foldviewer

| Aspect | FOLD `foldviewer.html` | FKLD `examples/viewer/index.html` |
|---|---|---|
| Source | requires `dist/fold.js` (browserify+coffeeify bundle) | self-contained — no bundler, no server |
| Rendering | calls `FOLD.viewer.addViewer(div, opts)` | inline JS, mirrors FOLD viewer's `model → project → draw` pipeline |
| Examples | XHR-fetched at runtime | embedded into `<script type="application/json">` tags |
| Edge classes | M / V / F / B / U / J | + eight FKLD cut subtypes |
| Sidebar | none — property explorer only | FKLD metadata, materials, validation pill |
| 3D rotation | mouse drag, X/Y/Z snap | mouse drag, X/Y/Z snap (same convention) |

The two viewers stay UX-compatible: anyone familiar with FOLD's foldviewer
can use FKLD's immediately. The added FKLD controls are unobtrusive
toggles in the same toolbar.
