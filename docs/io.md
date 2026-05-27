# IO

`src/io.coffee` handles parse, serialize, read, write, and validation flows
for FKLD files.

## Module Surface

- `parse(jsonString, options)`
- `serialize(file, options)`
- `readFile(path, options)`
- `writeFile(file, path, options)`
- `empty(options)`
- `validate(file)`
- `isFkld(file)`

## Options

- `validate: true | false`
- `stamp: true | false`
- `pretty: true | false`
- `creator: string`
- `frameClass: string`
- `unit: string`

## Behavior

- `parse` accepts JSON text and can validate the parsed object.
- `serialize` stamps `fkld:meta_fkldSpec` by default and pretty-prints by default.
- `empty` creates a minimal FKLD skeleton with `file_spec`, `file_creator`,
  `frame_classes`, `frame_unit`, and empty geometry arrays.
- `validate` combines structural checks, schema validation, and module-specific checks.
- `isFkld` is re-exported from `spec.isFkld`.

## Example

```coffeescript
file = FKLD.io.empty creator: 'MyTool'
json = FKLD.io.serialize file
parsed = FKLD.io.parse json, validate: true
```

