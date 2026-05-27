# Types

`src/types.coffee` provides schema-level validation for every registered
FKLD key.

## Purpose

This layer answers a narrow question: does the value stored under this key
have the right structural shape?

It does not check the higher-level semantics of a cut subtype, molecule,
curvature class, or material library. Those checks live in the module-level
validators.

## Module Surface

- `SCHEMA`
- `validateKey(file, key)`
- `validateAll(file)`
- `getSchema(key)`
- `knownKeys()`

## Behavior

- `validateKey` checks a single FKLD key against the schema table.
- `validateAll` walks every `fkld:` key on the file and collects problems.
- `getSchema` returns the schema entry for a known key or `undefined`.
- `knownKeys` returns the registered keys in declaration order.

