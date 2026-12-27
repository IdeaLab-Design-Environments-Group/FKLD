# Circuit extension

Stores electronics on a kirigami pattern: parts, nets, which pad is on which
net, connectors between faces and, if wanted, a finished routing. It is not part
of the FKLD core. The core does not load it, and `FKLD.io.validate` does not know
its key.

```js
const circuit = require('fkld/dist/extensions/circuit')

circuit.set(file, {
  ...circuit.empty(),
  parts: [{ id: 'D1', footprint: 'LED_1206', face: 0, pos: [12, 8], rot: 90 }],
  nets: [{ name: 'PWR', color: '#e03131' }],
  pads: [{ part: 'D1', pad: '2', net: 'PWR' }],
})
circuit.validate(file)   // [] or a list of problems
```

## `fkld:meta_circuit`

One object at file level.

| Field | Value |
|---|---|
| `circuitSpec` | version of this extension, `"0.1.0"` |
| `parts` | `{ id, footprint, face, pos, rot }`. `id` is unique. `footprint` is a KiCad footprint name. `face` indexes `faces_vertices`. `pos` is on the flat pattern, in `frame_unit`. `rot` is degrees anticlockwise |
| `nets` | `{ name, color? }`. `name` is unique, `color` is a CSS colour |
| `pads` | `{ part, pad, net }`. Every pad of the part with that name is on the net. Pads not listed are not connected |
| `connectors` | `{ edge, pins }`. A connector of a chosen size across the joint at `edge`, an index into `edges_vertices`. Where two edges meet only when folded, either of them names the joint. Joints not listed are left to the router |
| `params` | optional, numbers by name, settings for the router |
| `routing` | optional, `{ router, result }`. `router` names the program that made `result`, whose shape is up to that program. Remove it when anything else in the file changes |

## Functions

- `KEY`, `VERSION`
- `empty()` returns a block without parts
- `get(file)` returns the block or `null`
- `set(file, block)` checks the block against the file's faces and edges, then stores it
- `strip(file)` removes it
- `validate(file)` returns the problems, none for a file without the block

`npm run build` compiles `index.coffee` into `dist/extensions/circuit/`, which is
committed so that the extension can be used straight from GitHub.
