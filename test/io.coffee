FKLD = require '..'
{io, spec, cuts, molecules} = FKLD
fs   = require 'fs'
os   = require 'os'
path = require 'path'

describe 'FKLD io — parse / serialize round trip', ->
  test 'parse + serialize preserves every key', ->
    src =
      file_spec: 1
      vertices_coords: [[0,0,0],[1,0,0],[0,1,0]]
      edges_vertices: [[0,1],[1,2],[2,0]]
      edges_assignment: ['M','V','B']
    json = io.serialize src, stamp: false
    out = io.parse json
    expect(out.vertices_coords).toEqual src.vertices_coords
    expect(out.edges_vertices).toEqual src.edges_vertices
    expect(out.edges_assignment).toEqual src.edges_assignment

  test 'serialize stamps fkld:meta_fkldSpec by default', ->
    json = io.serialize {edges_vertices: []}
    out = JSON.parse json
    expect(out['fkld:meta_fkldSpec']).toBe spec.VERSION

  test 'serialize does NOT stamp when stamp: false', ->
    json = io.serialize {edges_vertices: []}, stamp: false
    out = JSON.parse json
    expect(out['fkld:meta_fkldSpec']).toBeUndefined()

  test 'pretty (default) produces multiline output', ->
    json = io.serialize {a: 1}
    expect(json).toMatch /\n/

  test 'pretty: false produces single-line output', ->
    json = io.serialize {a: 1}, pretty: false
    expect(json).not.toMatch /\n/

  undefined

describe 'FKLD io — parse error handling', ->
  test 'throws on non-string input', ->
    expect(-> io.parse 42).toThrow /JSON string/

  test 'throws on malformed JSON', ->
    expect(-> io.parse '{not valid}').toThrow()

  test 'throws on JSON that yields a non-object', ->
    expect(-> io.parse '42').toThrow /plain object/
    expect(-> io.parse '[1,2,3]').toThrow /plain object/

  undefined

describe 'FKLD io — empty', ->
  test 'returns a stamped, valid FOLD skeleton', ->
    f = io.empty()
    expect(f.file_spec).toBe 1
    expect(f.file_creator).toBe 'FKLD'
    expect(f.frame_classes).toContain 'creasePattern'
    expect(f.frame_unit).toBe 'mm'
    expect(spec.getStampedVersion f).toBe spec.VERSION

  test 'accepts custom creator and unit options', ->
    f = io.empty creator: 'AKDE', unit: 'cm', frameClass: 'foldedForm'
    expect(f.file_creator).toBe 'AKDE'
    expect(f.frame_unit).toBe 'cm'
    expect(f.frame_classes).toContain 'foldedForm'

  undefined

describe 'FKLD io — validate', ->
  test 'no problems on an empty skeleton', ->
    expect(io.validate io.empty()).toEqual []

  test 'flags parallel-array length mismatch', ->
    f = io.empty()
    f.edges_vertices = [[0,1]]
    f.edges_assignment = ['C']
    f['fkld:edges_cutType'] = ['major', 'minor']   # 2 entries but only 1 edge
    problems = io.validate f
    expect(problems.some (p) -> /length/.test p).toBe true

  test 'aggregates problems from every layer', ->
    f = io.empty()
    f.edges_vertices = [[0,1]]
    f.edges_assignment = ['M']
    f['fkld:edges_cutType'] = ['major']        # subtype on non-"C" edge
    f['fkld:edges_moleculeTheta'] = [Math.PI]  # boundary violation
    problems = io.validate f
    expect(problems.length).toBeGreaterThanOrEqual 2

  test 'safe on null / non-object', ->
    expect(io.validate null).toEqual ['file is null/undefined']
    expect(io.validate []).toEqual ['file is an array, expected object']

  undefined

describe 'FKLD io — readFile / writeFile round trip (Node fs)', ->
  test 'write then read yields equivalent file', ->
    tmp = path.join os.tmpdir(), "fkld-#{Date.now()}.fkld"
    src = io.empty()
    src.edges_vertices = [[0,1]]
    src.edges_assignment = ['M']
    molecules.setMolecule src, 0, theta: 0.5, width: 10
    io.writeFile src, tmp
    out = io.readFile tmp
    fs.unlinkSync tmp
    expect(out.edges_vertices).toEqual src.edges_vertices
    expect(out['fkld:edges_moleculeTheta']).toEqual src['fkld:edges_moleculeTheta']

  undefined

describe 'FKLD io — parse with validate option', ->
  test 'validate: true throws on a malformed file', ->
    bad = JSON.stringify
      vertices_coords: [[0,0,0]]
      edges_vertices: [[0,1]]
      edges_assignment: ['C']
      'fkld:edges_cutType': ['lollipop']    # invalid subtype
    expect(-> io.parse bad, validate: true).toThrow /validation failed/

  test 'validate: false (default) accepts a malformed file', ->
    bad = JSON.stringify
      'fkld:edges_cutType': ['lollipop']
    expect(-> io.parse bad).not.toThrow()

  undefined
