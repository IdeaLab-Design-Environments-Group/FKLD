FKLD = require '..'
{architecture, kirigami} = FKLD

describe 'FKLD architecture — narrowed scope (post-refactor)', ->
  test 'KEY is fkld:meta_architecture', ->
    expect(architecture.KEY).toBe 'fkld:meta_architecture'

  test 'exposes only architecture-specific enums (TARGET_USES)', ->
    expect(architecture.TARGET_USES).toEqual [
      'roof', 'facade', 'pavilion', 'partition', 'canopy', 'furniture'
    ]

  test 'no longer owns BUILD_METHODS — universal layer does', ->
    expect(architecture.BUILD_METHODS).toBeUndefined()
    # buildMethods live on kirigami.FAB_METHODS now
    expect(kirigami.FAB_METHODS).toContain 'laser'

  test 'no longer owns material library — universal layer does', ->
    expect(architecture.addMaterial).toBeUndefined()
    expect(architecture.getMaterial).toBeUndefined()
    expect(architecture.materials).toBeUndefined()

  test 'isValidTargetUse works', ->
    expect(architecture.isValidTargetUse 'roof').toBe true
    expect(architecture.isValidTargetUse 'submarine').toBe false

  undefined

describe 'FKLD architecture — get / set', ->
  test 'set stores the block, get retrieves', ->
    f = {}
    meta =
      targetUse: 'pavilion'
      siteLocation: {lat: 41, lng: 29, elevation: 100}
      designLoads:  {deadLoad: 0.3, liveLoad: 0.5, windPressure: 0.4}
    architecture.set f, meta
    expect(architecture.get f).toBe meta

  test 'get returns null when absent', ->
    expect(architecture.get {}).toBe null
    expect(architecture.get null).toBe null

  test 'set throws on unknown targetUse', ->
    expect(-> architecture.set {}, targetUse: 'submarine').toThrow /targetUse/

  test 'set throws on null meta', ->
    expect(-> architecture.set {}, null).toThrow /meta object/

  undefined

describe 'FKLD architecture — validate', ->
  test 'happy path: no problems on well-formed meta', ->
    f = {}
    architecture.set f,
      targetUse: 'roof'
      siteLocation: {lat: 41, lng: 29, elevation: 100}
      designLoads:  {deadLoad: 0.3, liveLoad: 0.5, windPressure: 0.4}
    expect(architecture.validate f).toEqual []

  test 'no problems when meta block is absent', ->
    expect(architecture.validate {}).toEqual []

  test 'flags out-of-range latitude', ->
    f = {'fkld:meta_architecture': {siteLocation: {lat: 95}}}
    expect(architecture.validate(f)[0]).toMatch /lat/

  test 'flags out-of-range longitude', ->
    f = {'fkld:meta_architecture': {siteLocation: {lng: -190}}}
    expect(architecture.validate(f)[0]).toMatch /lng/

  test 'flags negative design load', ->
    f = {'fkld:meta_architecture': {designLoads: {deadLoad: -0.5}}}
    expect(architecture.validate(f)[0]).toMatch /deadLoad/

  test 'allows zero design load', ->
    f = {'fkld:meta_architecture': {designLoads: {deadLoad: 0, liveLoad: 0, windPressure: 0}}}
    expect(architecture.validate f).toEqual []

  undefined

describe 'FKLD architecture — strip', ->
  test 'removes the meta block', ->
    f = {}
    architecture.set f, targetUse: 'roof'
    architecture.strip f
    expect(architecture.get f).toBe null

  undefined
