const SCREENS_X = 40;
const SCREENS_Y = 5200;
const SCREEN_STEP_X = 440;
const SCREEN_STEP_Y = 900;
const SCREEN_WIDTH = 390;
const SCREEN_HEIGHT = 844;
const MESSAGE_WIDTH_ON_SCREEN = 320;
const MODEL_SELECTOR_WIDTH = 140;
const SCRIM_OPACITY = 0.45;
const DIALOG_POSITION = { x: 16, y: 206 };
const SERVERS_FAB_X = 222;
// Scaffold places the extended FAB (a fixed 56 px) 16 px above the bottom edge, or above the bottom bar when there is one.
const FAB_HEIGHT = 56;
const FAB_GAP = 16;
const FAB_Y_NO_FOOTER = SCREEN_HEIGHT - FAB_GAP - FAB_HEIGHT;
const SESSIONS_FAB_POSITION = { x: 231, y: FAB_Y_NO_FOOTER };
// Natural width of the longest Meta line on the Models screen; the component's fixed 195 wraps it.
const WIDE_META_WIDTH = 199;

function screenFrame(name, column, row) {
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
  screen.x = SCREENS_X + column * SCREEN_STEP_X;
  screen.y = SCREENS_Y + row * SCREEN_STEP_Y;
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

function appBar(parent, kind, title) {
  const bar = variantInstance('App bar', `Kind=${kind}`, parent, 'App bar');
  if (title) instanceTextProp(bar, 'Title', title);
  return bar;
}

function setProps(instance, props) {
  for (const [name, value] of Object.entries(props)) instanceTextProp(instance, name, value);
}

function pinned(instance, position) {
  absolute(instance, position.x, position.y);
  return instance;
}

if (!find('Home')) {
  const screen = screenFrame('Home', 0, 0);
  appBar(screen, 'Home');
  const tiles = region(screen, 'Tiles', { gap: 'spacing/sm', pad: { h: 'spacing/mdLg', v: 'spacing/sm' } });
  const entries = [
    ['Chat', 'Talk to a model'],
    ['Models', 'Browse, pull, and delete models'],
    ['Servers', 'Manage server connections'],
  ];
  for (const [title, subtitle] of entries) {
    const tile = find('Home tile').createInstance();
    tile.name = 'Home tile';
    append(tiles, tile);
    setProps(tile, { Title: title, Subtitle: subtitle });
  }
}

if (!find('Chat sessions')) {
  const screen = screenFrame('Chat sessions', 1, 0);
  appBar(screen, 'Detail', 'Chat');
  const sessions = region(screen, 'Sessions');
  const entries = [
    ['Debugging the proxy', 'llama3:8b · 5m ago'],
    ['New chat', 'qwen2.5-coder:7b · 2h ago'],
    ['Summarise release notes', 'llama3.2:3b · 3d ago'],
    ['Context length question', 'llama3:8b · Nov 2'],
  ];
  for (const [title, subtitle] of entries) {
    const card = find('Chat session card').createInstance();
    card.name = 'Chat session card';
    append(sessions, card);
    setProps(card, { Title: title, Subtitle: subtitle });
  }
  pinned(variantInstance('FAB', 'Label=New chat', screen, 'FAB'), SESSIONS_FAB_POSITION);
}

async function chatAppBar(parent) {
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
    chars: 'Proxy chat',
    style: 'text/titleLarge',
    fill: 'color/textPrimary',
    sizing: { h: 'FILL' },
  });
  title.textAutoResize = 'HEIGHT';
  const selector = variantInstance('Model selector', 'State=Closed', bar, 'Model selector');
  selector.layoutSizingHorizontal = 'FIXED';
  selector.resize(MODEL_SELECTOR_WIDTH, selector.height);
  instanceTextProp(selector, 'Selected', 'llama3.2:3b');
  iconInstance({
    parent: bar,
    icon: 'add_comment_outlined',
    size: 24,
    fill: 'color/textSecondary',
    name: 'ic_add_comment_outlined',
  });
  return bar;
}

function messageInstance(parent, role, props) {
  const message = variantInstance('Message', `Role=${role}`, parent, 'Message');
  if (role === 'User') message.layoutAlign = 'MAX';
  message.layoutSizingHorizontal = 'FIXED';
  message.resize(MESSAGE_WIDTH_ON_SCREEN, message.height);
  message.layoutSizingVertical = 'HUG';
  setProps(message, props);
  return message;
}

if (!find('Chat')) {
  const screen = screenFrame('Chat', 0, 1);
  await chatAppBar(screen);
  // Flutter's reversed list pins the newest message above the input.
  const messages = region(screen, 'Messages', {
    gap: 'spacing/sm',
    pad: { h: 'spacing/md', t: 'spacing/md', b: 'spacing/xs' },
    align: { main: 'MAX' },
  });
  messageInstance(messages, 'User', { Message: 'Can you check my proxy template?' });
  messageInstance(messages, 'Thinking', { Message: 'Your template has {url}, so it is valid.' });
  messageInstance(messages, 'Streaming', {});
  const input = find('Chat input').createInstance();
  input.name = 'Chat input';
  append(screen, input);
}

if (!find('Models')) {
  const screen = screenFrame('Models', 0, 2);
  appBar(screen, 'Refresh', 'Models');
  const pull = find('Pull bar').createInstance();
  pull.name = 'Pull bar';
  append(screen, pull);
  const search = find('Search field').createInstance();
  search.name = 'Search field';
  append(screen, search);
  instanceTextProp(search, 'Hint', 'Search models');
  const list = region(screen, 'Models list', { gap: 'spacing/sm', pad: { h: 'spacing/mdLg', v: 'spacing/sm' } });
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

async function serversScreen(name, column, row, provider = 'Off') {
  const screen = screenFrame(name, column, row);
  appBar(screen, 'Refresh', 'Servers');
  const discover = region(screen, 'Discover section', {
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

  const list = region(screen, 'Servers list', { gap: 'spacing/sm', pad: { h: 'spacing/mdLg', v: 'spacing/sm' } });
  const entries = [
    ['Yes', 'Reachable', {}],
    ['No', 'Reachable', { URL: 'http://192.168.1.31:1234' }],
    ['No', 'Unreachable', { Name: 'Laptop', URL: 'http://localhost:11434' }],
  ];
  for (const [active, status, props] of entries) {
    const card = variantInstance('Server card', `Active=${active}, Status=${status}`, list, 'Server card');
    setProps(card, props);
  }
  const editor = variantInstance('Web search editor', `Provider=${provider}, Field State=Default`, screen, 'Web search editor');
  const footerTop = SCREEN_HEIGHT - editor.height;
  absolute(editor, 0, footerTop);
  pinned(variantInstance('FAB', 'Label=Add server', screen, 'FAB'), { x: SERVERS_FAB_X, y: footerTop - FAB_GAP - FAB_HEIGHT });
  return screen;
}

if (!find('Servers')) {
  await serversScreen('Servers', 0, 3, 'Exa');
}

if (!find('Dialog: add server')) {
  const screen = await serversScreen('Dialog: add server', 0, 4);
  const scrim = figma.createRectangle();
  scrim.name = 'scrim';
  append(screen, scrim);
  scrim.resize(SCREEN_WIDTH, SCREEN_HEIGHT);
  scrim.fills = [solid('color/textPrimary')];
  bindFill(scrim, 'color/textPrimary');
  scrim.opacity = SCRIM_OPACITY;
  absolute(scrim, 0, 0);
  const dialog = find('Dialog server edit').createInstance();
  dialog.name = 'Dialog server edit';
  append(screen, dialog);
  pinned(dialog, DIALOG_POSITION);
}

JSON.stringify(page().children.filter((c) => c.y >= SCREENS_Y).map((c) => [c.id, c.type, c.name]));
