// Built-file parity. Runs inside `openpencil eval FILE --stdin --json`; run-verify.sh prepends
// `const TOKENS` and optionally `const TOKEN_SUBSET`: `true` compares only names present in the file;
// an array of variable names compares exactly those (missing ones fail, everything else is unexpected).
// Elevation is not a variable on stable 0.16.0; the shadow table lives in design/build/prelude.js
// and audit.js checks each shadowed node against TOKENS.elevation.
(() => {
  const subsetValue = typeof TOKEN_SUBSET === 'undefined' ? false : TOKEN_SUBSET;
  const subset = subsetValue === true;
  const wanted = (name) => !Array.isArray(subsetValue) || subsetValue.includes(name);
  const failures = [];
  const fail = (msg) => failures.push(msg);

  // Flutter hard-codes these two widths, so tokens.json has no entry; the design binds strokeWeight to them.
  const DESIGN_ONLY = { 'border/width': 1, 'border/widthFocus': 2 };

  const colls = figma.getLocalVariableCollections();
  const byCollName = (name) => colls.filter((c) => c.name === name);
  const allVars = [];
  for (const type of ['COLOR', 'FLOAT', 'STRING', 'BOOLEAN']) allVars.push(...figma.getLocalVariables(type));
  const varsByName = {};
  for (const v of allVars) (varsByName[v.name] = varsByName[v.name] || []).push(v);

  const hexToRgb = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16) / 255);
  const tol = 1 / 255;
  const colorHex = (c) => '#' + [c.r, c.g, c.b].map((x) => Math.round(x * 255).toString(16).padStart(2, '0')).join('');
  const colorEqual = (value, hex) => {
    if (!value || typeof value.r !== 'number') return false;
    const want = hexToRgb(hex);
    const have = [value.r, value.g, value.b];
    return want.every((w, i) => Math.abs(w - have[i]) <= tol) && Math.abs((value.a ?? 1) - 1) <= tol;
  };
  const describe = (value) => (value && typeof value.r === 'number' ? colorHex(value) : JSON.stringify(value));

  const expectedModes = (collection, modeNames) => {
    const names = collection.modes.map((m) => m.name);
    if (names.join('|') !== modeNames.join('|')) {
      fail(`collection ${collection.name}: modes are [${names.join(', ')}], expected [${modeNames.join(', ')}]`);
    }
    const first = collection.modes.find((m) => m.modeId === collection.defaultModeId);
    if (first && first.name !== modeNames[0]) fail(`collection ${collection.name}: default mode is ${first.name}, expected ${modeNames[0]}`);
  };

  const singleCollection = (name) => {
    const found = byCollName(name);
    if (found.length === 0) { if (!subset) fail(`collection ${name} is missing`); return null; }
    if (found.length > 1) fail(`collection ${name} exists ${found.length} times`);
    return found[0];
  };

  const modeId = (collection, name) => {
    const m = collection && collection.modes.find((x) => x.name === name);
    return m ? m.modeId : null;
  };

  const expected = {};
  const seen = { color: 0, spacing: 0, radius: 0, border: 0, text: 0 };

  const expectVariable = (group, name, collection, type, valuesByModeName) => {
    expected[name] = true;
    const found = varsByName[name];
    if (!found) { if (!subset) fail(`missing variable ${name}`); return; }
    if (found.length > 1) fail(`variable ${name} exists ${found.length} times`);
    const v = found[0];
    seen[group]++;
    if (v.type !== type) fail(`variable ${name}: type ${v.type}, expected ${type}`);
    if (collection && v.collectionId !== collection.id) fail(`variable ${name}: not in collection ${collection.name}`);
    for (const [mode, want] of Object.entries(valuesByModeName)) {
      const id = modeId(collection, mode);
      if (!id) { fail(`variable ${name}: no mode ${mode}`); continue; }
      const have = v.valuesByMode[id];
      const same = type === 'COLOR' ? colorEqual(have, want) : typeof have === 'number' && Math.abs(have - want) < 0.005;
      if (!same) fail(`variable ${name} [${mode}]: value ${describe(have)}, expected ${want}`);
    }
  };

  const colorColl = Array.isArray(subsetValue) && !Object.keys(TOKENS.color.light).some(wanted) ? null : singleCollection('Color');
  if (colorColl) expectedModes(colorColl, ['Light', 'Dark']);
  for (const name of Object.keys(TOKENS.color.light).filter(wanted)) {
    expectVariable('color', name, colorColl, 'COLOR', { Light: TOKENS.color.light[name], Dark: TOKENS.color.dark[name] });
  }

  const floatGroup = (collName, table, group) => {
    const names = Object.keys(table).filter(wanted);
    if (Array.isArray(subsetValue) && names.length === 0) return;
    const coll = singleCollection(collName);
    for (const name of names) {
      const modeName = coll ? coll.modes[0].name : '';
      expectVariable(group, name, coll, 'FLOAT', { [modeName]: table[name] });
      const v = (varsByName[name] || [])[0];
      if (coll && v) {
        for (const m of coll.modes) {
          if (v.valuesByMode[m.modeId] !== v.valuesByMode[coll.modes[0].modeId]) fail(`variable ${name}: modes disagree`);
        }
      }
    }
  };
  floatGroup('Spacing', TOKENS.spacing, 'spacing');
  floatGroup('Radius', TOKENS.radius, 'radius');
  floatGroup('Border', DESIGN_ONLY, 'border');

  const typoRows = [];
  for (const [name, t] of Object.entries(TOKENS.typography)) {
    typoRows.push([`${name}/size`, t.size], [`${name}/lineHeight`, t.lineHeightPx], [`${name}/letterSpacing`, t.letterSpacing]);
  }
  const typoWanted = typoRows.filter(([name]) => wanted(name));
  if (!Array.isArray(subsetValue) || typoWanted.length) {
    const typoColl = singleCollection('Typography');
    const mode = typoColl ? typoColl.modes[0].name : '';
    for (const [name, value] of typoWanted) expectVariable('text', name, typoColl, 'FLOAT', { [mode]: value });
  }

  for (const v of allVars) {
    if (!expected[v.name]) fail(`unexpected variable ${v.name}`);
  }

  const total = {
    color: Object.keys(TOKENS.color.light).filter(wanted).length,
    spacing: Object.keys(TOKENS.spacing).filter(wanted).length,
    radius: Object.keys(TOKENS.radius).filter(wanted).length,
    border: Object.keys(DESIGN_ONLY).filter(wanted).length,
    text: typoWanted.length,
  };
  const counts = {
    colorFound: seen.color, colorExpected: total.color,
    spacingFound: seen.spacing, spacingExpected: total.spacing,
    radiusFound: seen.radius, radiusExpected: total.radius,
    borderFound: seen.border, borderExpected: total.border,
    typographyVariablesFound: seen.text, typographyVariablesExpected: total.text,
    collections: colls.length, failures: failures.length,
  };
  const info = {
    subset: subsetValue,
    elevation: 'not a variable on stable 0.16.0; shadow table is in design/build/prelude.js, audit.js checks it against TOKENS.elevation',
  };
  return { failures, counts, info };
})()
