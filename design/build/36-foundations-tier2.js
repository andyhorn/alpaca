const FOUNDATIONS_Y = 3000;
const BOARD_WIDTH = 1120;
const SPACING_LABEL_WIDTH = 150;
const SPACING_BAR_HEIGHT = 16;
const RADIUS_SAMPLE_SIZE = 72;
const ELEVATION_CARD_WIDTH = 120;
const ELEVATION_CARD_HEIGHT = 80;
const SPACING_BOARD_X = 2480;
const COLORS_DARK_X = 3720;

function specimenBoard(name, gap, x) {
  const board = frame({
    name,
    layout: 'V',
    gap,
    align: { main: 'MIN', cross: 'MIN' },
    pad: { all: 'spacing/xxl3' },
    fill: 'color/background',
    width: BOARD_WIDTH,
    sizing: { h: 'FIXED', v: 'HUG' },
  });
  board.x = x;
  board.y = FOUNDATIONS_Y;
  return board;
}

const tokenLabel = (name) => name.replace('/', '.');

async function sectionHeading(parent, chars) {
  return text({ parent, name: 'Text', chars, style: 'text/titleMedium', fill: 'color/textSecondary' });
}

function stack(parent, name, gap) {
  return frame({
    parent,
    name,
    layout: 'V',
    gap,
    clip: false,
    align: { main: 'MIN', cross: 'MIN' },
    sizing: { h: 'HUG', v: 'HUG' },
  });
}

async function spacingRow(parent, name, px) {
  const row = frame({
    parent,
    name: tokenLabel(name),
    layout: 'H',
    gap: 'spacing/mdLg',
    align: { main: 'MIN', cross: 'CENTER' },
    sizing: { h: 'HUG', v: 'HUG' },
  });
  const label = await text({
    parent: row,
    name: 'Text',
    chars: `${tokenLabel(name)}  ${px}px`,
    style: 'text/labelSmall',
    fill: 'color/textPrimary',
  });
  label.textAutoResize = 'HEIGHT';
  label.resize(SPACING_LABEL_WIDTH, label.height);
  if (px === 0) return row;
  const bar = figma.createRectangle();
  bar.name = 'bar';
  append(row, bar);
  bar.resize(px, SPACING_BAR_HEIGHT);
  bar.fills = [solid('color/primary')];
  bindFill(bar, 'color/primary');
  bind(bar, 'width', name);
  return row;
}

async function spacingSection(parent) {
  const section = stack(parent, 'Spacing', 'spacing/sm');
  await sectionHeading(section, 'Spacing (4px base grid)');
  for (const [name, px] of Object.entries(TOKENS.spacing)) await spacingRow(section, name, px);
  return section;
}

async function radiusSample(parent, name) {
  const item = stack(parent, tokenLabel(name), 'spacing/xs');
  const sample = figma.createRectangle();
  sample.name = 'sample';
  append(item, sample);
  sample.resize(RADIUS_SAMPLE_SIZE, RADIUS_SAMPLE_SIZE);
  sample.fills = [solid('color/primaryContainer')];
  bindFill(sample, 'color/primaryContainer');
  sample.strokes = [solid('color/primary')];
  sample.strokeWeight = BORDER_WIDTHS[DEFAULT_STROKE_WEIGHT];
  bind(sample, 'strokeWeight', DEFAULT_STROKE_WEIGHT);
  bindStroke(sample, 'color/primary');
  bind(sample, 'cornerRadius', name);
  await text({ parent: item, name: 'Text', chars: tokenLabel(name), style: 'text/labelSmall', fill: 'color/textSecondary' });
  return item;
}

async function radiusSection(parent) {
  const section = stack(parent, 'Radius', 'spacing/md');
  await sectionHeading(section, 'Radius');
  const row = frame({
    parent: section,
    name: 'radius samples',
    layout: 'H',
    gap: 'spacing/lg',
    align: { main: 'MIN', cross: 'MIN' },
    sizing: { h: 'HUG', v: 'HUG' },
  });
  for (const name of Object.keys(TOKENS.radius)) await radiusSample(row, name);
  return section;
}

async function elevationSample(parent, name) {
  const item = stack(parent, tokenLabel(name), 'spacing/md');
  const card = figma.createRectangle();
  card.name = 'card';
  append(item, card);
  card.resize(ELEVATION_CARD_WIDTH, ELEVATION_CARD_HEIGHT);
  card.fills = [solid('color/surfaceContainerLowest')];
  bindFill(card, 'color/surfaceContainerLowest');
  bind(card, 'cornerRadius', 'radius/md');
  shadow(card, name);
  await text({ parent: item, name: 'Text', chars: tokenLabel(name), style: 'text/labelSmall', fill: 'color/textSecondary' });
  return item;
}

async function elevationSection(parent) {
  const section = stack(parent, 'Elevation', 'spacing/md');
  await sectionHeading(section, 'Elevation');
  const row = frame({
    parent: section,
    name: 'elevation samples',
    layout: 'H',
    clip: false,
    gap: 'spacing/xxl',
    pad: { l: 'spacing/sm', t: 'spacing/sm', r: 'spacing/xl', b: 'spacing/xl' },
    align: { main: 'MIN', cross: 'MIN' },
    sizing: { h: 'HUG', v: 'HUG' },
  });
  for (const name of Object.keys(TOKENS.elevation)) await elevationSample(row, name);
  return section;
}

if (!find('Spacing, Radius & Elevation')) {
  const board = specimenBoard('Spacing, Radius & Elevation', 'spacing/xxl', SPACING_BOARD_X);
  await text({ parent: board, name: 'Text', chars: 'Spacing, Radius & Elevation', style: 'text/headlineLarge', fill: 'color/textPrimary' });
  await spacingSection(board);
  await radiusSection(board);
  await elevationSection(board);
}

function recolorText(n, token) {
  n.fills = [solid(token)];
  bindFill(n, token);
}

async function darkColorsBoard() {
  const light = find('Colors');
  if (!light) throw new Error('Colors board not found');
  await figma.loadFontAsync({ family: FIGTREE, style: WEIGHT_STYLE[500] });
  await figma.loadFontAsync({ family: FIGTREE, style: WEIGHT_STYLE[700] });
  const clone = light.clone();
  clone.name = 'Colors (Dark)';
  clone.x = COLORS_DARK_X;
  clone.y = FOUNDATIONS_Y;
  const title = clone.children.find((c) => c.type === 'TEXT');
  title.characters = 'Colors (Dark)';
  for (const group of clone.children.filter((c) => c.type === 'FRAME')) {
    recolorText(group.children.find((c) => c.type === 'TEXT'), 'color/textPrimary');
    const row = group.children.find((c) => c.type === 'FRAME');
    for (const swatch of row.children) {
      const hex = swatch.children.find((c) => c.type === 'TEXT' && c.characters.startsWith('#'));
      recolorText(swatch.children.find((c) => c.type === 'TEXT'), 'color/textSecondary');
      hex.characters = TOKENS.color.dark[`color/${swatch.name}`];
    }
  }
  setMode(clone, MODE_COLLECTION, 'Dark');
  return clone;
}

if (!find('Colors (Dark)')) await darkColorsBoard();

JSON.stringify(['Spacing, Radius & Elevation', 'Colors (Dark)', 'Colors'].map((n) => {
  const b = find(n);
  return [b.id, b.name, b.x, b.y, b.width, b.height, b.explicitVariableModes];
}));
