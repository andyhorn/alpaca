const FOUNDATIONS_Y = 3000;
const BOARD_WIDTH = 1120;
const SWATCH_WIDTH = 120;
const SWATCH_CHIP_HEIGHT = 64;
const SAMPLE_TEXT = 'The quick brown alpaca jumps';
const CODE_SAMPLE_TEXT = 'const alpaca = await ollama.chat();';

const COLOR_GROUPS = [
  ['Primary', ['primary', 'primaryContainer', 'onPrimary', 'onPrimaryContainer']],
  ['Secondary', ['secondary', 'secondaryContainer', 'onSecondary', 'onSecondaryContainer']],
  ['Tertiary', ['tertiary', 'tertiaryContainer', 'onTertiary', 'onTertiaryContainer']],
  ['Surface', ['surface', 'surfaceVariant', 'surfaceContainerLowest', 'surfaceContainerLow', 'surfaceContainer', 'surfaceContainerHigh', 'surfaceContainerHighest']],
  ['Text & Border', ['textPrimary', 'textSecondary', 'textTertiary', 'textMuted', 'border', 'borderStrong', 'borderSubtle']],
  ['Success', ['success', 'successContainer', 'onSuccess', 'onSuccessContainer']],
  ['Warning', ['warning', 'warningContainer', 'onWarning', 'onWarningContainer']],
  ['Error', ['error', 'errorContainer', 'onError', 'onErrorContainer']],
  ['Info', ['info', 'infoContainer', 'onInfo', 'onInfoContainer']],
  ['Background', ['background', 'onBackground']],
];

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

function colorChip(parent, token) {
  const chip = figma.createRectangle();
  chip.name = 'chip';
  append(parent, chip);
  chip.resize(SWATCH_WIDTH, SWATCH_CHIP_HEIGHT);
  chip.fills = [solid(token)];
  bindFill(chip, token);
  chip.strokes = [solid('color/border')];
  chip.strokeWeight = BORDER_WIDTHS[DEFAULT_STROKE_WEIGHT];
  bind(chip, 'strokeWeight', DEFAULT_STROKE_WEIGHT);
  bindStroke(chip, 'color/border');
  bind(chip, 'cornerRadius', 'radius/sm2');
  return chip;
}

async function colorSwatch(parent, key) {
  const token = `color/${key}`;
  const swatch = frame({
    parent,
    name: key,
    layout: 'V',
    gap: 'spacing/xs',
    align: { main: 'MIN', cross: 'MIN' },
    sizing: { h: 'HUG', v: 'HUG' },
  });
  colorChip(swatch, token);
  await text({ parent: swatch, name: 'Token name', chars: key, style: 'text/labelSmall', fill: 'color/textPrimary' });
  await text({ parent: swatch, name: 'Hex value', chars: TOKENS.color.light[token], style: 'text/labelSmall', fill: 'color/textTertiary' });
  return swatch;
}

async function colorGroup(parent, title, keys) {
  const group = frame({
    parent,
    name: title,
    layout: 'V',
    gap: 'spacing/md',
    align: { main: 'MIN', cross: 'MIN' },
    sizing: { h: 'HUG', v: 'HUG' },
  });
  await text({ parent: group, name: 'Group heading', chars: title, style: 'text/titleMedium', fill: 'color/textSecondary' });
  const row = frame({
    parent: group,
    name: `${title} swatches`,
    layout: 'H',
    gap: 'spacing/mdLg',
    align: { main: 'MIN', cross: 'MIN' },
    sizing: { h: 'HUG', v: 'HUG' },
  });
  for (const key of keys) await colorSwatch(row, key);
  return group;
}

if (!find('Colors')) {
  const board = specimenBoard('Colors', 'spacing/xxl', 0);
  await text({ parent: board, name: 'Board title', chars: 'Colors (Light)', style: 'text/headlineLarge', fill: 'color/textPrimary' });
  for (const [title, keys] of COLOR_GROUPS) await colorGroup(board, title, keys);
}

function specCaption(name, t) {
  const px = `${t.size}/${t.lineHeightPx}`;
  return `${name.replace('/', '.')} · ${t.family} · ${px} · w${t.weight} · ls ${t.letterSpacing}`;
}

async function typeSpecimen(parent, name, t) {
  const entry = frame({
    parent,
    name: name.replace('/', '.'),
    layout: 'V',
    gap: 'spacing/xs',
    align: { main: 'MIN', cross: 'MIN' },
    sizing: { h: 'HUG', v: 'HUG' },
  });
  const sample = name === 'text/code' ? CODE_SAMPLE_TEXT : SAMPLE_TEXT;
  await text({ parent: entry, name: 'Specimen', chars: sample, style: name, fill: 'color/textPrimary' });
  await text({ parent: entry, name: 'Spec caption', chars: specCaption(name, t), style: 'text/labelSmall', fill: 'color/textTertiary' });
  return entry;
}

if (!find('Typography')) {
  const board = specimenBoard('Typography', 'spacing/xl', 1240);
  await text({ parent: board, name: 'Board title', chars: 'Typography', style: 'text/headlineLarge', fill: 'color/textPrimary' });
  await text({
    parent: board,
    name: 'Intro',
    chars: 'Figtree (UI) and Geist Mono (code). Headings use w700, labels and titles w500, body w400.',
    style: 'text/bodySmall',
    fill: 'color/textTertiary',
  });
  for (const [name, t] of Object.entries(TOKENS.typography)) await typeSpecimen(board, name, t);
}

JSON.stringify(page().children.filter((c) => c.y >= FOUNDATIONS_Y).map((c) => [c.id, c.type, c.name]));
