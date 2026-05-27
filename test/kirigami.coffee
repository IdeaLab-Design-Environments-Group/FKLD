FKLD = require '..'
{kirigami} = FKLD

describe 'FKLD kirigami — KEY + enums', ->
  test 'KEY is fkld:meta_kirigami', ->
    expect(kirigami.KEY).toBe 'fkld:meta_kirigami'

  test 'SCALES spans nano → architectural', ->
    expect(kirigami.SCALES).toEqual ['nano', 'micro', 'meso', 'macro', 'architectural']

  test 'ACTUATIONS covers the standard kirigami stimuli', ->
    for required in ['manual','thermal','hygroscopic','magnetic','electrical','pneumatic','enzymatic','light','chemical','pressure','self']
      expect(kirigami.ACTUATIONS).toContain required
    return

  test 'FAB_METHODS spans hand-tools to nanolithography', ->
    for required in ['manual','laser','cnc','enzyme-cleavage','lithography','mems','nanolithography']
      expect(kirigami.FAB_METHODS).toContain required
    return

  test 'isValidScale / isValidActuation / isValidFabMethod', ->
    expect(kirigami.isValidScale 'meso').toBe true
    expect(kirigami.isValidScale 'galactic').toBe false
    expect(kirigami.isValidActuation 'enzymatic').toBe true
    expect(kirigami.isValidActuation 'wishful').toBe false
    expect(kirigami.isValidFabMethod 'enzyme-cleavage').toBe true
    expect(kirigami.isValidFabMethod 'wand-waving').toBe false

  undefined

describe 'FKLD kirigami — get / set', ->
  test 'set stores the block, get retrieves', ->
    f = {}
    meta =
      scale: 'meso'
      scaleMeters: 0.0001
      application: 'auxetic sheet'
      actuation: ['manual']
    kirigami.set f, meta
    expect(f['fkld:meta_kirigami']).toBe meta
    expect(kirigami.get f).toBe meta

  test 'get returns null when absent', ->
    expect(kirigami.get {}).toBe null
    expect(kirigami.get null).toBe null

  test 'set throws on unknown scale', ->
    expect(-> kirigami.set {}, scale: 'galactic').toThrow /scale/

  test 'set throws on non-array actuation', ->
    expect(-> kirigami.set {}, actuation: 'thermal').toThrow /array/

  test 'set throws on unknown actuation in array', ->
    expect(-> kirigami.set {}, actuation: ['thermal','wishful']).toThrow /Unknown actuation/

  test 'set throws on unknown fabrication.method', ->
    expect(-> kirigami.set {}, fabrication: {method: 'wand-waving'}).toThrow /fabrication method/

  undefined

describe 'FKLD kirigami — fabrication sub-block', ->
  test 'setFabrication creates and merges', ->
    f = {}
    kirigami.setFabrication f, method: 'laser', kerf: 0.1
    kirigami.setFabrication f, minFeature: 0.5
    fab = kirigami.getFabrication f
    expect(fab.method).toBe 'laser'
    expect(fab.kerf).toBe 0.1
    expect(fab.minFeature).toBe 0.5

  test 'setFabrication rejects unknown method', ->
    expect(-> kirigami.setFabrication {}, method: 'wand-waving').toThrow()

  test 'getFabrication returns null when absent', ->
    expect(kirigami.getFabrication {}).toBe null

  undefined

describe 'FKLD kirigami — material library', ->
  test 'addMaterial appends entries; getMaterial retrieves by id', ->
    f = {}
    kirigami.addMaterial f, {id: 'alu-1.0', E: 70000}
    kirigami.addMaterial f, {id: 'pp-0.8',  E: 1500}
    expect(kirigami.materials(f).length).toBe 2
    expect(kirigami.getMaterial(f, 'alu-1.0').E).toBe 70000

  test 'addMaterial rejects duplicate id', ->
    f = {}
    kirigami.addMaterial f, {id: 'a'}
    expect(-> kirigami.addMaterial f, {id: 'a'}).toThrow /already exists/

  test 'getMaterial / materials safe on empty file', ->
    expect(kirigami.getMaterial {}, 'a').toBe null
    expect(kirigami.materials {}).toEqual []

  undefined

describe 'FKLD kirigami — validate', ->
  test 'happy path — well-formed meta with all fields', ->
    f = {}
    kirigami.set f,
      scale: 'macro'
      scaleMeters: 0.001
      application: 'responsive surface'
      actuation: ['thermal', 'manual']
      fabrication: { method: 'laser', kerf: 0.1, minFeature: 0.5, maxSheetSize: [600, 300] }
    kirigami.addMaterial f, {id: 'bristol-250'}
    expect(kirigami.validate f).toEqual []

  test 'no problems when block is absent', ->
    expect(kirigami.validate {}).toEqual []

  test 'flags non-positive scaleMeters', ->
    f = {'fkld:meta_kirigami': {scaleMeters: 0}}
    problems = kirigami.validate f
    expect(problems[0]).toMatch /scaleMeters/

  test 'flags negative fabrication.kerf', ->
    f = {'fkld:meta_kirigami': {fabrication: {kerf: -0.1}}}
    problems = kirigami.validate f
    expect(problems[0]).toMatch /kerf/

  test 'flags malformed maxSheetSize', ->
    f = {'fkld:meta_kirigami': {fabrication: {maxSheetSize: [600]}}}
    problems = kirigami.validate f
    expect(problems[0]).toMatch /maxSheetSize/

  test 'flags duplicate ids in materialLibrary', ->
    f = {'fkld:meta_kirigami': {materialLibrary: [{id: 'a'}, {id: 'a'}]}}
    problems = kirigami.validate f
    expect(problems[0]).toMatch /duplicate id/

  undefined

describe 'FKLD kirigami — strip', ->
  test 'removes the universal block', ->
    f = {}
    kirigami.set f, scale: 'meso'
    kirigami.strip f
    expect(kirigami.get f).toBe null

  undefined
