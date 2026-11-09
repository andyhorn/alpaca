// Geometry dump. Runs inside `openpencil eval FILE --stdin --json`; run-verify.sh geometry wraps it.
// Returns {boards: {<top-level name>: {<path>: [x, y, width, height]}}}; a path is the chain of
// `<index>:<name>` segments so duplicate names stay distinct.
(() => {
  const round = (n) => Math.round(n * 100) / 100;
  const boards = {};
  const walk = (n, path, out) => {
    out[path] = [round(n.x), round(n.y), round(n.width), round(n.height)];
    (n.children ?? []).forEach((c, i) => walk(c, `${path}/${i}:${c.name}`, out));
  };
  const tops = [];
  const collect = (pg, n) => (n.type === 'SECTION' ? n.children.forEach((c) => collect(pg, c)) : tops.push([pg, n]));
  figma.root.children.filter((pg) => pg.name !== 'Internal Only Canvas').forEach((pg) => pg.children.forEach((c) => collect(pg, c)));
  tops.sort((a, b) => (a[1].name < b[1].name ? -1 : a[1].name > b[1].name ? 1 : 0));
  tops.forEach(([pg, top], i) => {
    const out = {};
    walk(top, `${i}:${top.name}`, out);
    boards[`${i}:${top.name}`] = out;
  });
  return { boards, failures: [] };
})()
