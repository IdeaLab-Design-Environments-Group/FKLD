FKLD = require '..'
{spec} = FKLD

describe 'FKLD spec — namespace + version', ->
  test 'NAMESPACE is the "fkld:" prefix', ->
    expect(spec.NAMESPACE).toBe 'fkld:'

  test 'VERSION is a semantic version string', ->
    expect(typeof spec.VERSION).toBe 'string'
    expect(spec.VERSION).toMatch /^\d+\.\d+\.\d+$/

  undefined

describe 'FKLD spec — KEYS registry', ->
  test 'every registered key uses the fkld: prefix', ->
    for entry in spec.KEYS
      expect(entry.key.startsWith(spec.NAMESPACE)).toBe true
    return

  test 'every entry has dim, type, describes fields', ->
    for entry in spec.KEYS
      expect(typeof entry.key).toBe 'string'
      expect(typeof entry.dim).toBe 'string'
      expect(typeof entry.type).toBe 'string'
      expect(typeof entry.describes).toBe 'string'
    return

  test 'keys are unique within the registry', ->
    seen = new Set()
    for entry in spec.KEYS
      expect(seen.has entry.key).toBe false
      seen.add entry.key
    return

  test 'each dim is one of the recognized scopes', ->
    validDims = ['file', 'frame', 'vertices', 'edges', 'faces']
    for entry in spec.KEYS
      expect(validDims).toContain entry.dim
    return

  test 'lookupKey returns the registry entry for a known key', ->
    e = spec.lookupKey 'fkld:edges_cutType'
    expect(e?).toBe true
    expect(e.dim).toBe 'edges'

  test 'lookupKey returns undefined for an unknown key', ->
    expect(spec.lookupKey 'fkld:does_not_exist').toBeUndefined()

  undefined

describe 'FKLD spec — isNamespacedKey', ->
  test 'true for any string starting with "fkld:"', ->
    expect(spec.isNamespacedKey 'fkld:edges_cutType').toBe true
    expect(spec.isNamespacedKey 'fkld:anything_at_all').toBe true

  test 'false for plain FOLD keys', ->
    expect(spec.isNamespacedKey 'edges_assignment').toBe false
    expect(spec.isNamespacedKey 'vertices_coords').toBe false
    expect(spec.isNamespacedKey 'file_spec').toBe false

  test 'false for non-string values', ->
    expect(spec.isNamespacedKey undefined).toBe false
    expect(spec.isNamespacedKey null).toBe false
    expect(spec.isNamespacedKey 42).toBe false
    expect(spec.isNamespacedKey {}).toBe false

  undefined

describe 'FKLD spec — isFkld + fkldKeys', ->
  foldOnly =
    edges_vertices: [[0,1]]
    edges_assignment: ['M']
  fkldFile =
    edges_vertices: [[0,1]]
    edges_assignment: ['C']
    'fkld:edges_cutType': ['major']

  test 'isFkld false for a plain FOLD file', ->
    expect(spec.isFkld foldOnly).toBe false

  test 'isFkld true once any fkld: key is present', ->
    expect(spec.isFkld fkldFile).toBe true

  test 'isFkld safe on null / undefined / non-object', ->
    expect(spec.isFkld null).toBe false
    expect(spec.isFkld undefined).toBe false
    expect(spec.isFkld 'string').toBe false
    expect(spec.isFkld 42).toBe false

  test 'fkldKeys returns only the namespaced keys present on the file', ->
    expect(spec.fkldKeys foldOnly).toEqual []
    expect(spec.fkldKeys fkldFile).toEqual ['fkld:edges_cutType']

  test 'fkldKeys returns [] for null/undefined', ->
    expect(spec.fkldKeys null).toEqual []
    expect(spec.fkldKeys undefined).toEqual []

  undefined

describe 'FKLD spec — stamp / getStampedVersion', ->
  test 'stamp records the current VERSION on the file', ->
    file = {}
    spec.stamp file
    expect(file['fkld:meta_fkldSpec']).toBe spec.VERSION

  test 'getStampedVersion reads the stamped value back', ->
    file = {}
    spec.stamp file
    expect(spec.getStampedVersion file).toBe spec.VERSION

  test 'getStampedVersion returns null when nothing is stamped', ->
    expect(spec.getStampedVersion {}).toBe null
    expect(spec.getStampedVersion null).toBe null

  undefined
