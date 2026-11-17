const DARK_STEP_X = 440;

const DARK_CLONES = [
  'Home',
  'Chat sessions',
  'Chat',
  'Models',
  'Servers',
  'Dialog: add server',
  'Chat (empty)',
  'Chat (no models)',
  'Chat sessions (empty)',
  'Chat sessions (error)',
  'Models (empty)',
  'Models (pulling)',
  'Servers (empty)',
  'Servers (discovered)',
  'Dialog: delete chat',
  'Dialog: load model',
  'Dialog: system prompt',
  'Settings',
  'Settings (web)',
  'Chat (picker)',
  'Dialog: status',
  'Chat (cleared)',
];

// Light x + 440 is occupied for Home: Chat sessions (light) sits there, so its twin takes the next free slot in the row.
const DARK_POSITION_OVERRIDES = { Home: { x: 1360, y: 5200 } };

const DIALOG_SCREEN_PREFIX = 'Dialog: ';
const SCRIM_NAME = 'scrim';
const SCRIM_DARK_FILL = 'color/surfaceContainerLowest';

function darkenScrim(clone) {
  const scrim = find(SCRIM_NAME, clone);
  if (!scrim) throw new Error(`${clone.name} has no ${SCRIM_NAME}`);
  scrim.fills = [solid(SCRIM_DARK_FILL)];
  bindFill(scrim, SCRIM_DARK_FILL);
  setMode(scrim, MODE_COLLECTION, 'Dark');
}

// Writing a clone of the Dialog: add server screen fails ("Ambiguous instance geometry address"); a fresh instance of the same component in the clone writes fine.
const FRESH_DIALOG_SCREENS = { 'Dialog: add server': 'Dialog server edit' };

function freshDialogInstance(clone, componentName) {
  const old = find(componentName, clone);
  const { x, y } = old;
  old.remove();
  const instance = find(componentName).createInstance();
  instance.name = componentName;
  append(clone, instance);
  absolute(instance, x, y);
}

// A clone loses the overrides on the swapped Disabled send button once saved, so Chat (no models) gets a fresh Chat input with the same Hint and the overrides applied again (as 41-screens-tier2.js does).
function restoreDisabledSend(clone) {
  const old = find('Chat input', clone);
  const hintKey = Object.keys(old.componentProperties).find((k) => k.startsWith('Hint#'));
  const hint = old.componentProperties[hintKey].value;
  old.remove();
  const input = find('Chat input').createInstance();
  input.name = 'Chat input';
  append(clone, input);
  instanceTextProp(input, 'Hint', hint);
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

// The typed "/" on Chat (picker) is the Hint text recoloured to textPrimary, an override the clone also loses, so the clone gets a fresh Chat input with it applied again. Re-appending the picker keeps it above the input.
function restoreTypedInput(clone) {
  const old = find('Chat input', clone);
  const hintKey = Object.keys(old.componentProperties).find((k) => k.startsWith('Hint#'));
  const hint = old.componentProperties[hintKey].value;
  old.remove();
  const input = find('Chat input').createInstance();
  input.name = 'Chat input';
  append(clone, input);
  instanceTextProp(input, 'Hint', hint);
  const typed = find('input field', input).children.find((c) => c.name === 'Hint');
  typed.fills = [solid('color/textPrimary')];
  bindFill(typed, 'color/textPrimary');
  append(clone, find('Slash command picker', clone));
}

// The same save-time loss hits the icon swapped inside the Empty state of these screens, so the clone gets a fresh Empty state (as swapIcon in 41-screens-tier2.js does).
const FRESH_EMPTY_ICON_SCREENS = {
  'Chat (empty)': 'chat_bubble_outline',
  'Chat (cleared)': 'chat_bubble_outline',
  'Chat (no models)': 'dns_outlined',
  'Models (empty)': 'dns_outlined',
  'Servers (empty)': 'dns_outlined',
};
const EMPTY_ICON_SIZE = 48;

function restoreEmptyIcon(clone, icon) {
  const body = find('Body', clone);
  const old = find('Empty state', body);
  const props = {};
  for (const key of Object.keys(old.componentProperties)) {
    props[key.split('#')[0]] = old.componentProperties[key].value;
  }
  old.remove();
  const empty = find('Empty state').createInstance();
  empty.name = 'Empty state';
  append(body, empty);
  for (const [name, value] of Object.entries(props)) instanceTextProp(empty, name, value);
  const slot = empty.children[0];
  const base = iconComponent(icon);
  slot.resize(base.width, base.height);
  slot.swapComponent(base);
  slot.resize(EMPTY_ICON_SIZE, EMPTY_ICON_SIZE);
  slot.name = `ic_${icon}`;
  for (const vec of vectorsIn(slot)) {
    vec.fills = [solid('color/textTertiary')];
    bindFill(vec, 'color/textTertiary');
  }
}

function darkClone(lightName) {
  const darkName = `${lightName} (Dark)`;
  if (find(darkName)) return null;
  const light = find(lightName);
  if (!light) throw new Error(`light screen ${lightName} not found`);
  const clone = light.clone();
  clone.name = darkName;
  const override = DARK_POSITION_OVERRIDES[lightName];
  clone.x = override ? override.x : light.x + DARK_STEP_X;
  clone.y = override ? override.y : light.y;
  if (FRESH_DIALOG_SCREENS[lightName]) freshDialogInstance(clone, FRESH_DIALOG_SCREENS[lightName]);
  if (lightName === 'Chat (no models)') restoreDisabledSend(clone);
  if (lightName === 'Chat (picker)') restoreTypedInput(clone);
  if (FRESH_EMPTY_ICON_SCREENS[lightName]) restoreEmptyIcon(clone, FRESH_EMPTY_ICON_SCREENS[lightName]);
  setMode(clone, MODE_COLLECTION, 'Dark');
  if (lightName.startsWith(DIALOG_SCREEN_PREFIX)) darkenScrim(clone);
  return clone;
}

for (const name of DARK_CLONES) darkClone(name);

// Components (Dark): the rows, in order, as [component or set name, variant name | null].
const COMPONENTS_DARK_NAME = 'Components (Dark)';
const COMPONENTS_DARK_POSITION = { x: 5000, y: 3000 };
const COMPONENT_ROWS = [
    [
      ['Spinner', 'Size=14'],
      ['Spinner', 'Size=20'],
      ['Spinner', 'Size=24'],
      ['Chip', null],
      ['Status line', 'Status=Reachable'],
      ['Status line', 'Status=Unreachable'],
      ['Status line', 'Status=Testing'],
      ['Banner', 'Kind=Error'],
      ['Banner', 'Kind=Info'],
      ['Empty state', null],
    ],
    [
      ['App bar', 'Kind=Home'],
      ['App bar', 'Kind=Detail'],
      ['App bar', 'Kind=Refresh'],
      ['FAB', 'Label=New chat'],
      ['FAB', 'Label=Add server'],
      ['Icon button filled', 'State=Enabled'],
      ['Icon button filled', 'State=Disabled'],
      ['Field', 'State=Default'],
      ['Field', 'State=Error'],
      ['Segmented backend', 'Selected=Ollama'],
      ['Segmented backend', 'Selected=LM Studio'],
      ['Segmented search', 'Selected=Off'],
      ['Segmented search', 'Selected=Exa'],
      ['Segmented search', 'Selected=Brave'],
      ['Model selector', 'State=Closed'],
      ['Model selector', 'State=Open'],
    ],
    [
      ['Search field', null],
      ['Pull bar', null],
      ['Chat input', null],
      ['Chat session card', null],
      ['Home tile', null],
      ['Pull progress', null],
      ['Proxy editor', null],
      ['Web search editor', 'Provider=Off, Field State=Default'],
      ['Web search editor', 'Provider=Exa, Field State=Default'],
      ['Web search editor', 'Provider=Brave, Field State=Default'],
      ['Web search editor', 'Provider=Exa, Field State=Error'],
      ['Slash command picker', 'Filter=All'],
      ['Slash command picker', 'Filter=Rename'],
    ],
    [
      ['Button', 'Type=Primary, State=Default'],
      ['Button', 'Type=Primary, State=Disabled'],
      ['Button', 'Type=Secondary, State=Default'],
      ['Button', 'Type=Secondary, State=Disabled'],
      ['Button', 'Type=Tertiary, State=Default'],
      ['Button', 'Type=Tertiary, State=Disabled'],
      ['Text Field', null],
      ['Search Bar', null],
      ['Card', 'Elevation=Default'],
      ['Card', 'Elevation=Elevated'],
      ['Message', 'Role=Thinking'],
      ['Message', 'Role=Streaming'],
      ['Message', 'Role=User'],
      ['Message', 'Role=Assistant'],
      ['Message', 'Role=Stopped'],
    ],
    [
      ['Server card', 'Active=Yes, Status=Reachable'],
      ['Server card', 'Active=Yes, Status=Unreachable'],
      ['Server card', 'Active=No, Status=Reachable'],
      ['Server card', 'Active=No, Status=Unreachable'],
      ['Model card', 'Loaded=No'],
      ['Model card', 'Loaded=Yes'],
      ['Discovered server card', 'Kind=Ollama'],
      ['Discovered server card', 'Kind=Other'],
    ],
    [
      ['Dialog confirm delete', null],
      ['Dialog server edit', null],
      ['Dialog system prompt', null],
      ['Dialog model load', null],
      ['Dialog status', null],
      ['Snackbar', null],
    ],
];

function componentInstance([componentName, variantName], parent) {
  if (variantName) return variantInstance(componentName, variantName, parent, componentName);
  const instance = find(componentName).createInstance();
  instance.name = componentName;
  append(parent, instance);
  if (componentName === 'Text Field') darkTextFieldHint(instance);
  return instance;
}

// The Flutter dark input hint is textTertiary; the component binds textSecondary, which is the light hint.
function darkTextFieldHint(instance) {
  const hint = instance.children.find((c) => c.name === 'Placeholder');
  hint.fills = [solid('color/textTertiary')];
  bindFill(hint, 'color/textTertiary');
}

function componentsDark() {
  if (find(COMPONENTS_DARK_NAME)) return;
  const board = frame({
    name: COMPONENTS_DARK_NAME,
    layout: 'V',
    gap: 'spacing/xxl',
    pad: { all: 'spacing/xxl' },
    fill: 'color/background',
    sizing: { h: 'HUG', v: 'HUG' },
  });
  board.x = COMPONENTS_DARK_POSITION.x;
  board.y = COMPONENTS_DARK_POSITION.y;
  for (const items of COMPONENT_ROWS) {
    const row = frame({ parent: board, name: 'row', layout: 'H', gap: 'spacing/xl', sizing: { h: 'HUG', v: 'HUG' } });
    for (const item of items) componentInstance(item, row);
  }
  setMode(board, MODE_COLLECTION, 'Dark');
}

componentsDark();

JSON.stringify(page().children.filter((c) => c.name.endsWith('(Dark)')).map((c) => [c.id, c.name, c.x, c.y, c.explicitVariableModes]));
