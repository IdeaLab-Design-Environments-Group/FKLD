FKLD = require '../..'
circuit = require '../../dist/extensions/circuit'

square = ->
  file = FKLD.io.empty()
  file.vertices_coords = [[0, 0], [10, 0], [10, 10], [0, 10]]
  file.edges_vertices = [[0, 1], [1, 2], [2, 3], [3, 0]]
  file.edges_assignment = ['B', 'B', 'B', 'B']
  file.faces_vertices = [[0, 1, 2, 3]]
  file

lamp = ->
  circuitSpec: circuit.VERSION
  parts: [{id: 'D1', footprint: 'LED_1206', face: 0, pos: [5, 5], rot: 90}]
  nets: [{name: 'PWR', color: '#e03131'}, {name: 'GND'}]
  pads: [{part: 'D1', pad: '1', net: 'GND'}, {part: 'D1', pad: '2', net: 'PWR'}]
  connectors: [{edge: 2, pins: 3}]
  params: {wHole: 9}
  routing: {router: 'chitos', result: {}}

describe 'circuit extension — outside the core', ->
  test 'the core does not export or register it', ->
    expect(FKLD.circuit).toBeUndefined()
    expect(FKLD.spec.lookupKey circuit.KEY).toBeUndefined()

  test 'its key is in the FKLD namespace', ->
    expect(FKLD.spec.isNamespacedKey circuit.KEY).toBe true

  undefined

describe 'circuit extension — get / set / strip', ->
  test 'comes back from a written file', ->
    file = circuit.set square(), lamp()
    read = FKLD.io.parse FKLD.io.serialize file
    expect(circuit.get read).toEqual lamp()
    expect(circuit.validate read).toEqual []

  test 'an empty block is valid', ->
    expect(circuit.validate circuit.set square(), circuit.empty()).toEqual []

  test 'a file without one is valid and gives null', ->
    expect(circuit.get square()).toBe null
    expect(circuit.validate square()).toEqual []

  test 'set refuses a block that does not fit the file, and leaves the file alone', ->
    file = square()
    block = lamp()
    block.parts[0].face = 1
    expect(-> circuit.set file, block).toThrow /parts\[0\]\.face/
    expect(circuit.get file).toBe null

  test 'strip leaves a plain FKLD file', ->
    file = circuit.strip circuit.set square(), lamp()
    expect(file).toEqual square()
    expect(FKLD.io.validate file).toEqual []

  undefined

describe 'circuit extension — validate', ->
  cases = [
    ['no version',            ((b) -> delete b.circuitSpec),            'circuitSpec: must be a version string']
    ['a later version',       ((b) -> b.circuitSpec = '0.2.0'),         'circuitSpec: is 0.2.0, this reader knows 0.1.0']
    ['parts not a list',      ((b) -> b.parts = {}; b.pads = []),       'parts: must be a list']
    ['a null net',            ((b) -> b.nets.push null),                'nets[2]: must be an object']
    ['a part without id',     ((b) -> b.parts.push {b.parts[0]..., id: ''}), 'parts[1].id: must be a name']
    ['a repeated part',       ((b) -> b.parts.push b.parts[0]),         'parts[1].id: "D1" is used twice']
    ['no footprint',          ((b) -> delete b.parts[0].footprint),     'parts[0].footprint: must be a name']
    ['a face past the end',   ((b) -> b.parts[0].face = 1),             'parts[0].face: must be a face index below 1']
    ['a short position',      ((b) -> b.parts[0].pos = [1]),            'parts[0].pos: must be 2 numbers']
    ['a turn that is text',   ((b) -> b.parts[0].rot = '90'),           'parts[0].rot: must be a number']
    ['a repeated net',        ((b) -> b.nets.push {name: 'PWR'}),       'nets[2].name: "PWR" is used twice']
    ['a colour not text',     ((b) -> b.nets[0].color = 3),             'nets[0].color: must be text']
    ['a pad of no part',      ((b) -> b.pads[0].part = 'D7'),           'pads[0].part: no part is called "D7"']
    ['a pad on no net',       ((b) -> b.pads[0].net = 'VCC'),           'pads[0].net: no net is called "VCC"']
    ['an unnamed pad',        ((b) -> b.pads[0].pad = ''),              'pads[0].pad: must be a name']
    ['a pad on two nets',     ((b) -> b.pads.push {part: 'D1', pad: '2', net: 'GND'}), 'pads[2]: pad 2 of D1 is listed twice']
    ['an edge past the end',  ((b) -> b.connectors[0].edge = 4),        'connectors[0].edge: must be an edge index below 4']
    ['an edge with two connectors', ((b) -> b.connectors.push {edge: 2, pins: 2}), 'connectors[1].edge: "2" is used twice']
    ['no pins',               ((b) -> b.connectors[0].pins = 0),        'connectors[0].pins: must be a whole number from 1']
    ['a param that is text',  ((b) -> b.params.wHole = '9'),            'params.wHole: must be a number']
    ['a routing of nobody',   ((b) -> delete b.routing.router),         'routing.router: must be a name']
    ['a routing without result', ((b) -> b.routing.result = null),      'routing.result: must be an object']
  ]
  test.each(cases) 'names %s', (_, change, problem) ->
    file = square()
    file[circuit.KEY] = lamp()
    change file[circuit.KEY]
    expect(circuit.validate file).toEqual ["meta_circuit.#{problem}"]

  undefined
