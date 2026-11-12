// Tier 2 light screens. Grid: four screens per row at x 40 + 920 * column, y 9700 + 900 * row.
// The 920 pitch is the 390 px screen, a 440 px gap for its dark twin (light x + 440), and a 90 px margin.
const T2_X = 40;
const T2_Y = 9700;
const T2_STEP_X = 920;
const T2_STEP_Y = 900;
const T2_PER_ROW = 4;
const SCREEN_WIDTH = 390;
const SCREEN_HEIGHT = 844;
const MESSAGE_WIDTH_ON_SCREEN = 320;
const MODEL_SELECTOR_WIDTH = 140;
const SCRIM_OPACITY = 0.45;
const SERVERS_FAB_X = 222;
// Scaffold places the extended FAB (a fixed 56 px) 16 px above the bottom edge.
const FAB_HEIGHT = 56;
const FAB_GAP = 16;
const FAB_Y_NO_FOOTER = SCREEN_HEIGHT - FAB_GAP - FAB_HEIGHT;
const SERVERS_EMPTY_FAB_POSITION = { x: SERVERS_FAB_X, y: FAB_Y_NO_FOOTER };
const SESSIONS_FAB_POSITION = { x: 231, y: FAB_Y_NO_FOOTER };
const WIDE_META_WIDTH = 199;
const EMPTY_ICON_SIZE = 48;
const DIALOG_POSITIONS = {
  'Dialog confirm delete': { x: 16, y: 320 },
  'Dialog model load': { x: 16, y: 304 },
  'Dialog system prompt': { x: 16, y: 218 },
};

function screenFrame(name, index) {
  const screen = frame({
    name,
    layout: 'V',
    gap: 'spacing/none',
    align: { main: 'MIN', cross: 'CENTER' },
    fill: 'color/background',
    width: SCREEN_WIDTH,
    height: SCREEN_HEIGHT,
    clip: true,
    sizing: { h: 'FIXED', v: 'FIXED' },
  });
  screen.x = T2_X + (index % T2_PER_ROW) * T2_STEP_X;
  screen.y = T2_Y + Math.floor(index / T2_PER_ROW) * T2_STEP_Y;
  return screen;
}

function region(parent, name, opts = {}) {
  return frame({
    parent,
    name,
    layout: 'V',
    gap: opts.gap ?? 'spacing/none',
    pad: opts.pad,
    align: opts.align,
    sizing: opts.sizing ?? { h: 'FILL', v: 'FILL' },
  });
}

function centeredBody(parent) {
  return region(parent, 'Body', { align: { main: 'CENTER', cross: 'CENTER' } });
}

function appBar(parent, kind, title) {
  const bar = variantInstance('App bar', `Kind=${kind}`, parent, 'App bar');
  if (title) instanceTextProp(bar, 'Title', title);
  return bar;
}

function setProps(instance, props) {
  for (const [name, value] of Object.entries(props)) instanceTextProp(instance, name, value);
}

function plain(componentName, parent, props = {}) {
  const instance = find(componentName).createInstance();
  instance.name = componentName;
  append(parent, instance);
  setProps(instance, props);
  return instance;
}

function pinned(instance, position) {
  absolute(instance, position.x, position.y);
  return instance;
}

function swapIcon(instance, icon, fill, px) {
  const base = iconComponent(icon);
  instance.resize(base.width, base.height);
  instance.swapComponent(base);
  instance.resize(px, px);
  instance.name = `ic_${icon}`;
  for (const vec of vectorsIn(instance)) {
    vec.fills = [solid(fill)];
    bindFill(vec, fill);
  }
}

function emptyState(parent, icon, title, message) {
  const empty = plain('Empty state', parent, { Title: title, Message: message });
  swapIcon(empty.children[0], icon, 'color/textTertiary', EMPTY_ICON_SIZE);
  return empty;
}

async function chatAppBar(parent, withSelector) {
  const bar = frame({
    parent,
    name: 'Chat app bar',
    layout: 'H',
    gap: 'spacing/sm',
    align: { main: 'MIN', cross: 'CENTER' },
    pad: { h: 'spacing/mdLg' },
    fill: 'color/surface',
    width: SCREEN_WIDTH,
    height: 64,
    sizing: { h: 'FIXED', v: 'FIXED' },
  });
  iconInstance({ parent: bar, icon: 'arrow_back', size: 24, fill: 'color/textPrimary', name: 'ic_arrow_back' });
  const title = await text({
    parent: bar,
    name: 'Title',
    chars: 'New chat',
    style: 'text/titleLarge',
    fill: 'color/textPrimary',
    sizing: { h: 'FILL' },
  });
  title.textAutoResize = 'HEIGHT';
  if (withSelector) {
    const selector = variantInstance('Model selector', 'State=Closed', bar, 'Model selector');
    selector.layoutSizingHorizontal = 'FIXED';
    selector.resize(MODEL_SELECTOR_WIDTH, selector.height);
    instanceTextProp(selector, 'Selected', 'llama3.2:3b');
  }
  iconInstance({
    parent: bar,
    icon: 'add_comment_outlined',
    size: 24,
    fill: 'color/textSecondary',
    name: 'ic_add_comment_outlined',
  });
  return bar;
}

function chatInput(parent, hint, sendState) {
  const input = plain('Chat input', parent, { Hint: hint });
  if (sendState === 'Disabled') {
    const send = input.children.find((c) => c.name === 'Icon button filled');
    const disabled = find('Icon button filled').children.find((c) => c.name === 'State=Disabled');
    send.swapComponent(disabled);
    send.name = 'Icon button filled';
    send.fills = [solid('color/surfaceVariant')];
    bindFill(send, 'color/surfaceVariant');
    for (const vec of vectorsIn(send)) {
      vec.fills = [solid('color/textMuted')];
      bindFill(vec, 'color/textMuted');
    }
  }
  return input;
}

function sessionCards(parent, count) {
  const entries = [
    ['Debugging the proxy', 'llama3:8b · 5m ago'],
    ['New chat', 'qwen2.5-coder:7b · 2h ago'],
    ['Summarise release notes', 'llama3.2:3b · 3d ago'],
    ['Context length question', 'llama3:8b · Nov 2'],
  ];
  for (const [Title, Subtitle] of entries.slice(0, count)) {
    plain('Chat session card', parent, { Title, Subtitle });
  }
}

function sessionsFab(screen) {
  return pinned(variantInstance('FAB', 'Label=New chat', screen, 'FAB'), SESSIONS_FAB_POSITION);
}

function scrimAndDialog(screen, dialogName) {
  const scrim = figma.createRectangle();
  scrim.name = 'scrim';
  append(screen, scrim);
  scrim.resize(SCREEN_WIDTH, SCREEN_HEIGHT);
  scrim.fills = [solid('color/textPrimary')];
  bindFill(scrim, 'color/textPrimary');
  scrim.opacity = SCRIM_OPACITY;
  absolute(scrim, 0, 0);
  const dialog = plain(dialogName, screen);
  pinned(dialog, DIALOG_POSITIONS[dialogName]);
  return dialog;
}

async function discoverSection(parent) {
  const discover = region(parent, 'Discover section', {
    gap: 'spacing/sm',
    pad: { all: 'spacing/mdLg' },
    sizing: { h: 'FILL', v: 'HUG' },
  });
  await text({
    parent: discover,
    name: 'Section title',
    chars: 'Discover Servers',
    style: 'text/titleMedium',
    fill: 'color/textPrimary',
  });
  const button = variantInstance('Button', 'Type=Secondary, State=Default', discover, 'Button');
  button.layoutSizingHorizontal = 'FILL';
  instanceTextProp(button, 'Label', 'Discover Servers');
}

function listRegion(parent, name) {
  return region(parent, name, { gap: 'spacing/sm', pad: { h: 'spacing/mdLg', v: 'spacing/sm' } });
}

function errorBanner(parent) {
  return variantInstance('Banner', 'Kind=Error', parent, 'Banner');
}

async function chatScreen(name, index, spec) {
  const screen = screenFrame(name, index);
  await chatAppBar(screen, spec.selector);
  if (spec.banner) {
    const banner = errorBanner(screen);
    instanceTextProp(banner, 'Message', 'Could not load models from the server.');
  }
  const body = centeredBody(screen);
  emptyState(body, spec.icon, spec.title, spec.message);
  chatInput(screen, spec.hint, spec.send);
}

if (!find('Chat (empty)')) {
  await chatScreen('Chat (empty)', 0, {
    selector: true,
    icon: 'chat_bubble_outline',
    title: 'Start a conversation',
    message: 'Pick a model and send your first message.',
    hint: 'Send a message',
    send: 'Enabled',
  });
}

if (!find('Chat (no models)')) {
  await chatScreen('Chat (no models)', 1, {
    selector: false,
    banner: true,
    icon: 'dns_outlined',
    title: 'No models found',
    message: 'Start your server and add a model, then retry to load them.',
    hint: 'No models available',
    send: 'Disabled',
  });
}

if (!find('Chat sessions (empty)')) {
  const screen = screenFrame('Chat sessions (empty)', 2);
  appBar(screen, 'Detail', 'Chat');
  emptyState(centeredBody(screen), 'forum_outlined', 'No chats yet', 'Start a new conversation.');
  sessionsFab(screen);
}

if (!find('Chat sessions (error)')) {
  const screen = screenFrame('Chat sessions (error)', 3);
  appBar(screen, 'Detail', 'Chat');
  errorBanner(screen);
  const body = region(screen, 'Body');
  sessionCards(body, 2);
  sessionsFab(screen);
}

function pullBar(screen) {
  return plain('Pull bar', screen);
}

function modelsListScreen(screen) {
  appBar(screen, 'Refresh', 'Models');
  pullBar(screen);
  plain('Search field', screen, { Hint: 'Search models' });
  const list = listRegion(screen, 'Models list');
  const entries = [
    ['Yes', {}],
    ['No', { Name: 'qwen2.5-coder:7b', Details: 'qwen2 · 7B · Q4_K_M', Meta: '4.7 GB · updated 2025-10-21' }],
    ['No', { Name: 'nomic-embed-text', Details: 'nomic-bert · 137M · F16', Meta: '274 MB · updated 2025-09-30' }],
  ];
  for (const [loaded, props] of entries) {
    const card = variantInstance('Model card', `Loaded=${loaded}`, list, 'Model card');
    setProps(card, props);
  }
  const wideMeta = list.children[2].children[0].children[1].children.find((c) => c.name === 'Meta');
  wideMeta.resize(WIDE_META_WIDTH, wideMeta.height);
}

if (!find('Models (empty)')) {
  const screen = screenFrame('Models (empty)', 4);
  appBar(screen, 'Refresh', 'Models');
  pullBar(screen);
  emptyState(
    centeredBody(screen),
    'dns_outlined',
    'No models on this server',
    'Pull a model by name above, or check the server URL in settings.',
  );
}

if (!find('Models (pulling)')) {
  const screen = screenFrame('Models (pulling)', 5);
  appBar(screen, 'Refresh', 'Models');
  pullBar(screen);
  plain('Pull progress', screen);
  const list = listRegion(screen, 'Models list');
  variantInstance('Model card', 'Loaded=No', list, 'Model card');
}

async function serversListScreen(screen) {
  appBar(screen, 'Refresh', 'Servers');
  await discoverSection(screen);
  const list = listRegion(screen, 'Servers list');
  const entries = [
    ['Yes', 'Reachable', {}],
    ['No', 'Reachable', { URL: 'http://192.168.1.31:1234' }],
    ['No', 'Unreachable', { Name: 'Laptop', URL: 'http://localhost:11434' }],
  ];
  for (const [active, status, props] of entries) {
    const card = variantInstance('Server card', `Active=${active}, Status=${status}`, list, 'Server card');
    setProps(card, props);
  }
  pinned(variantInstance('FAB', 'Label=Add server', screen, 'FAB'), SERVERS_EMPTY_FAB_POSITION);
}

if (!find('Servers (empty)')) {
  const screen = screenFrame('Servers (empty)', 6);
  appBar(screen, 'Refresh', 'Servers');
  await discoverSection(screen);
  emptyState(centeredBody(screen), 'dns_outlined', 'No servers yet', 'Add a server to get started.');
  pinned(variantInstance('FAB', 'Label=Add server', screen, 'FAB'), SERVERS_EMPTY_FAB_POSITION);
}

if (!find('Servers (discovered)')) {
  const screen = screenFrame('Servers (discovered)', 7);
  appBar(screen, 'Refresh', 'Servers');
  await discoverSection(screen);
  const list = listRegion(screen, 'Discovered list');
  variantInstance('Discovered server card', 'Kind=Ollama', list, 'Discovered server card');
  variantInstance('Discovered server card', 'Kind=Other', list, 'Discovered server card');
}

if (!find('Dialog: delete chat')) {
  const screen = screenFrame('Dialog: delete chat', 8);
  appBar(screen, 'Detail', 'Chat');
  sessionCards(region(screen, 'Sessions'), 4);
  sessionsFab(screen);
  scrimAndDialog(screen, 'Dialog confirm delete');
}

if (!find('Dialog: load model')) {
  const screen = screenFrame('Dialog: load model', 9);
  modelsListScreen(screen);
  const dialog = scrimAndDialog(screen, 'Dialog model load');
  const field = dialog.children.find((c) => c.name === 'Field');
  setProps(field, { Label: 'Context length (tokens)', Value: '4096', Helper: 'Maximum 131,072' });
}

if (!find('Dialog: system prompt')) {
  const screen = screenFrame('Dialog: system prompt', 10);
  await serversListScreen(screen);
  scrimAndDialog(screen, 'Dialog system prompt');
}

if (!find('Settings')) {
  const screen = screenFrame('Settings', 11);
  appBar(screen, 'Detail', 'Settings');
  variantInstance('Web search editor', 'Provider=Exa, Field State=Default', screen, 'Web search editor');
}

if (!find('Settings (web)')) {
  const screen = screenFrame('Settings (web)', 12);
  appBar(screen, 'Detail', 'Settings');
  plain('Proxy editor', screen);
}

JSON.stringify(page().children.filter((c) => c.y >= T2_Y).map((c) => [c.id, c.type, c.name]));
