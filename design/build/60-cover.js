const COVER_NAME = 'Cover';
const COVER_POSITION = { x: 3400, y: 0 };
const COVER_SIZE = { width: 1280, height: 720 };
const COVER_SWATCHES = ['primary', 'primaryContainer', 'secondaryContainer', 'tertiary', 'surface'];
const COVER_FACTS = [
  'Fonts: Figtree (UI), Geist Mono (code)',
  'Tokens: color/light, color/dark, core',
  'Pages: Design System, Screens',
  'Updated 2026-11-07',
];
const COVER_SUBTITLE = 'A native client for Ollama and LM Studio. Tokens, components and screens for Flutter.';

async function cover() {
  if (find(COVER_NAME)) return;
  const board = frame({
    name: COVER_NAME,
    layout: 'V',
    gap: 'spacing/xl',
    pad: { all: 'spacing/xxl5' },
    align: { main: 'CENTER', cross: 'MIN' },
    fill: 'color/background',
    width: COVER_SIZE.width,
    height: COVER_SIZE.height,
    sizing: { h: 'FIXED', v: 'FIXED' },
  });
  board.x = COVER_POSITION.x;
  board.y = COVER_POSITION.y;
  await text({ parent: board, name: 'Eyebrow', chars: 'DESIGN SYSTEM', style: 'text/labelLarge', fill: 'color/primary' });
  await text({ parent: board, name: 'Title', chars: 'Alpaca', style: 'text/displayLarge', fill: 'color/textPrimary' });
  const subtitle = await text({
    parent: board,
    name: 'Subtitle',
    chars: COVER_SUBTITLE,
    style: 'text/bodyLarge',
    fill: 'color/textSecondary',
    sizing: { h: 'FILL' },
  });
  subtitle.textAutoResize = 'HEIGHT';

  const swatches = frame({ parent: board, name: 'Brand swatches', layout: 'H', gap: 'spacing/mdLg', sizing: { h: 'HUG', v: 'HUG' } });
  for (const token of COVER_SWATCHES) {
    frame({
      parent: swatches,
      name: token,
      fill: `color/${token}`,
      stroke: 'color/border',
      radius: 'radius/sm2',
      width: 96,
      height: 64,
      sizing: { h: 'FIXED', v: 'FIXED' },
    });
  }

  const facts = frame({ parent: board, name: 'Facts', layout: 'V', gap: 'spacing/sm', sizing: { h: 'HUG', v: 'HUG' } });
  for (const chars of COVER_FACTS) {
    await text({ parent: facts, name: 'Fact', chars, style: 'text/bodyMedium', fill: 'color/textTertiary' });
  }
}

await cover();

JSON.stringify([COVER_NAME, find(COVER_NAME) && find(COVER_NAME).id]);
