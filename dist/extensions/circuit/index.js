  /*
  FKLD circuit extension (optional, not part of the core).

  Stores the electronics that sit on a pattern in one file-level block,
  `fkld:meta_circuit`. The core neither loads nor requires this module, and files
  with the block stay valid FOLD. See README.md for the fields.
  */
var circuit, isIndex, isName, isNumber, isObject, problemsOf,
  hasProp = {}.hasOwnProperty;

circuit = exports;

circuit.KEY = 'fkld:meta_circuit';

circuit.VERSION = '0.1.0';

isObject = function(v) {
  return (v != null) && typeof v === 'object' && !Array.isArray(v);
};

isName = function(v) {
  return typeof v === 'string' && v !== '';
};

isNumber = function(v) {
  return typeof v === 'number' && isFinite(v);
};

isIndex = function(v, count) {
  return Number.isInteger(v) && v >= 0 && ((count == null) || v < count);
};

circuit.empty = function() {
  return {
    circuitSpec: circuit.VERSION,
    parts: [],
    nets: [],
    pads: [],
    connectors: []
  };
};

circuit.get = function(file) {
  var ref;
  return (ref = file != null ? file[circuit.KEY] : void 0) != null ? ref : null;
};

/*
Set the block on `file`. Throws if it is not valid for the file's geometry.
*/
circuit.set = function(file, block) {
  var problems;
  if (!isObject(file)) {
    throw new Error('circuit.set requires a file object');
  }
  problems = problemsOf(file, block);
  if (problems.length > 0) {
    throw new Error(`Invalid circuit:\n  ${problems.join('\n  ')}`);
  }
  file[circuit.KEY] = block;
  return file;
};

circuit.strip = function(file) {
  if (file != null) {
    delete file[circuit.KEY];
  }
  return file;
};

/*
Returns an array of problem strings; empty means valid. A file without the
block is valid.
*/
circuit.validate = function(file) {
  if ((file != null ? file[circuit.KEY] : void 0) == null) {
    return [];
  }
  return problemsOf(file, file[circuit.KEY]);
};

problemsOf = function(file, block) {
  var each, joined, key, nets, numEdges, numFaces, parts, problems, ref, ref1, ref2, ref3, ref4, say, unique, value, wired;
  if (!isObject(block)) {
    return ['meta_circuit must be an object'];
  }
  problems = [];
  say = function(at, what) {
    return problems.push(`meta_circuit.${at}: ${what}`);
  };
  if (typeof block.circuitSpec !== 'string') {
    say('circuitSpec', 'must be a version string');
  } else if (block.circuitSpec.split('.').slice(0, 2).join('.') !== circuit.VERSION.split('.').slice(0, 2).join('.')) {
    say('circuitSpec', `is ${block.circuitSpec}, this reader knows ${circuit.VERSION}`);
  }
  each = function(key, check) {
    var i, item, items, j, len;
    items = block[key];
    if (!Array.isArray(items)) {
      return say(key, 'must be a list');
    }
    for (i = j = 0, len = items.length; j < len; i = ++j) {
      item = items[i];
      if (isObject(item)) {
        check(item, `${key}[${i}]`);
      } else {
        say(`${key}[${i}]`, 'must be an object');
      }
    }
  };
  unique = function(seen, value, at) {
    if (seen.has(value)) {
      say(at, `\"${value}\" is used twice`);
    }
    return seen.add(value);
  };
  numFaces = (ref = (ref1 = file.faces_vertices) != null ? ref1.length : void 0) != null ? ref : 0;
  numEdges = (ref2 = (ref3 = file.edges_vertices) != null ? ref3.length : void 0) != null ? ref2 : 0;
  parts = new Set();
  each('parts', function({id, footprint, face, pos, rot}, at) {
    if (isName(id)) {
      unique(parts, id, `${at}.id`);
    } else {
      say(`${at}.id`, 'must be a name');
    }
    if (!isName(footprint)) {
      say(`${at}.footprint`, 'must be a name');
    }
    if (!isIndex(face, numFaces)) {
      say(`${at}.face`, `must be a face index below ${numFaces}`);
    }
    if (!(Array.isArray(pos) && pos.length === 2 && pos.every(isNumber))) {
      say(`${at}.pos`, 'must be 2 numbers');
    }
    if (!isNumber(rot)) {
      return say(`${at}.rot`, 'must be a number');
    }
  });
  nets = new Set();
  each('nets', function({name, color}, at) {
    if (isName(name)) {
      unique(nets, name, `${at}.name`);
    } else {
      say(`${at}.name`, 'must be a name');
    }
    if ((color != null) && typeof color !== 'string') {
      return say(`${at}.color`, 'must be text');
    }
  });
  wired = new Set();
  each('pads', function({part, pad, net}, at) {
    var key;
    if (!parts.has(part)) {
      say(`${at}.part`, `no part is called \"${part}\"`);
    }
    if (!nets.has(net)) {
      say(`${at}.net`, `no net is called \"${net}\"`);
    }
    if (!isName(pad)) {
      return say(`${at}.pad`, 'must be a name');
    }
    key = JSON.stringify([part, pad]);
    if (wired.has(key)) {
      say(at, `pad ${pad} of ${part} is listed twice`);
    }
    return wired.add(key);
  });
  joined = new Set();
  each('connectors', function({edge, pins}, at) {
    if (isIndex(edge, numEdges)) {
      unique(joined, edge, `${at}.edge`);
    } else {
      say(`${at}.edge`, `must be an edge index below ${numEdges}`);
    }
    if (!(Number.isInteger(pins) && pins >= 1)) {
      return say(`${at}.pins`, 'must be a whole number from 1');
    }
  });
  if (block.params != null) {
    if (isObject(block.params)) {
      ref4 = block.params;
      for (key in ref4) {
        if (!hasProp.call(ref4, key)) continue;
        value = ref4[key];
        if (!isNumber(value)) {
          say(`params.${key}`, 'must be a number');
        }
      }
    } else {
      say('params', 'must be an object');
    }
  }
  if (block.routing != null) {
    if (isObject(block.routing)) {
      if (!isName(block.routing.router)) {
        say('routing.router', 'must be a name');
      }
      if (!isObject(block.routing.result)) {
        say('routing.result', 'must be an object');
      }
    } else {
      say('routing', 'must be an object');
    }
  }
  return problems;
};
