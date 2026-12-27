declare namespace circuit {
  interface Part {
    id: string;
    footprint: string;
    /** Index into faces_vertices */
    face: number;
    /** On the flat pattern, in its unit */
    pos: readonly [number, number];
    /** Degrees anticlockwise on the flat pattern */
    rot: number;
  }
  interface Net {
    name: string;
    color?: string;
  }
  interface Pad {
    part: string;
    pad: string;
    net: string;
  }
  interface Connector {
    /** Index into edges_vertices */
    edge: number;
    pins: number;
  }
  interface Routing {
    router: string;
    result: object;
  }
  interface Circuit {
    circuitSpec: string;
    parts: readonly Part[];
    nets: readonly Net[];
    pads: readonly Pad[];
    connectors: readonly Connector[];
    params?: Readonly<Record<string, number>>;
    routing?: Routing;
  }
  const KEY: "fkld:meta_circuit";
  const VERSION: string;
  function empty(): Circuit;
  function get(file: object): Circuit | null;
  function set<T extends object>(file: T, block: Circuit): T;
  function strip<T extends object>(file: T): T;
  function validate(file: object): string[];
}
export = circuit;
