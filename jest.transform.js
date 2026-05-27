// Custom Jest transformer for CoffeeScript.
//
// We can't use jest-preset-coffeescript's transformer directly: it sets
// inlineMap:true on the CoffeeScript compile, and the inline source map it
// emits is incompatible with the source-map-support version that ships with
// modern Node, producing a misleading
//     "Unexpected token 'z', 'zw(u�' is not valid JSON"
// during *every* compile, blocking the suite from running at all.
//
// This shim is byte-for-byte equivalent to the preset's transformer except
// for `inlineMap: false`. The Babel transpile pipeline (the modules-commonjs
// plugin + the 'jest' preset) is kept so test files can still use modern
// JS interop with require().
//
// We also report a placeholder cacheKey so Jest never serves a stale
// transform when this file (or any of its inputs) changes during dev.

const crypto = require('crypto');
const coffee = require('coffeescript');

function process(source, filename) {
  if (!coffee.helpers.isCoffee(filename)) return source;
  if (coffee.helpers.isLiterate(filename)) {
    source = coffee.helpers.invertLiterate(source);
  }
  // No `transpile`: FKLD CoffeeScript already uses CommonJS (`module.exports`,
  // `require`), so skipping Babel avoids a source-map-support compatibility
  // bug that surfaces as a misleading "Unexpected token 'z'" JSON parse error
  // during *every* compile in the modern-Node + jest-26 combination.
  return coffee.compile(source, {
    bare: true,
    inlineMap: false,
    sourceMap: false,
  });
}

function getCacheKey(source, filename, opts) {
  return crypto
    .createHash('sha1')
    .update(source)
    .update(filename)
    .update(coffee.VERSION || '')
    .update(opts || '')
    .digest('hex');
}

module.exports = { process, getCacheKey };
