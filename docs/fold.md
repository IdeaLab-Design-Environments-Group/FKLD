# Vendored FOLD

The `src/fold/` subtree is vendored from the upstream
[FOLD](https://github.com/edemaine/fold) project and kept byte-identical with
its source.

## Included Sources

- `geom.coffee`
- `filter.coffee`
- `convert.coffee`
- `file.coffee`
- `viewer.coffee`
- `oripa.coffee`

## Included Docs

- `src/fold/doc/spec.md`
- `src/fold/doc/api.md`

## Why It Exists Here

- FKLD reuses the FOLD geometry and file-format machinery unchanged.
- Vendoring keeps the source tree self-contained and avoids depending on the
  upstream package at runtime.
- The FKLD modules wrap and extend the vendored code rather than editing it.

## License

The vendored FOLD code remains MIT-licensed under `LICENSE-FOLD`.
