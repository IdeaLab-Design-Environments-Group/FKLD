###
embed-example.coffee
====================

Inlines the bundled FKLD and FOLD example files into the viewer HTML so the
viewer can render them from a file:// URL without a server. Run after
regenerating the AKDE example:

  npx coffee examples/scripts/build-akde-pyramid.coffee > examples/akde-square-pyramid.fkld
  npx coffee examples/scripts/embed-example.coffee

Each example is dropped into the corresponding `<script id="example-…" …>`
tag in examples/viewer/index.html. The viewer's bootstrap code then reads
`script[id^="example-"]` to populate the in-memory EMBEDDED dict.

Mapping example-id → file path:
###

fs   = require 'fs'
path = require 'path'

root = path.join __dirname, '..', '..'

# id → file (relative to repo root)
EXAMPLES =
  'akde-square-pyramid': 'examples/akde-square-pyramid.fkld'
  'simple':              'examples/fold-upstream/simple.fold'
  'box':                 'examples/fold-upstream/box.fold'
  'squaretwist':         'examples/fold-upstream/squaretwist.fold'
  'diagonal-cp':         'examples/fold-upstream/diagonal-cp.fold'
  'diagonal-folded':     'examples/fold-upstream/diagonal-folded.fold'

htmlFile = path.join root, 'examples', 'viewer', 'index.html'
html = fs.readFileSync htmlFile, 'utf8'
totalBytes = 0
embedded = 0
missing = []

for id, rel of EXAMPLES
  abs = path.join root, rel
  unless fs.existsSync abs
    missing.push rel
    continue
  body = fs.readFileSync(abs, 'utf8').trim()
  re = new RegExp "(<script id=\"example-#{id}\"[^>]*>)([\\s\\S]*?)(</script>)"
  unless re.test html
    throw new Error "Could not find <script id=\"example-#{id}\"> tag in viewer HTML"
  html = html.replace re, "$1\n#{body}\n$3"
  totalBytes += body.length
  embedded += 1

fs.writeFileSync htmlFile, html
console.log "Embedded #{embedded}/#{Object.keys(EXAMPLES).length} examples (#{totalBytes} bytes) into examples/viewer/index.html"
if missing.length > 0
  console.log "  (skipped missing: #{missing.join ', '})"
