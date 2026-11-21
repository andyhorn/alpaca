const MESSAGES_Y = 2300;
const MESSAGE_WIDTH = 480;
const DIALOG_WIDTH = 358;
const PROMPT_FIELD_HEIGHT = 160;
const SAMPLE_REPLY = 'The quick brown alpaca jumps over the lazy dog.';

const partOf = (component, name) => component.children.find((c) => c.name === name);

const MESSAGE_ROLES = {
  User: {
    label: 'You',
    fill: 'color/primaryContainer',
    text: 'color/onPrimaryContainer',
    radius: { tl: 'radius/mdLg', tr: 'radius/mdLg', br: 'radius/xs', bl: 'radius/mdLg' },
  },
  Assistant: { label: 'Assistant', fill: 'color/surface', stroke: 'color/border', text: 'color/textPrimary' },
  Streaming: { label: 'Assistant', fill: 'color/surface', stroke: 'color/border', text: 'color/textPrimary' },
  Thinking: { label: 'Assistant', fill: 'color/surface', stroke: 'color/border', text: 'color/textPrimary' },
  Stopped: { label: 'Assistant', fill: 'color/surface', stroke: 'color/border', text: 'color/textPrimary' },
};
const ASSISTANT_RADIUS = { tl: 'radius/mdLg', tr: 'radius/mdLg', br: 'radius/mdLg', bl: 'radius/xs' };

async function messageText(parent, chars) {
  const body = await text({
    parent,
    name: 'Message',
    chars,
    style: 'text/bodyMedium',
    fill: MESSAGE_ROLES[parent.name.slice('Role='.length)].text,
    sizing: { h: 'FILL' },
  });
  body.textAutoResize = 'HEIGHT';
  return body;
}

async function thoughtRow(parent) {
  const row = frame({
    parent,
    name: 'thought',
    layout: 'H',
    gap: 'spacing/xs',
    align: { main: 'MIN', cross: 'CENTER' },
    sizing: { h: 'HUG', v: 'HUG' },
  });
  iconInstance({ parent: row, icon: 'psychology_outlined', size: 14, fill: 'color/textSecondary', name: 'ic_psychology_outlined' });
  await text({ parent: row, name: 'Thought label', chars: 'Thought process', style: 'text/labelSmall', fill: 'color/textSecondary' });
  iconInstance({ parent: row, icon: 'expand_more', size: 16, fill: 'color/textSecondary', name: 'ic_expand_more' });
  return row;
}

async function messageVariant(role) {
  const spec = MESSAGE_ROLES[role];
  const bubble = frame({
    name: `Role=${role}`,
    layout: 'V',
    gap: 'spacing/xs',
    align: { main: 'MIN', cross: 'MIN' },
    pad: { h: 'spacing/mdLg', v: 'spacing/md' },
    radius: spec.radius ?? ASSISTANT_RADIUS,
    fill: spec.fill,
    stroke: spec.stroke,
    width: MESSAGE_WIDTH,
    sizing: { h: 'FIXED', v: 'HUG' },
  });
  await text({ parent: bubble, name: 'Role', chars: spec.label, style: 'text/labelSmall', fill: spec.text });
  if (role === 'Streaming') {
    const row = frame({
      parent: bubble,
      name: 'spinner row',
      layout: 'H',
      pad: { v: 'spacing/xs' },
      sizing: { h: 'HUG', v: 'HUG' },
    });
    const spinner = find('Spinner').children.find((c) => c.name === 'Size=14').createInstance();
    spinner.name = 'Spinner';
    append(row, spinner);
  }
  if (role === 'Thinking') {
    await thoughtRow(bubble);
    await text({ parent: bubble, name: 'Tool call', chars: '🛠 fetch_url', style: 'text/labelSmall', fill: 'color/textSecondary' });
  }
  if (role !== 'Streaming') {
    await messageText(bubble, role === 'Thinking' ? 'I fetched the page and the proxy template looks correct.' : SAMPLE_REPLY);
  }
  if (role === 'Stopped') {
    await text({ parent: bubble, name: 'Stopped label', chars: 'Stopped', style: 'text/labelSmall', fill: 'color/textSecondary' });
  }

  const component = figma.createComponentFromNode(bubble);
  textProp(component, partOf(component, 'Role'), 'Role label', spec.label);
  if (role === 'Thinking') {
    const thought = partOf(component, 'thought');
    textProp(component, partOf(thought, 'Thought label'), 'Thought label', 'Thought process');
    boolProp(component, thought, 'Show thought', true);
    textProp(component, partOf(component, 'Tool call'), 'Tool call', '🛠 fetch_url');
    boolProp(component, partOf(component, 'Tool call'), 'Show tool call', true);
  }
  if (role !== 'Streaming') {
    const reply = role === 'Thinking' ? 'I fetched the page and the proxy template looks correct.' : SAMPLE_REPLY;
    textProp(component, partOf(component, 'Message'), 'Message', reply);
  }
  return component;
}

if (!find('Message')) {
  const comps = [];
  for (const role of Object.keys(MESSAGE_ROLES)) comps.push(await messageVariant(role));
  const set = variantSet('Message', comps);
  arrangeVariants(set, 30, 30);
  set.x = 0;
  set.y = MESSAGES_Y;
}

function dialogShell(name) {
  const shell = frame({
    name,
    layout: 'V',
    gap: 'spacing/mdLg',
    align: { main: 'MIN', cross: 'MIN' },
    pad: { all: 'spacing/xl' },
    radius: 'radius/lg',
    fill: 'color/surface',
    width: DIALOG_WIDTH,
    sizing: { h: 'FIXED', v: 'HUG' },
  });
  shadow(shell, 'elevation/level3');
  return shell;
}

async function dialogText(parent, name, chars, style, fill, align) {
  const node = await text({ parent, name, chars, style, fill, align, sizing: { h: 'FILL' } });
  node.textAutoResize = 'HEIGHT';
  return node;
}

function dialogActions(parent, buttons) {
  const actions = frame({
    parent,
    name: 'actions',
    layout: 'H',
    gap: 'spacing/sm',
    align: { main: 'MAX', cross: 'CENTER' },
    sizing: { h: 'FILL', v: 'HUG' },
  });
  for (const [type, label] of buttons) {
    const button = variantInstance('Button', `Type=${type}, State=Default`, actions, 'Button');
    instanceTextProp(button, 'Label', label);
  }
  return actions;
}

function fieldInstance(parent) {
  const field = variantInstance('Field', 'State=Default', parent, 'Field');
  field.layoutSizingHorizontal = 'FILL';
  return field;
}

function placeDialog(component, column) {
  component.x = 640 + column * 440;
  component.y = MESSAGES_Y;
}

if (!find('Dialog confirm delete')) {
  const title = 'Delete chat?';
  const body = '"Debugging the proxy" will be deleted permanently. This cannot be undone.';
  const shell = dialogShell('Dialog confirm delete');
  await dialogText(shell, 'Title', title, 'text/titleLarge', 'color/textPrimary');
  await dialogText(shell, 'Body', body, 'text/bodyMedium', 'color/textPrimary');
  dialogActions(shell, [['Tertiary', 'Cancel'], ['Primary', 'Delete']]);
  const component = figma.createComponentFromNode(shell);
  textProp(component, partOf(component, 'Title'), 'Title', title);
  textProp(component, partOf(component, 'Body'), 'Body', body);
  placeDialog(component, 0);
}

if (!find('Dialog server edit')) {
  const title = 'Add server';
  const shell = dialogShell('Dialog server edit');
  await dialogText(shell, 'Title', title, 'text/titleLarge', 'color/textPrimary');
  const backend = variantInstance('Segmented backend', 'Selected=Ollama', shell, 'Segmented backend');
  backend.layoutSizingHorizontal = 'FILL';
  const name = fieldInstance(shell);
  instanceTextProp(name, 'Label', 'Name');
  instanceTextProp(name, 'Value', 'Home server');
  instanceTextProp(name, 'Helper', 'Home server');
  const url = fieldInstance(shell);
  instanceTextProp(url, 'Label', 'Server URL');
  instanceTextProp(url, 'Value', 'http://localhost:11434');
  instanceTextProp(url, 'Helper', 'Trailing /v1 is removed when saving');
  variantInstance('Status line', 'Status=Reachable', shell, 'Status line');
  dialogActions(shell, [['Tertiary', 'Cancel'], ['Secondary', 'Test'], ['Primary', 'Save']]);
  const component = figma.createComponentFromNode(shell);
  textProp(component, partOf(component, 'Title'), 'Title', title);
  placeDialog(component, 1);
}

if (!find('Dialog system prompt')) {
  const title = 'System prompt';
  const caption = 'Applies to chats on this server while it is the active server.';
  const label = 'Global system prompt';
  const value = 'You are a concise assistant. Prefer short answers and show code in fenced blocks.';
  const counter = '84 / 4096';
  const shell = dialogShell('Dialog system prompt');
  await dialogText(shell, 'Title', title, 'text/titleLarge', 'color/textPrimary');
  await dialogText(shell, 'Caption', caption, 'text/bodySmall', 'color/textSecondary');
  const field = frame({
    parent: shell,
    name: 'prompt field',
    layout: 'V',
    gap: 'spacing/xs',
    align: { main: 'MIN', cross: 'MIN' },
    pad: { h: 'spacing/mdLg', v: 'spacing/md' },
    radius: 'radius/sm2',
    stroke: 'color/border',
    height: PROMPT_FIELD_HEIGHT,
    sizing: { h: 'FILL', v: 'FIXED' },
  });
  await text({ parent: field, name: 'Label', chars: label, style: 'text/labelSmall', fill: 'color/textSecondary' });
  await dialogText(field, 'Value', value, 'text/bodyMedium', 'color/textPrimary');
  await dialogText(shell, 'Counter', counter, 'text/bodySmall', 'color/textTertiary', 'RIGHT');
  dialogActions(shell, [['Tertiary', 'Close'], ['Primary', 'Save']]);
  const component = figma.createComponentFromNode(shell);
  const fieldPart = partOf(component, 'prompt field');
  textProp(component, partOf(component, 'Title'), 'Title', title);
  textProp(component, partOf(component, 'Caption'), 'Caption', caption);
  textProp(component, partOf(fieldPart, 'Label'), 'Prompt label', label);
  textProp(component, partOf(fieldPart, 'Value'), 'Prompt value', value);
  textProp(component, partOf(component, 'Counter'), 'Counter', counter);
  placeDialog(component, 2);
}

if (!find('Dialog model load')) {
  const title = 'qwen2.5-coder:7b';
  const shell = dialogShell('Dialog model load');
  await dialogText(shell, 'Title', title, 'text/titleLarge', 'color/textPrimary');
  fieldInstance(shell);
  dialogActions(shell, [['Tertiary', 'Cancel'], ['Primary', 'Load']]);
  const component = figma.createComponentFromNode(shell);
  textProp(component, partOf(component, 'Title'), 'Title', title);
  placeDialog(component, 3);
}

const SNACKBAR_WIDTH = 358;
const SNACKBAR_MESSAGE = 'Conversation cleared';
const SNACKBAR_ACTION = 'Undo';

if (!find('Snackbar')) {
  const bar = frame({
    name: 'Snackbar',
    layout: 'H',
    gap: 'spacing/sm',
    align: { main: 'MIN', cross: 'CENTER' },
    pad: { l: 'spacing/mdLg', r: 'spacing/sm' },
    radius: 'radius/sm2',
    fill: 'color/inverseSurface',
    width: SNACKBAR_WIDTH,
    sizing: { h: 'FIXED', v: 'HUG' },
  });
  shadow(bar, 'elevation/level3');
  await dialogText(bar, 'Message', SNACKBAR_MESSAGE, 'text/bodyMedium', 'color/onInverseSurface');
  const action = frame({
    parent: bar,
    name: 'Undo button',
    layout: 'H',
    align: { main: 'CENTER', cross: 'CENTER' },
    pad: { h: 'spacing/mdLg', v: 'spacing/md' },
    radius: 'radius/sm2',
    sizing: { h: 'HUG', v: 'HUG' },
  });
  await text({ parent: action, name: 'Label', chars: SNACKBAR_ACTION, style: 'text/labelLarge', fill: 'color/inversePrimary' });
  const component = figma.createComponentFromNode(bar);
  textProp(component, partOf(component, 'Message'), 'Message', SNACKBAR_MESSAGE);
  textProp(component, partOf(partOf(component, 'Undo button'), 'Label'), 'Action label', SNACKBAR_ACTION);
  placeDialog(component, 5);
}

const STATUS_LABEL_WIDTH = 88;
const STATUS_BAR_HEIGHT = 6;
const STATUS_BAR_WIDTH = 156;
const STATUS_ROWS = [
  ['Model', 'llama3.2:3b'],
  ['Server', 'http://localhost:11434'],
  ['Messages', '4 sent · 4 replies'],
  ['Tool calls', 'fetch_url ×2 · 1 failed'],
  ['Created', 'Nov 12, 14:02'],
  ['Updated', 'Nov 12, 14:20'],
  ['Tokens', '3,420 prompt · 910 completion processed'],
];
const STATUS_CONTEXT = '4,120 / 8,192 tokens';

async function statusRow(parent, label, value) {
  const row = frame({
    parent,
    name: label,
    layout: 'H',
    gap: 'spacing/sm',
    align: { main: 'MIN', cross: 'MIN' },
    sizing: { h: 'FILL', v: 'HUG' },
  });
  const key = await text({
    parent: row,
    name: 'Label',
    chars: label,
    style: 'text/bodySmall',
    fill: 'color/textSecondary',
    width: STATUS_LABEL_WIDTH,
  });
  key.textAutoResize = 'HEIGHT';
  await dialogText(row, 'Value', value, 'text/bodyMedium', 'color/textPrimary');
  return row;
}

if (!find('Dialog status')) {
  const title = 'Conversation status';
  const shell = dialogShell('Dialog status');
  await dialogText(shell, 'Title', title, 'text/titleLarge', 'color/textPrimary');
  const details = frame({
    parent: shell,
    name: 'details',
    layout: 'V',
    gap: 'spacing/sm',
    sizing: { h: 'FILL', v: 'HUG' },
  });
  for (const [label, value] of STATUS_ROWS) await statusRow(details, label, value);
  await statusRow(details, 'Context', STATUS_CONTEXT);
  const track = frame({
    parent: details,
    name: 'context track',
    layout: 'H',
    radius: 'radius/full',
    fill: 'color/surfaceVariant',
    height: STATUS_BAR_HEIGHT,
    clip: true,
    sizing: { h: 'FILL', v: 'FIXED' },
  });
  const bar = figma.createRectangle();
  bar.name = 'bar';
  append(track, bar);
  bar.resize(STATUS_BAR_WIDTH, STATUS_BAR_HEIGHT);
  bar.fills = [solid('color/primary')];
  bindFill(bar, 'color/primary');
  dialogActions(shell, [['Tertiary', 'Close']]);
  const component = figma.createComponentFromNode(shell);
  textProp(component, partOf(component, 'Title'), 'Title', title);
  placeDialog(component, 4);
}

JSON.stringify(page().children.filter((c) => c.y >= MESSAGES_Y).map((c) => [c.id, c.type, c.name]));
