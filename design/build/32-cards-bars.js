const CARDS_Y = 1200;
const CARD_ELEVATIONS = { Default: 'elevation/level1', Elevated: 'elevation/level2' };
const SEARCH_EDITOR_OFFSET_Y = 200;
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

const COMPOUND_Y = 1700;
const CARD_WIDTH = 358;
const BAR_WIDTH = 390;
const APP_BAR_HEIGHT = 64;
// Meta overflows the narrower Loaded=No info column; a hugging text would wrap there instead.
const MODEL_META_WIDTH = 195;

function iconRow(parent, icons, px, fill) {
  for (const icon of icons) iconInstance({ parent, icon, size: px, fill, name: `ic_${icon}` });
}

function cardFrame(name, opts = {}) {
  const card = frame({
    name,
    layout: opts.layout ?? 'H',
    gap: opts.layout === 'V' ? 'spacing/sm' : 'spacing/md',
    align: { main: 'MIN', cross: opts.cross ?? 'MIN' },
    pad: { h: 'spacing/mdLg', v: 'spacing/md' },
    radius: 'radius/md',
    fill: 'color/surface',
    width: CARD_WIDTH,
    sizing: { h: 'FIXED', v: 'HUG' },
  });
  shadow(card, 'elevation/level1');
  return card;
}

function infoFrame(parent) {
  return frame({
    parent,
    name: 'info',
    layout: 'V',
    gap: 'spacing/xs',
    clip: false,
    sizing: { h: 'FILL', v: 'HUG' },
  });
}

const SERVER_CARD_STATUS = {
  Reachable: { url: 'http://192.168.1.20:11434', status: 'Ollama 0.5.1 · 42 ms' },
  Unreachable: { url: 'http://localhost:1234', status: 'Connection failed' },
};

async function serverCardVariant(active, status) {
  const isActive = active === 'Yes';
  const spec = SERVER_CARD_STATUS[status];
  const name = isActive ? 'Home server' : 'Studio box';
  const card = cardFrame(`Active=${active}, Status=${status}`);
  if (isActive) iconInstance({ parent: card, icon: 'check_circle', size: 24, fill: 'color/primary', name: 'ic_check_circle' });
  else iconInstance({ parent: card, icon: 'bolt_outlined', size: 24, fill: 'color/textTertiary', name: 'ic_bolt_outlined' });
  const info = infoFrame(card);
  const nameRow = frame({
    parent: info,
    name: 'name row',
    layout: 'H',
    gap: 'spacing/sm',
    align: { main: 'MIN', cross: 'CENTER' },
    sizing: { h: 'HUG', v: 'HUG' },
  });
  await text({ parent: nameRow, name: 'Name', chars: name, style: 'text/titleMedium', fill: 'color/textPrimary' });
  if (isActive) {
    const chip = find('Chip').createInstance();
    chip.name = 'Chip';
    append(nameRow, chip);
    instanceTextProp(chip, 'Label', 'Active');
  }
  await text({ parent: info, name: 'URL', chars: spec.url, style: 'text/bodySmall', fill: 'color/textTertiary' });
  const line = variantInstance('Status line', `Status=${status}`, info, 'Status line');
  instanceTextProp(line, 'Status text', spec.status);
  const actions = frame({
    parent: card,
    name: 'actions',
    layout: 'H',
    gap: 'spacing/sm',
    sizing: { h: 'HUG', v: 'HUG' },
  });
  iconRow(actions, ['edit_outlined', 'more_vert'], 20, 'color/textSecondary');
  actions.layoutSizingVertical = 'FIXED';
  actions.resize(actions.width, TOUCH_TARGET);

  const component = figma.createComponentFromNode(card);
  const infoPart = partOf(component, 'info');
  const nameRowPart = partOf(infoPart, 'name row');
  textProp(component, partOf(nameRowPart, 'Name'), 'Name', name);
  if (isActive) boolProp(component, partOf(nameRowPart, 'Chip'), 'Show chip', true);
  textProp(component, partOf(infoPart, 'URL'), 'URL', spec.url);
  return component;
}

if (!find('Server card')) {
  const comps = [];
  for (const active of ['Yes', 'No']) {
    for (const status of ['Reachable', 'Unreachable']) comps.push(await serverCardVariant(active, status));
  }
  const set = variantSet('Server card', comps);
  arrangeVariants(set, 30, 44);
  set.x = 0;
  set.y = COMPOUND_Y;
}

const MODEL_CARD = {
  name: 'llama3.2:3b',
  details: 'llama · 3B · Q4_K_M',
  meta: '2.0 GB · updated 2025-11-02',
  loaded: 'Loaded · 4,096 of 131,072',
};

async function modelCardVariant(loaded) {
  const isLoaded = loaded === 'Yes';
  const card = cardFrame(`Loaded=${loaded}`, { layout: 'V' });
  const tile = frame({ parent: card, name: 'tile', layout: 'H', gap: 'spacing/md', sizing: { h: 'FILL', v: 'HUG' } });
  iconInstance({ parent: tile, icon: 'memory_outlined', size: 24, fill: 'color/textTertiary', name: 'ic_memory_outlined' });
  const info = infoFrame(tile);
  await text({ parent: info, name: 'Name', chars: MODEL_CARD.name, style: 'text/titleMedium', fill: 'color/textPrimary' });
  await text({ parent: info, name: 'Details', chars: MODEL_CARD.details, style: 'text/bodySmall', fill: 'color/textSecondary' });
  const meta = await text({ parent: info, name: 'Meta', chars: MODEL_CARD.meta, style: 'text/bodySmall', fill: 'color/textTertiary' });
  meta.layoutSizingHorizontal = 'FIXED';
  meta.resize(MODEL_META_WIDTH, meta.height);
  const actions = frame({
    parent: tile,
    name: 'actions',
    layout: 'H',
    gap: 'spacing/xs',
    align: { main: 'MIN', cross: 'CENTER' },
    sizing: { h: 'HUG', v: 'HUG' },
  });
  if (!isLoaded) {
    const load = variantInstance('Button', 'Type=Tertiary, State=Default', actions, 'Button');
    instanceTextProp(load, 'Label', 'Load');
  }
  iconRow(actions, ['delete_outline'], 20, 'color/textSecondary');
  if (isLoaded) {
    actions.primaryAxisAlignItems = 'MAX';
    actions.counterAxisAlignItems = 'MIN';
    actions.layoutSizingHorizontal = 'FIXED';
    actions.layoutSizingVertical = 'FIXED';
    actions.resize(TOUCH_TARGET, TOUCH_TARGET);
  }
  if (isLoaded) {
    const running = frame({
      parent: card,
      name: 'running instance',
      layout: 'H',
      gap: 'spacing/sm',
      align: { main: 'MIN', cross: 'CENTER' },
      sizing: { h: 'FILL', v: 'HUG' },
    });
    const summary = await text({
      parent: running,
      name: 'Loaded',
      chars: MODEL_CARD.loaded,
      style: 'text/labelLarge',
      fill: 'color/primary',
      sizing: { h: 'FILL' },
    });
    summary.textAutoResize = 'HEIGHT';
    iconRow(running, ['tune', 'eject_outlined'], 20, 'color/textSecondary');
  }

  const component = figma.createComponentFromNode(card);
  const infoPart = partOf(partOf(component, 'tile'), 'info');
  textProp(component, partOf(infoPart, 'Name'), 'Name', MODEL_CARD.name);
  textProp(component, partOf(infoPart, 'Details'), 'Details', MODEL_CARD.details);
  textProp(component, partOf(infoPart, 'Meta'), 'Meta', MODEL_CARD.meta);
  if (isLoaded) {
    textProp(component, partOf(partOf(component, 'running instance'), 'Loaded'), 'Loaded detail', MODEL_CARD.loaded);
  }
  return component;
}

if (!find('Model card')) {
  const comps = [await modelCardVariant('No'), await modelCardVariant('Yes')];
  const set = variantSet('Model card', comps);
  arrangeVariants(set, 30, 104);
  set.x = 480;
  set.y = COMPOUND_Y;
}

async function discoveredVariant(kind) {
  const isOllama = kind === 'Ollama';
  const card = cardFrame(`Kind=${kind}`, { cross: 'CENTER' });
  const info = infoFrame(card);
  const host = isOllama ? '192.168.1.20' : '192.168.1.44';
  await text({ parent: info, name: 'Host', chars: host, style: 'text/titleMedium', fill: 'color/textPrimary' });
  const lines = isOllama
    ? [['Version', 'Version: 0.5.1'], ['Latency', 'Latency: 42ms']]
    : [['Status', 'Scanning...']];
  for (const [name, chars] of lines) {
    await text({ parent: info, name, chars, style: 'text/bodySmall', fill: 'color/textSecondary' });
  }
  if (isOllama) {
    const add = variantInstance('Button', 'Type=Primary, State=Default', card, 'Button');
    instanceTextProp(add, 'Label', 'Add');
  } else {
    await text({ parent: card, name: 'Note', chars: 'Not Ollama', style: 'text/labelMedium', fill: 'color/textTertiary' });
  }

  const component = figma.createComponentFromNode(card);
  const infoPart = partOf(component, 'info');
  textProp(component, partOf(infoPart, 'Host'), 'Host', host);
  for (const [name, chars] of lines) textProp(component, partOf(infoPart, name), name, chars);
  if (!isOllama) textProp(component, partOf(component, 'Note'), 'Note', 'Not Ollama');
  return component;
}

if (!find('Discovered server card')) {
  const comps = [await discoveredVariant('Ollama'), await discoveredVariant('Other')];
  const set = variantSet('Discovered server card', comps);
  arrangeVariants(set, 30, 30);
  set.x = 960;
  set.y = COMPOUND_Y;
}

const APP_BAR_KINDS = {
  Home: { title: 'Alpaca', leading: null, trailing: 'settings_outlined' },
  Detail: { title: 'Models', leading: 'arrow_back', trailing: null },
  Refresh: { title: 'Models', leading: 'arrow_back', trailing: 'refresh' },
};

async function appBarVariant(kind, spec) {
  const bar = frame({
    name: `Kind=${kind}`,
    layout: 'H',
    gap: 'spacing/md',
    align: { main: 'MIN', cross: 'CENTER' },
    pad: { h: 'spacing/mdLg' },
    fill: 'color/surface',
    width: BAR_WIDTH,
    height: APP_BAR_HEIGHT,
    sizing: { h: 'FIXED', v: 'FIXED' },
  });
  if (spec.leading) iconRow(bar, [spec.leading], 24, 'color/textPrimary');
  const title = await text({
    parent: bar,
    name: 'Title',
    chars: spec.title,
    style: 'text/titleLarge',
    fill: 'color/textPrimary',
    sizing: { h: 'FILL' },
  });
  title.textAutoResize = 'HEIGHT';
  if (spec.trailing) iconRow(bar, [spec.trailing], 24, 'color/textSecondary');
  const component = figma.createComponentFromNode(bar);
  textProp(component, partOf(component, 'Title'), 'Title', spec.title);
  return component;
}

if (!find('App bar')) {
  const comps = [];
  for (const [kind, spec] of Object.entries(APP_BAR_KINDS)) comps.push(await appBarVariant(kind, spec));
  const set = variantSet('App bar', comps);
  arrangeVariants(set, 30, 26);
  set.x = 1440;
  set.y = COMPOUND_Y;
}

if (!find('Chat input')) {
  const hint = 'Send a message';
  const bar = frame({
    name: 'Chat input',
    layout: 'H',
    gap: 'spacing/sm',
    align: { main: 'MIN', cross: 'MAX' },
    pad: { h: 'spacing/md', v: 'spacing/sm' },
    width: BAR_WIDTH,
    sizing: { h: 'FIXED', v: 'HUG' },
  });
  const field = frame({
    parent: bar,
    name: 'input field',
    layout: 'H',
    gap: 'spacing/sm',
    align: { main: 'MIN', cross: 'CENTER' },
    pad: { h: 'spacing/mdLg', v: 'spacing/md' },
    radius: 'radius/sm2',
    stroke: 'color/border',
    sizing: { h: 'FILL', v: 'HUG' },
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
  variantInstance('Icon button filled', 'State=Enabled', bar, 'Icon button filled');
  const component = figma.createComponentFromNode(bar);
  textProp(component, partOf(partOf(component, 'input field'), 'Hint'), 'Hint', hint);
  component.x = 1950;
  component.y = COMPOUND_Y;
}

if (!find('Proxy editor')) {
  const editor = frame({
    name: 'Proxy editor',
    layout: 'H',
    gap: 'spacing/sm',
    align: { main: 'MIN', cross: 'MIN' },
    pad: { h: 'spacing/mdLg', v: 'spacing/sm' },
    width: BAR_WIDTH,
    sizing: { h: 'FIXED', v: 'HUG' },
  });
  const field = variantInstance('Field', 'State=Default', editor, 'Field');
  instanceTextProp(field, 'Label', 'Web fetch proxy (optional)');
  instanceTextProp(field, 'Value', 'http://localhost:8787/?url={url}');
  instanceTextProp(field, 'Helper', 'Relay for fetching pages that block CORS; must contain {url}.');
  field.layoutSizingHorizontal = 'FILL';
  const save = variantInstance('Button', 'Type=Primary, State=Default', editor, 'Button');
  instanceTextProp(save, 'Label', 'Save');
  const component = figma.createComponentFromNode(editor);
  component.x = 2400;
  component.y = COMPOUND_Y;
}

const SEARCH_EDITOR_PROVIDERS = {
  Off: null,
  Exa: { label: 'Exa API key', helper: 'Get a key at exa.ai.', error: 'Enter an API key to use Exa' },
  Brave: { label: 'Brave API key', helper: 'Get a key at brave.com/search/api.' },
};
const SEARCH_EDITOR_VARIANTS = [
  ['Off', 'Default'],
  ['Exa', 'Default'],
  ['Brave', 'Default'],
  ['Exa', 'Error'],
];
const SEARCH_KEY_MASK = '\u2022'.repeat(12);

async function searchEditorVariant(provider, fieldState) {
  const spec = SEARCH_EDITOR_PROVIDERS[provider];
  const editor = frame({
    name: `Provider=${provider}, Field State=${fieldState}`,
    layout: 'V',
    gap: 'spacing/md',
    pad: { l: 'spacing/mdLg', r: 'spacing/mdLg', t: 'spacing/sm', b: 'spacing/mdLg' },
    width: BAR_WIDTH,
    sizing: { h: 'FIXED', v: 'HUG' },
  });
  const header = frame({
    parent: editor,
    name: 'header',
    layout: 'V',
    gap: 'spacing/sm',
    sizing: { h: 'FILL', v: 'HUG' },
  });
  await text({ parent: header, name: 'Title', chars: 'Web search', style: 'text/labelLarge', fill: 'color/textPrimary' });
  const segmented = variantInstance('Segmented search', `Selected=${provider}`, header, 'Segmented search');
  segmented.layoutSizingHorizontal = 'FILL';
  if (spec) {
    const field = variantInstance('Field', `State=${fieldState}`, editor, 'Field');
    instanceTextProp(field, 'Label', spec.label);
    instanceTextProp(field, 'Value', SEARCH_KEY_MASK);
    instanceTextProp(field, 'Helper', fieldState === 'Error' ? spec.error : spec.helper);
    field.layoutSizingHorizontal = 'FILL';
  }
  const actions = frame({
    parent: editor,
    name: 'actions',
    layout: 'H',
    align: { main: 'MAX', cross: 'CENTER' },
    sizing: { h: 'FILL', v: 'HUG' },
  });
  const save = variantInstance('Button', 'Type=Primary, State=Default', actions, 'Button');
  instanceTextProp(save, 'Label', 'Save');
  return figma.createComponentFromNode(editor);
}

if (!find('Web search editor')) {
  const comps = [];
  for (const [provider, fieldState] of SEARCH_EDITOR_VARIANTS) comps.push(await searchEditorVariant(provider, fieldState));
  const set = variantSet('Web search editor', comps);
  arrangeVariants(set, 30, 26);
  set.x = 2400;
  set.y = COMPOUND_Y + SEARCH_EDITOR_OFFSET_Y;
}

JSON.stringify(page().children.filter((c) => c.y >= CARDS_Y).map((c) => [c.id, c.type, c.name]));
