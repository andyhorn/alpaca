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
// Scaffold places the extended FAB (a fixed 56 px) 16 px above the bottom edge.
const FAB_HEIGHT = 56;
const FAB_GAP = 16;
const FAB_Y_NO_FOOTER = SCREEN_HEIGHT - FAB_GAP - FAB_HEIGHT;
const SESSIONS_FAB_POSITION = { x: 231, y: FAB_Y_NO_FOOTER };
// Natural width of the longest Meta line on the Models screen; the component's fixed 195 wraps it.
const WIDE_META_WIDTH = 199;
// The picker sits above the input field: the Chat input bar pads its field 8 px from the top, and the picker floats 4 px above the field.
const INPUT_TOP_INSET = 8;
const PICKER_GAP = 4;
const PICKER_X = 12;
const SNACKBAR_X = 16;
const SNACKBAR_BOTTOM_GAP = 16;
const EMPTY_ICON_SIZE = 48;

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

function addScrim(screen) {
  const scrim = figma.createRectangle();
  scrim.name = 'scrim';
  append(screen, scrim);
  scrim.resize(SCREEN_WIDTH, SCREEN_HEIGHT);
  scrim.fills = [solid('color/textPrimary')];
  bindFill(scrim, 'color/textPrimary');
  scrim.opacity = SCRIM_OPACITY;
  absolute(scrim, 0, 0);
  return scrim;
}

async function chatAppBar(parent, title = 'Proxy chat') {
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
  const titleText = await text({
    parent: bar,
    name: 'Title',
    chars: title,
    style: 'text/titleLarge',
    fill: 'color/textPrimary',
    sizing: { h: 'FILL' },
  });
  titleText.textAutoResize = 'HEIGHT';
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

async function chatBoard(name, column, row, replies) {
  const screen = screenFrame(name, column, row);
  await chatAppBar(screen);
  // Flutter's reversed list pins the newest message above the input.
  const messages = region(screen, 'Messages', {
    gap: 'spacing/sm',
    pad: { h: 'spacing/md', t: 'spacing/md', b: 'spacing/xs' },
    align: { main: 'MAX' },
  });
  messageInstance(messages, 'User', { Message: 'Can you check my proxy template?' });
  for (const [role, props] of replies) messageInstance(messages, role, props);
  const input = find('Chat input').createInstance();
  input.name = 'Chat input';
  append(screen, input);
  return { screen, input };
}

if (!find('Chat')) {
  await chatBoard('Chat', 0, 1, [
    ['Thinking', { Message: 'Your template has {url}, so it is valid.' }],
    ['Streaming', {}],
  ]);
}

if (!find('Chat (picker)')) {
  const { screen, input } = await chatBoard('Chat (picker)', 2, 1, [
    ['Assistant', { Message: 'Your template has {url}, so it is valid.' }],
  ]);
  instanceTextProp(input, 'Hint', '/');
  const typed = input.children.find((c) => c.name === 'input field').children.find((c) => c.name === 'Hint');
  typed.fills = [solid('color/textPrimary')];
  bindFill(typed, 'color/textPrimary');
  const picker = variantInstance('Slash command picker', 'Filter=All', screen, 'Slash command picker');
  const anchorY = SCREEN_HEIGHT - input.height + INPUT_TOP_INSET;
  pinned(picker, { x: PICKER_X, y: anchorY - PICKER_GAP - picker.height });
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

async function serversScreen(name, column, row) {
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
  pinned(variantInstance('FAB', 'Label=Add server', screen, 'FAB'), { x: SERVERS_FAB_X, y: FAB_Y_NO_FOOTER });
  return screen;
}

if (!find('Servers')) {
  await serversScreen('Servers', 0, 3);
}

if (!find('Dialog: add server')) {
  const screen = await serversScreen('Dialog: add server', 0, 4);
  addScrim(screen);
  const dialog = find('Dialog server edit').createInstance();
  dialog.name = 'Dialog server edit';
  append(screen, dialog);
  pinned(dialog, DIALOG_POSITION);
}

if (!find('Dialog: status')) {
  const { screen } = await chatBoard('Dialog: status', 2, 4, [
    ['Thinking', { Message: 'Your template has {url}, so it is valid.' }],
    ['Assistant', { Message: 'Anything else you want me to check?' }],
  ]);
  addScrim(screen);
  const dialog = find('Dialog status').createInstance();
  dialog.name = 'Dialog status';
  append(screen, dialog);
  pinned(dialog, { x: DIALOG_POSITION.x, y: Math.round((SCREEN_HEIGHT - dialog.height) / 2) });
}

if (!find('Chat (cleared)')) {
  const screen = screenFrame('Chat (cleared)', 2, 2);
  await chatAppBar(screen, 'New chat');
  const body = region(screen, 'Body', { align: { main: 'CENTER', cross: 'CENTER' } });
  const empty = find('Empty state').createInstance();
  empty.name = 'Empty state';
  append(body, empty);
  setProps(empty, { Title: 'Start a conversation', Message: 'Pick a model and send your first message.' });
  const slot = empty.children[0];
  const base = iconComponent('chat_bubble_outline');
  slot.resize(base.width, base.height);
  slot.swapComponent(base);
  slot.resize(EMPTY_ICON_SIZE, EMPTY_ICON_SIZE);
  slot.name = 'ic_chat_bubble_outline';
  for (const vec of vectorsIn(slot)) {
    vec.fills = [solid('color/textTertiary')];
    bindFill(vec, 'color/textTertiary');
  }
  const input = find('Chat input').createInstance();
  input.name = 'Chat input';
  append(screen, input);
  instanceTextProp(input, 'Hint', 'Send a message');
  const snackbar = find('Snackbar').createInstance();
  snackbar.name = 'Snackbar';
  append(screen, snackbar);
  pinned(snackbar, { x: SNACKBAR_X, y: SCREEN_HEIGHT - SNACKBAR_BOTTOM_GAP - snackbar.height });
}

JSON.stringify(page().children.filter((c) => c.y >= SCREENS_Y).map((c) => [c.id, c.type, c.name]));
