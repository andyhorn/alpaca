// Binding audit. Runs inside `openpencil eval FILE --stdin --json`; run-verify.sh prepends
// `const TOKENS` and `const BOARDS` (the expected top-level board names).
(() => {
  const g = figma.graph;
  const failures = [];
  const info = { unlistedBoards: [] };
  const counts = {
    boardsAudited: 0, nodesChecked: 0, literalChecks: 0, shadowsChecked: 0, darkBoardsChecked: 0, failures: 0,
  };
  const fail = (path, msg) => failures.push(`${path}: ${msg}`);

  const variables = {};
  for (const type of ['COLOR', 'FLOAT', 'STRING', 'BOOLEAN']) {
    for (const v of figma.getLocalVariables(type)) variables[v.id] = v;
  }
  const colorCollection = figma.getLocalVariableCollections().find((c) => c.name === 'Color');
  const darkMode = colorCollection && colorCollection.modes.find((m) => m.name === 'Dark');

  const BORDER_WIDTHS = ['border/width', 'border/widthFocus'];
  const placeholderName = /^(Frame|Rectangle|Ellipse|Line|Polygon|Star|div)( \d+)?$/;
  const kidsOf = (id) => g.getChildren(id);
  const pageNodes = () => g.getPages().filter((p) => p.name !== 'Internal Only Canvas');

  const topLevelBoards = () => {
    const boards = [];
    const visit = (n) => {
      if (n.type === 'SECTION') kidsOf(n.id).forEach(visit);
      else boards.push(n);
    };
    for (const page of pageNodes()) kidsOf(page.id).forEach(visit);
    return boards;
  };

  const hasDarkMode = (node) => {
    if (!colorCollection || !darkMode) return false;
    return !!node.variableModes && node.variableModes[colorCollection.id] === darkMode.modeId;
  };

  const boundName = (node, field) => {
    const id = node.boundVariables && node.boundVariables[field];
    if (!id) return null;
    return variables[id] ? variables[id].name : `<dangling ${id}>`;
  };

  const hex = (c) => '#' + [c.r, c.g, c.b].map((x) => Math.round(x * 255).toString(16).padStart(2, '0')).join('');
  const hexToRgb = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16) / 255);

  const ELEVATION_ROWS = Object.entries(TOKENS.elevation);

  const shadowMatches = (fx, rows) => fx.length === rows.length && rows.every((row, i) => {
    const e = fx[i];
    if (e.type !== 'DROP_SHADOW') return false;
    const want = hexToRgb(row.color);
    const have = [e.color.r, e.color.g, e.color.b];
    const colorOff = want.some((w, k) => Math.abs(w - have[k]) > 1 / 255);
    return e.offset.x === row.x && e.offset.y === row.y &&
      e.radius === row.blur && (e.spread || 0) === row.spread && !colorOff &&
      Math.abs(e.color.a - row.alpha) <= 0.005;
  });

  const checkShadow = (path, node) => {
    const fx = (node.effects || []).filter((e) => e.visible !== false);
    if (!fx.length) return;
    counts.shadowsChecked++;
    // Non-drop-shadow effects are reported by checkLiterals; matching them here would only duplicate that.
    if (!fx.every((e) => e.type === 'DROP_SHADOW')) return;
    if (!ELEVATION_ROWS.some(([, rows]) => shadowMatches(fx, rows))) {
      fail(path, `shadow stack of ${fx.length} matches no elevation/* entry in tokens.json`);
    }
  };

  const typographyFields = { fontSize: 'size', lineHeight: 'lineHeight', letterSpacing: 'letterSpacing' };
  const paddingFields = {
    paddingLeft: 'paddingLeft', paddingRight: 'paddingRight',
    paddingTop: 'paddingTop', paddingBottom: 'paddingBottom',
  };

  const checkLiterals = (path, node) => {
    counts.literalChecks++;
    (node.fills || []).forEach((paint, i) => {
      if (paint.visible === false) return;
      if (paint.type !== 'SOLID') fail(path, `fills/${i} is a ${paint.type} paint, not a bound colour`);
      else if (!boundName(node, `fills/${i}/color`)) fail(path, `fills/${i}/color is literal ${hex(paint.color)}`);
    });
    (node.strokes || []).forEach((paint, i) => {
      if (paint.visible === false) return;
      if (paint.type !== 'SOLID') fail(path, `strokes/${i} is a ${paint.type} paint, not a bound colour`);
      else if (!boundName(node, `strokes/${i}/color`)) fail(path, `strokes/${i}/color is literal ${hex(paint.color)}`);
    });
    if ((node.strokes || []).some((p) => p.visible !== false)) {
      const name = boundName(node, 'strokeWeight');
      if (name === null) fail(path, `strokeWeight is literal ${node.strokeWeight}`);
      else if (!BORDER_WIDTHS.includes(name)) fail(path, `strokeWeight bound to ${name}, expected one of ${BORDER_WIDTHS.join(', ')}`);
    }
    for (const fx of node.effects || []) {
      if (fx.type !== 'DROP_SHADOW' && fx.visible !== false) fail(path, `effect ${fx.type} is not an allowed literal`);
    }
    if (node.type === 'TEXT') {
      for (const field of Object.keys(typographyFields)) {
        if (!boundName(node, field)) fail(path, `${field} is literal on a text node (${node[field]})`);
      }
    }
    if (node.layoutMode && node.layoutMode !== 'NONE') {
      for (const field of Object.values(paddingFields)) {
        if (node[field] && !boundName(node, field)) fail(path, `${field} is literal ${node[field]}`);
      }
      if (node.itemSpacing && !boundName(node, 'itemSpacing')) fail(path, `itemSpacing is literal ${node.itemSpacing}`);
    }
    if (node.type !== 'TEXT') {
      for (const field of ['topLeftRadius', 'topRightRadius', 'bottomRightRadius', 'bottomLeftRadius']) {
        if (node[field] && !boundName(node, field) && !boundName(node, 'cornerRadius')) {
          fail(path, `${field} is literal ${node[field]}`);
        }
      }
    }
  };

  const scanPlaceholders = (node, path) => {
    if (placeholderName.test(node.name)) fail(path, `placeholder node named '${node.name}' (${node.type})`);
    if (node.type === 'INSTANCE') return;
    for (const c of kidsOf(node.id)) scanPlaceholders(c, `${path}/${c.name}`);
  };

  const checkAllLiterals = (node, path) => {
    counts.nodesChecked++;
    checkLiterals(path, node);
    checkShadow(path, node);
    for (const c of kidsOf(node.id)) checkAllLiterals(c, `${path}/${c.name}`);
  };

  for (const page of pageNodes()) {
    for (const top of kidsOf(page.id)) scanPlaceholders(top, `${page.name}/${top.name}`);
  }

  const boards = topLevelBoards();
  const byName = {};
  for (const b of boards) (byName[b.name] = byName[b.name] || []).push(b);

  for (const b of boards) {
    if (byName[b.name].length > 1 && byName[b.name][0] === b) {
      fail(b.name, `${byName[b.name].length} top-level nodes share this board name`);
    }
    counts.boardsAudited++;
    if (b.name.endsWith(' (Dark)')) {
      counts.darkBoardsChecked++;
      if (!hasDarkMode(b)) fail(b.name, 'board name ends in (Dark) but its root has no explicit Dark mode');
    }
    checkAllLiterals(b, b.name);
  }

  for (const name of BOARDS) {
    if (!byName[name]) fail(name, 'expected board is missing from the file');
  }
  const extra = boards.map((b) => b.name).filter((n) => !BOARDS.includes(n));
  info.unlistedBoards = [...new Set(extra)];
  counts.boardsExpected = BOARDS.length;
  if (counts.boardsAudited === 0) fail('audit', 'no board found in the file');
  counts.failures = failures.length;
  return { failures, counts, info };
})()
