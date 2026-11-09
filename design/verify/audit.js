// Binding audit. Runs inside `openpencil eval FILE --stdin --json`; run-verify.sh prepends
// `const TOKENS`, `const DUMPS` and optionally `const ONLY = [...]`.
(() => {
  const only = typeof ONLY === 'undefined' ? [] : ONLY;
  const overrideList = typeof OVERRIDES === 'undefined' ? [] : OVERRIDES.overrides;
  const wrapperList = typeof OVERRIDES === 'undefined' ? [] : (OVERRIDES.hitWrappers || []);
  const g = figma.graph;
  const failures = [];
  const info = { unmatchedBoards: [], missingBoards: [], overrides: [], hitWrappers: [] };
  const counts = {
    boardsAudited: 0, nodesChecked: 0, bindingsChecked: 0, literalChecks: 0,
    dumpNodesUnmatched: 0, boardsUnmatched: 0, overridesListed: overrideList.length, hitWrappersListed: wrapperList.length, hitWrappersApplied: 0, overridesApplied: 0, failures: 0,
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

  const tokenToVariable = (token) => {
    const dot = token.indexOf('.');
    const head = token.slice(0, dot) === 'colorDark' ? 'color' : token.slice(0, dot);
    return `${head}/${token.slice(dot + 1)}`;
  };

  const hasDarkMode = (node) => {
    if (!colorCollection || !darkMode) return false;
    for (let n = node; n; n = n.parentId ? g.getNode(n.parentId) : null) {
      if (n.variableModes && n.variableModes[colorCollection.id] === darkMode.modeId) return true;
    }
    return false;
  };

  const boundName = (node, field) => {
    const id = node.boundVariables && node.boundVariables[field];
    if (!id) return null;
    return variables[id] ? variables[id].name : `<dangling ${id}>`;
  };

  const checkBinding = (path, node, field, expected, needsDark) => {
    counts.bindingsChecked++;
    const actual = boundName(node, field);
    if (actual === null) {
      fail(path, `${field} is literal, expected ${expected}`);
    } else if (actual !== expected) {
      fail(path, `${field} bound to ${actual}, expected ${expected}`);
    } else if (needsDark && !hasDarkMode(node)) {
      fail(path, `${field} uses ${expected} from a dark token but no explicit Dark mode on the node or an ancestor`);
    }
  };

  const hex = (c) => '#' + [c.r, c.g, c.b].map((x) => Math.round(x * 255).toString(16).padStart(2, '0')).join('');
  const hexToRgb = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16) / 255);

  const checkShadow = (path, node, token) => {
    const rows = TOKENS.elevation[token];
    if (!rows) return fail(path, `elevation table has no ${token}`);
    const fx = (node.effects || []).filter((e) => e.visible !== false);
    if (fx.length !== rows.length) return fail(path, `${fx.length} shadows, expected ${rows.length} for ${token}`);
    rows.forEach((row, i) => {
      const e = fx[i];
      const want = hexToRgb(row.color);
      const colorOff = want.some((w, k) => Math.abs(w - [e.color.r, e.color.g, e.color.b][k]) > 1 / 255);
      const wrong = e.type !== 'DROP_SHADOW' || e.offset.x !== row.x || e.offset.y !== row.y ||
        e.radius !== row.blur || (e.spread || 0) !== row.spread || colorOff ||
        Math.abs(e.color.a - row.alpha) > 0.005;
      if (wrong) fail(path, `shadow ${i} differs from ${token}`);
    });
  };

  const typographyFields = { fontSize: 'size', lineHeight: 'lineHeight', letterSpacing: 'letterSpacing' };
  const paddingFields = {
    paddingLeft: 'paddingLeft', paddingRight: 'paddingRight',
    paddingTop: 'paddingTop', paddingBottom: 'paddingBottom',
  };
  const cornerFields = {
    borderRadiusTopLeft: 'topLeftRadius', borderRadiusTopRight: 'topRightRadius',
    borderRadiusBottomRight: 'bottomRightRadius', borderRadiusBottomLeft: 'bottomLeftRadius',
  };

  const overrideKeys = ['board', 'path', 'dumpToken', 'expectedToken', 'reason'];
  const overrideHits = overrideList.map(() => 0);
  const overrideValid = overrideList.map(() => true);
  overrideList.forEach((o, i) => {
    const bad = overrideKeys.filter((k) => typeof o[k] !== 'string' || !o[k]);
    const extra = Object.keys(o).filter((k) => !overrideKeys.includes(k));
    if (bad.length || extra.length) {
      overrideValid[i] = false;
      fail(`overrides[${i}]`, `malformed entry (missing or empty: ${bad.join(', ') || 'none'}; unknown keys: ${extra.join(', ') || 'none'})`);
    }
  });

  // Exact match on board, full audit path and the dump's own token; the binding is then
  // checked against expectedToken, so literal and Dark-mode checks still apply.
  const expectedFor = (path, dumpToken) => {
    const board = path.split('/')[0];
    const i = overrideList.findIndex((o, k) => overrideValid[k] && o.board === board && o.path === path && o.dumpToken === dumpToken);
    if (i < 0) return dumpToken;
    overrideHits[i]++;
    counts.overridesApplied++;
    return overrideList[i].expectedToken;
  };

  const checkDumpTokens = (path, dump, node) => {
    const tokens = dump.tokens || {};
    const dark = (t) => t.startsWith('colorDark.');
    if (tokens.fill) {
      const want = expectedFor(path, tokens.fill);
      checkBinding(path, node, 'fills/0/color', tokenToVariable(want), dark(want));
    }
    if (tokens.strokeColor) {
      checkBinding(path, node, 'strokes/0/color', tokenToVariable(tokens.strokeColor), dark(tokens.strokeColor));
    }
    if (tokens.typography) {
      const base = tokenToVariable(tokens.typography);
      for (const [field, suffix] of Object.entries(typographyFields)) {
        checkBinding(path, node, field, `${base}/${suffix}`, false);
      }
    }
    if (dump.flex) {
      for (const [token, field] of Object.entries(paddingFields)) {
        if (tokens[token]) checkBinding(path, node, field, tokenToVariable(tokens[token]), false);
      }
      const horizontal = String(dump.flex.dir).startsWith('row');
      const gap = horizontal ? tokens.columnGap : tokens.rowGap;
      if (gap) checkBinding(path, node, 'itemSpacing', tokenToVariable(gap), false);
    }
    for (const [token, field] of Object.entries(cornerFields)) {
      if (!tokens[token]) continue;
      const expected = tokenToVariable(tokens[token]);
      const viaCorner = boundName(node, field);
      const viaAll = boundName(node, 'cornerRadius');
      counts.bindingsChecked++;
      if (viaCorner === null && viaAll === null) fail(path, `${field} is literal, expected ${expected}`);
      else if ((viaCorner || viaAll) !== expected) {
        fail(path, `${field} bound to ${viaCorner || viaAll}, expected ${expected}`);
      }
    }
    if (tokens.shadow) checkShadow(path, node, tokenToVariable(tokens.shadow));
    else if ((node.effects || []).some((e) => e.visible !== false)) fail(path, 'has an effect but the dump has no shadow token');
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

  const variantKey = (dump, propOrder) => {
    if (!dump.variantProps) return dump.name;
    return propOrder.map((p) => `${p}=${dump.variantProps[p]}`).join(', ');
  };

  const wrapperKeys = ['path', 'reason'];
  const wrapperHits = wrapperList.map(() => 0);
  const wrapperValid = wrapperList.map(() => true);
  wrapperList.forEach((w, i) => {
    const bad = wrapperKeys.filter((k) => typeof w[k] !== 'string' || !w[k]);
    const extra = Object.keys(w).filter((k) => !wrapperKeys.includes(k));
    if (bad.length || extra.length) {
      wrapperValid[i] = false;
      fail(`hitWrappers[${i}]`, `malformed entry (missing or empty: ${bad.join(', ') || 'none'}; unknown keys: ${extra.join(', ') || 'none'})`);
    }
  });

  // A listed wrapper is a transparent touch-target frame the dump does not have. It is
  // looked through only if it is a FRAME with no visible fill, stroke or effect and one child.
  const expandWrappers = (path, fileKids) => fileKids.flatMap((k) => {
    const wrapperPath = `${path}/${k.name}`;
    const i = wrapperList.findIndex((w, j) => wrapperValid[j] && w.path === wrapperPath);
    if (i < 0) return [k];
    const kids = kidsOf(k.id);
    const visible = (list) => (list || []).some((x) => x.visible !== false);
    if (k.type !== 'FRAME' || visible(k.fills) || visible(k.strokes) || visible(k.effects) || kids.length !== 1) {
      fail(wrapperPath, 'listed hit wrapper is not a transparent single-child frame');
      return [k];
    }
    wrapperHits[i]++;
    counts.hitWrappersApplied++;
    return kids;
  });

  const matchChildren = (dumpKids, fileKids, propOrder) => {
    const used = new Set();
    const pairs = dumpKids.map((d) => {
      const key = variantKey(d, propOrder);
      const found = fileKids.find((f) => f.name === key && !used.has(f.id));
      if (found) used.add(found.id);
      return [d, found || null];
    });
    return fillGenericMatches(pairs, fileKids, used);
  };

  // The build names text and vector layers for what they are; the Penpot dumps call them Text, Vector or path.
  // Pair those with the next unused file child of the same type, in order, so their bindings are still checked.
  const GENERIC_DUMP_NAME = /^(Text|Vector|path)$/;
  const fillGenericMatches = (pairs, fileKids, used) => {
    for (const pair of pairs) {
      const [d, found] = pair;
      if (found || !GENERIC_DUMP_NAME.test(d.name)) continue;
      const type = d.name === 'Text' ? 'TEXT' : 'VECTOR';
      const next = fileKids.find((f) => f.type === type && !used.has(f.id));
      if (next) {
        used.add(next.id);
        pair[1] = next;
      }
    }
    return pairs;
  };

  const walkMatched = (path, dump, node, propOrder) => {
    counts.nodesChecked++;
    checkDumpTokens(path, dump, node);
    const dumpKids = dump.children || [];
    const order = dump.isVariantContainer ? dump.variantProperties : propOrder;
    for (const [d, f] of matchChildren(dumpKids, expandWrappers(path, kidsOf(node.id)), order || [])) {
      if (f) walkMatched(`${path}/${f.name}`, d, f, order);
      else counts.dumpNodesUnmatched += 1 + countDump(d);
    }
  };

  const countDump = (d) => (d.children || []).reduce((n, c) => n + 1 + countDump(c), 0);

  const dumpStats = (root) => {
    const s = { components: 0, componentSets: 0, instances: 0, variants: {} };
    const visit = (d, parentIsSet, inInstance) => {
      if (d.isVariantContainer) { s.componentSets++; s.variants[d.name] = []; }
      else if (d.isMainComponent && parentIsSet) {
        const container = parentIsSet;
        s.variants[container.name].push(variantKey(d, container.variantProperties));
      } else if (d.isMainComponent) s.components++;
      if (d.instanceOf && !inInstance) s.instances++;
      for (const c of d.children || []) {
        visit(c, d.isVariantContainer ? d : null, inInstance || !!d.instanceOf);
      }
    };
    visit(root, null, false);
    return s;
  };

  const fileStats = (root) => {
    const s = { components: 0, componentSets: 0, instances: 0, variants: {} };
    const visit = (n, set, inInstance) => {
      if (n.type === 'COMPONENT_SET') { s.componentSets++; s.variants[n.name] = []; }
      else if (n.type === 'COMPONENT' && set) s.variants[set.name].push(n.name);
      else if (n.type === 'COMPONENT') s.components++;
      else if (n.type === 'INSTANCE' && !inInstance) s.instances++;
      for (const c of kidsOf(n.id)) visit(c, n.type === 'COMPONENT_SET' ? n : null, inInstance || n.type === 'INSTANCE');
    };
    visit(root, null, false);
    return s;
  };

  const compareStats = (path, want, have) => {
    for (const key of ['components', 'componentSets', 'instances']) {
      if (want[key] !== have[key]) fail(path, `${key}: dump has ${want[key]}, file has ${have[key]}`);
    }
    for (const name of Object.keys(want.variants)) {
      const expected = want.variants[name].slice().sort();
      const actual = (have.variants[name] || []).slice().sort();
      if (!have.variants[name]) { fail(path, `component set ${name} is missing`); continue; }
      const missing = expected.filter((v) => !actual.includes(v));
      const extra = actual.filter((v) => !expected.includes(v));
      if (expected.length !== actual.length || missing.length || extra.length) {
        fail(path, `variants of ${name}: dump has ${expected.length}, file has ${actual.length}` +
          (missing.length ? `; missing ${missing.join(' | ')}` : '') +
          (extra.length ? `; unexpected ${extra.join(' | ')}` : ''));
      }
    }
    for (const name of Object.keys(have.variants)) {
      if (!want.variants[name]) fail(path, `unexpected component set ${name}`);
    }
  };

  const scanPlaceholders = (node, path) => {
    if (placeholderName.test(node.name)) fail(path, `placeholder node named '${node.name}' (${node.type})`);
    if (node.type === 'INSTANCE') return;
    for (const c of kidsOf(node.id)) scanPlaceholders(c, `${path}/${c.name}`);
  };

  for (const page of pageNodes()) {
    for (const top of kidsOf(page.id)) scanPlaceholders(top, `${page.name}/${top.name}`);
  }

  const checkAllLiterals = (node, path) => {
    checkLiterals(path, node);
    for (const c of kidsOf(node.id)) checkAllLiterals(c, `${path}/${c.name}`);
  };

  const boards = topLevelBoards();
  const byName = {};
  for (const b of boards) (byName[b.name] = byName[b.name] || []).push(b);

  for (const name of only) {
    if (!DUMPS[name]) fail(name, 'named by ONLY but not in DUMPS');
    else if (!byName[name]) fail(name, 'named by ONLY but not in the file');
  }

  for (const b of boards) {
    const inScope = only.length ? only.includes(b.name) : !!DUMPS[b.name];
    if (!inScope) {
      if (!only.length && !DUMPS[b.name]) info.unmatchedBoards.push(b.name);
      continue;
    }
    if (!DUMPS[b.name]) continue;
    if (byName[b.name].length > 1) { fail(b.name, `${byName[b.name].length} top-level nodes share this board name`); continue; }
    counts.boardsAudited++;
    const dump = DUMPS[b.name].tree;
    walkMatched(b.name, dump, b, []);
    checkAllLiterals(b, b.name);
    compareStats(b.name, dumpStats(dump), fileStats(b));
  }

  if (!only.length) {
    info.missingBoards = Object.keys(DUMPS).filter((n) => !byName[n]);
    info.unmatchedBoards = boards.filter((b) => !DUMPS[b.name]).map((b) => b.name);
  } else {
    delete info.missingBoards;
    info.unmatchedBoards = boards.filter((b) => !only.includes(b.name)).map((b) => b.name);
  }
  counts.boardsUnmatched = info.unmatchedBoards.length;
  info.overrides = overrideList.map((o, i) => ({ ...o, hits: overrideHits[i] }));
  info.hitWrappers = wrapperList.map((w, i) => ({ ...w, hits: wrapperHits[i] }));
  if (!only.length) {
    wrapperList.forEach((w, i) => {
      if (wrapperValid[i] && wrapperHits[i] === 0) fail(`hitWrappers[${i}]`, `hit wrapper unused (${w.path})`);
    });
    overrideList.forEach((o, i) => {
      if (overrideHits[i] === 0) fail(`overrides[${i}]`, `override unused (${o.board}: ${o.path}, ${o.dumpToken} -> ${o.expectedToken})`);
    });
  }
  if (counts.boardsAudited === 0) fail('audit', 'no board was audited (nothing in the file matches DUMPS or ONLY)');
  counts.failures = failures.length;
  return { failures, counts, info };
})()
