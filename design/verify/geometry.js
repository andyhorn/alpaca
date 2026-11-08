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
  figma.currentPage.children.forEach((top, i) => {
    const out = {};
    walk(top, `${i}:${top.name}`, out);
    boards[`${i}:${top.name}`] = out;
  });
  return { boards, failures: [] };
})()
