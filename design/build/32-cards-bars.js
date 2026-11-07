const CARDS_Y = 1200;
const CARD_ELEVATIONS = { Default: 'elevation/level1', Elevated: 'elevation/level2' };
const PROGRESS_BAR_WIDTH = 80;
const PROGRESS_BAR_HEIGHT = 6;

const partOf = (component, name) => component.children.find((c) => c.name === name);

async function cardVariant(elevation) {
  const card = frame({
    name: `Elevation=${elevation}`,
    layout: 'V',
    gap: 'spacing/xs',
    pad: { all: 'spacing/lg' },
    radius: 'radius/md',
    fill: 'color/surface',
    width: 320,
    sizing: { h: 'FIXED', v: 'HUG' },
  });
  shadow(card, CARD_ELEVATIONS[elevation]);
  await text({ parent: card, name: 'Title', chars: 'Card title', style: 'text/titleMedium', fill: 'color/textPrimary' });
  await text({
    parent: card,
    name: 'Subtitle',
    chars: 'Supporting text for the card',
    style: 'text/bodySmall',
    fill: 'color/textTertiary',
  });
  const component = figma.createComponentFromNode(card);
  textProp(component, partOf(component, 'Title'), 'Title', 'Card title');
  textProp(component, partOf(component, 'Subtitle'), 'Subtitle', 'Supporting text for the card');
  return component;
}

if (!find('Card')) {
  const comps = [await cardVariant('Default'), await cardVariant('Elevated')];
  const set = variantSet('Card', comps);
  arrangeVariants(set, 30, 32);
  set.x = 0;
  set.y = CARDS_Y;
}

async function infoColumn(parent, title, subtitle) {
  const info = frame({
    parent,
    name: 'info',
    layout: 'V',
    gap: 'spacing/xs',
    sizing: { h: 'FILL', v: 'HUG' },
  });
  await text({ parent: info, name: 'Title', chars: title, style: 'text/titleMedium', fill: 'color/textPrimary' });
  await text({ parent: info, name: 'Subtitle', chars: subtitle, style: 'text/bodySmall', fill: 'color/textTertiary' });
  return info;
}

function infoProps(component, title, subtitle) {
  const info = partOf(component, 'info');
  textProp(component, partOf(info, 'Title'), 'Title', title);
  textProp(component, partOf(info, 'Subtitle'), 'Subtitle', subtitle);
}

if (!find('Chat session card')) {
  const title = 'Debugging the proxy';
  const subtitle = 'llama3:8b · 5m ago';
  const card = frame({
    name: 'Chat session card',
    layout: 'H',
    gap: 'spacing/md',
    align: { main: 'MIN', cross: 'CENTER' },
    pad: { h: 'spacing/mdLg', v: 'spacing/md' },
    fill: 'color/surface',
    width: 390,
    sizing: { h: 'FIXED', v: 'HUG' },
  });
  await infoColumn(card, title, subtitle);
  iconInstance({ parent: card, icon: 'more_vert', size: 24, fill: 'color/textSecondary', name: 'ic_more_vert' });
  const component = figma.createComponentFromNode(card);
  infoProps(component, title, subtitle);
  component.x = 420;
  component.y = CARDS_Y;
}

if (!find('Home tile')) {
  const title = 'Chat';
  const subtitle = 'Talk to a model';
  const tile = frame({
    name: 'Home tile',
    layout: 'H',
    gap: 'spacing/md',
    align: { main: 'MIN', cross: 'CENTER' },
    pad: { all: 'spacing/mdLg' },
    radius: 'radius/md',
    fill: 'color/surface',
    width: 358,
    sizing: { h: 'FIXED', v: 'HUG' },
  });
  shadow(tile, 'elevation/level1');
  await infoColumn(tile, title, subtitle);
  iconInstance({ parent: tile, icon: 'chevron_right', size: 24, fill: 'color/textSecondary', name: 'ic_chevron_right' });
  const component = figma.createComponentFromNode(tile);
  infoProps(component, title, subtitle);
  component.x = 850;
  component.y = CARDS_Y;
}

if (!find('Pull progress')) {
  const card = frame({
    name: 'Pull progress',
    layout: 'H',
    gap: 'spacing/md',
    align: { main: 'MIN', cross: 'CENTER' },
    pad: { h: 'spacing/mdLg', v: 'spacing/md' },
    radius: 'radius/md',
    fill: 'color/surface',
    width: 358,
    sizing: { h: 'FIXED', v: 'HUG' },
  });
  shadow(card, 'elevation/level1');
  const info = frame({ parent: card, name: 'info', layout: 'V', gap: 'spacing/xs', sizing: { h: 'FILL', v: 'HUG' } });
  await text({
    parent: info,
    name: 'Title',
    chars: 'Pulling llama3:8b',
    style: 'text/titleSmall',
    fill: 'color/textPrimary',
  });
  const row = frame({
    parent: info,
    name: 'progress row',
    layout: 'H',
    gap: 'spacing/md',
    align: { main: 'MIN', cross: 'CENTER' },
    sizing: { h: 'FILL', v: 'HUG' },
  });
  const track = frame({
    parent: row,
    name: 'track',
    layout: 'H',
    radius: 'radius/full',
    fill: 'color/surfaceVariant',
    height: PROGRESS_BAR_HEIGHT,
    clip: true,
    sizing: { h: 'FILL', v: 'FIXED' },
  });
  const bar = figma.createRectangle();
  bar.name = 'bar';
  append(track, bar);
  bar.resize(PROGRESS_BAR_WIDTH, PROGRESS_BAR_HEIGHT);
  bar.fills = [solid('color/primary')];
  bindFill(bar, 'color/primary');
  await text({ parent: row, name: 'Percent', chars: '42%', style: 'text/bodySmall', fill: 'color/textPrimary' });
  const status = await text({
    parent: info,
    name: 'Status',
    chars: 'downloading · 12.3 MB/s · 1m 5s left',
    style: 'text/bodySmall',
    fill: 'color/textSecondary',
    sizing: { h: 'FILL' },
  });
  status.textAutoResize = 'HEIGHT';
  const cancel = variantInstance('Button', 'Type=Tertiary, State=Default', card, 'Button');
  instanceTextProp(cancel, 'Label', 'Cancel');

  const component = figma.createComponentFromNode(card);
  const infoPart = partOf(component, 'info');
  textProp(component, partOf(infoPart, 'Title'), 'Title', 'Pulling llama3:8b');
  textProp(component, partOf(partOf(infoPart, 'progress row'), 'Percent'), 'Percent', '42%');
  textProp(component, partOf(infoPart, 'Status'), 'Status', 'downloading · 12.3 MB/s · 1m 5s left');
  component.x = 1260;
  component.y = CARDS_Y;
}

if (!find('Pull bar')) {
  const hint = 'Pull a model, e.g. llama3:8b';
  const bar = frame({
    name: 'Pull bar',
    layout: 'H',
    gap: 'spacing/sm',
    align: { main: 'MIN', cross: 'CENTER' },
    pad: { h: 'spacing/mdLg', v: 'spacing/sm' },
    width: 390,
    sizing: { h: 'FIXED', v: 'HUG' },
  });
  const field = frame({
    parent: bar,
    name: 'pull field',
    layout: 'H',
    gap: 'spacing/sm',
    align: { main: 'MIN', cross: 'CENTER' },
    pad: { h: 'spacing/mdLg', v: 'spacing/md' },
    radius: 'radius/sm2',
    stroke: 'color/border',
    sizing: { h: 'FILL', v: 'HUG' },
  });
  iconInstance({
    parent: field,
    icon: 'download_outlined',
    size: 20,
    fill: 'color/textTertiary',
    name: 'ic_download_outlined',
  });
  const hintNode = await text({
    parent: field,
    name: 'Hint',
    chars: hint,
    style: 'text/bodyMedium',
    fill: 'color/textTertiary',
    sizing: { h: 'FILL' },
  });
  hintNode.textAutoResize = 'HEIGHT';
  const pull = variantInstance('Button', 'Type=Primary, State=Default', bar, 'Button');
  instanceTextProp(pull, 'Label', 'Pull');

  const component = figma.createComponentFromNode(bar);
  textProp(component, partOf(partOf(component, 'pull field'), 'Hint'), 'Hint', hint);
  component.x = 1660;
  component.y = CARDS_Y;
}

JSON.stringify(page().children.filter((c) => c.y >= CARDS_Y).map((c) => [c.id, c.type, c.name]));
