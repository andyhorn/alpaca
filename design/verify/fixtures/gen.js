// Fixture generator body. make-fixtures.sh prepends `const TOKENS` and `const VARIANT`
// ('clean' | 'audit-literal' | 'audit-dark' | 'audit-shadow' | 'audit-placeholder' | 'audit-effect' | 'audit-duplicate' | 'check-bad').
(() => {
  const g = figma.graph;
  const hexRgb = (h) => ({ r: parseInt(h.slice(1, 3), 16) / 255, g: parseInt(h.slice(3, 5), 16) / 255, b: parseInt(h.slice(5, 7), 16) / 255, a: 1 });
  const solid = (hex) => ({ type: 'SOLID', color: hexRgb(hex), opacity: 1, visible: true });

  for (const n of figma.currentPage.children.slice()) n.remove();

  const color = figma.createVariableCollection('Color');
  figma.graph.renameMode(color.id, color.defaultModeId, 'Light');
  const dark = figma.graph.createMode(color.id, 'Dark');
  const vars = {};
  const colorNames = ['color/primary', 'color/surface', 'color/textPrimary'];
  for (const name of colorNames) {
    if (VARIANT === 'check-bad' && name === 'color/textPrimary') continue;
    const light = TOKENS.color.light[name];
    const darkHex = VARIANT === 'check-bad' && name === 'color/primary' ? '#123456' : TOKENS.color.dark[name];
    vars[name] = figma.createVariable(name, 'COLOR', color.id, hexRgb(light));
    figma.setVariableValue(vars[name].id, dark, hexRgb(darkHex));
  }

  const spacing = figma.createVariableCollection('Spacing');
  for (const name of ['spacing/sm', 'spacing/md']) {
    vars[name] = figma.createVariable(name, 'FLOAT', spacing.id, TOKENS.spacing[name]);
  }
  const radius = figma.createVariableCollection('Radius');
  vars['radius/sm2'] = figma.createVariable('radius/sm2', 'FLOAT', radius.id, TOKENS.radius['radius/sm2']);

  const border = figma.createVariableCollection('Border');
  vars['border/width'] = figma.createVariable('border/width', 'FLOAT', border.id, 1);
  vars['border/widthFocus'] = figma.createVariable('border/widthFocus', 'FLOAT', border.id, 2);

  const typo = figma.createVariableCollection('Typography');
  const t = TOKENS.typography['text/titleLarge'];
  const typoRows = { size: t.size, lineHeight: t.lineHeightPx, letterSpacing: t.letterSpacing };
  for (const [suffix, value] of Object.entries(typoRows)) {
    vars[`text/titleLarge/${suffix}`] = figma.createVariable(`text/titleLarge/${suffix}`, 'FLOAT', typo.id, value);
  }

  const bind = (node, field, name) => figma.bindVariable(node.id, field, vars[name].id);

  const board = figma.createFrame();
  board.name = 'FixtureBoard';
  board.layoutMode = 'VERTICAL';
  board.fills = [solid(TOKENS.color.light['color/surface'])];
  board.strokes = [solid(TOKENS.color.light['color/primary'])];
  bind(board, 'fills/0/color', 'color/surface');
  bind(board, 'strokes/0/color', 'color/primary');
  if (VARIANT !== 'audit-literal') bind(board, 'strokeWeight', 'border/width');
  for (const f of ['paddingLeft', 'paddingRight', 'paddingTop', 'paddingBottom']) {
    if (VARIANT === 'audit-literal' && f === 'paddingLeft') board.paddingLeft = 12;
    else bind(board, f, 'spacing/md');
  }
  bind(board, 'itemSpacing', 'spacing/sm');
  bind(board, 'cornerRadius', 'radius/sm2');

  const title = figma.createText();
  title.name = 'Title';
  title.characters = 'Hello';
  board.appendChild(title);
  title.fills = [solid(TOKENS.color.light['color/primary'])];
  bind(title, 'fills/0/color', 'color/primary');
  bind(title, 'fontSize', 'text/titleLarge/size');
  bind(title, 'lineHeight', 'text/titleLarge/lineHeight');
  bind(title, 'letterSpacing', 'text/titleLarge/letterSpacing');

  const card = figma.createFrame();
  card.name = 'Card';
  board.appendChild(card);
  card.fills = [solid(VARIANT === 'audit-literal' ? '#ff0000' : TOKENS.color.light['color/surface'])];
  if (VARIANT !== 'audit-literal') bind(card, 'fills/0/color', 'color/surface');
  const rows = TOKENS.elevation['elevation/level1'];
  card.effects = rows.map((r) => ({
    type: 'DROP_SHADOW', color: { ...hexRgb(r.color), a: r.alpha }, offset: { x: r.x, y: r.y },
    radius: r.blur, spread: r.spread, visible: true, blendMode: 'NORMAL',
  }));

  if (VARIANT === 'audit-shadow') {
    card.effects = card.effects.map((e, i) => (i === 0 ? { ...e, radius: 99 } : e));
  }
  if (VARIANT === 'audit-effect') {
    card.effects = [{ type: 'LAYER_BLUR', radius: 4, visible: true }];
  }
  if (VARIANT === 'audit-duplicate') {
    const twin = figma.createFrame();
    twin.name = 'FixtureBoard';
    twin.x = 1200;
    twin.fills = [solid(TOKENS.color.light['color/surface'])];
    bind(twin, 'fills/0/color', 'color/surface');
  }
  if (VARIANT === 'audit-placeholder') {
    const stray = figma.createFrame();
    stray.fills = [];
    board.appendChild(stray);
  }

  const darkBoard = figma.createFrame();
  darkBoard.name = 'FixtureBoard (Dark)';
  darkBoard.x = 600;
  darkBoard.fills = [solid(TOKENS.color.dark['color/surface'])];
  bind(darkBoard, 'fills/0/color', 'color/surface');
  if (VARIANT !== 'audit-dark') g.updateNode(darkBoard.id, { variableModes: { [color.id]: dark } });

  const chip = figma.createComponent();
  chip.name = 'Chip';
  chip.fills = [solid(TOKENS.color.light['color/surface'])];
  bind(chip, 'fills/0/color', 'color/surface');
  const chipInstance = chip.createInstance();
  board.appendChild(chipInstance);

  const variants = ['Kind=A', 'Kind=B'].map((name) => {
    const c = figma.createComponent();
    c.name = name;
    c.fills = [solid(TOKENS.color.light['color/surface'])];
    bind(c, 'fills/0/color', 'color/surface');
    return c;
  });
  const set = figma.combineAsVariants(variants, figma.currentPage);
  set.name = 'FixtureSet';
  set.fills = [];
  return { ok: true };
})()
