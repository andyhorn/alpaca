const CONTROLS_Y = 720;
const BANNER_Y = 320;
const DISABLED_OPACITY = 0.38;
const BUTTON_TYPES = {
  Primary: { fill: 'color/primary', label: 'color/onPrimary' },
  Secondary: { fill: 'color/secondaryContainer', stroke: 'color/border', label: 'color/onSecondaryContainer' },
  Tertiary: { label: 'color/primary' },
};
const BUTTON_STATES = ['Default', 'Disabled'];
const FAB_HEIGHT = 56;
const BACKEND_LABELS = ['Ollama', 'LM Studio'];
const SEARCH_LABELS = ['Off', 'Exa', 'Brave'];
const SEGMENTED_SEARCH_OFFSET_Y = 260;
const BUTTON_GRID = { pad: 30, colStep: 200, rowStep: 80, width: 98, height: 48 };

const part = (component, name) => component.children.find((c) => c.name === name);

// Types run down the rows and states across the columns.
function placeButtonGrid(set) {
  const { pad, colStep, rowStep, width, height } = BUTTON_GRID;
  for (const variant of set.children) {
    const [type, state] = variant.name.split(', ').map((p) => p.split('=')[1]);
    variant.x = pad + BUTTON_STATES.indexOf(state) * colStep;
    variant.y = pad + Object.keys(BUTTON_TYPES).indexOf(type) * rowStep;
  }
  const cols = BUTTON_STATES.length - 1;
  const rows = Object.keys(BUTTON_TYPES).length - 1;
  set.resize(pad * 2 + cols * colStep + width, pad * 2 + rows * rowStep + height);
}

async function buttonVariant(type, state) {
  const spec = BUTTON_TYPES[type];
  const button = frame({
    name: `Type=${type}, State=${state}`,
    layout: 'H',
    align: { main: 'CENTER', cross: 'CENTER' },
    pad: { h: 'spacing/xl', v: 'spacing/md' },
    radius: 'radius/sm2',
    fill: spec.fill,
    stroke: spec.stroke,
    height: BUTTON_GRID.height,
    opacity: state === 'Disabled' ? DISABLED_OPACITY : undefined,
    sizing: { h: 'HUG', v: 'FIXED' },
  });
  await text({
    parent: button,
    name: 'Label',
    chars: 'Button',
    style: 'text/labelLarge',
    fill: spec.label,
  });
  const component = figma.createComponentFromNode(button);
  textProp(component, part(component, 'Label'), 'Label', 'Button');
  return component;
}

if (!find('Button')) {
  const comps = [];
  for (const type of Object.keys(BUTTON_TYPES)) {
    for (const state of BUTTON_STATES) comps.push(await buttonVariant(type, state));
  }
  const set = variantSet('Button', comps);
  placeButtonGrid(set);
  set.x = 0;
  set.y = CONTROLS_Y;
}

async function bannerVariant(kind, spec) {
  const banner = frame({
    name: `Kind=${kind}`,
    layout: 'H',
    gap: 'spacing/md',
    pad: { h: 'spacing/mdLg', v: 'spacing/sm' },
    align: { main: 'MIN', cross: 'CENTER' },
    fill: spec.fill,
    width: 390,
    sizing: { h: 'FIXED', v: 'HUG' },
  });
  iconInstance({ parent: banner, icon: spec.icon, size: 24, fill: spec.onFill, name: `ic_${spec.icon}` });
  const message = await text({
    parent: banner,
    name: 'Message',
    chars: spec.message,
    style: 'text/bodyMedium',
    fill: spec.onFill,
    sizing: { h: 'FILL' },
  });
  message.textAutoResize = 'HEIGHT';
  if (spec.retry) {
    const retry = variantInstance('Button', 'Type=Tertiary, State=Default', banner, 'Button');
    const labelKey = Object.keys(retry.componentProperties).find((k) => k.startsWith('Label#'));
    retry.setProperties({ [labelKey]: 'Retry' });
  }
  const closeButton = frame({
    parent: banner,
    name: 'Close button',
    layout: 'H',
    align: { main: 'MAX', cross: 'CENTER' },
    width: TOUCH_TARGET,
    height: TOUCH_TARGET,
    sizing: { h: 'FIXED', v: 'FIXED' },
  });
  iconInstance({ parent: closeButton, icon: 'close', size: 20, fill: spec.onFill, name: 'ic_close' });

  const component = figma.createComponentFromNode(banner);
  textProp(component, part(component, 'Message'), 'Message', spec.message);
  if (spec.retry) boolProp(component, part(component, 'Button'), 'Show retry', true);
  return component;
}

if (!find('Banner')) {
  const comps = [
    await bannerVariant('Error', {
      fill: 'color/errorContainer',
      onFill: 'color/onErrorContainer',
      icon: 'error_outline',
      message: 'Could not reach the server. Check the address and try again.',
      retry: true,
    }),
    await bannerVariant('Info', {
      fill: 'color/secondaryContainer',
      onFill: 'color/onSecondaryContainer',
      icon: 'info_outline',
      message: 'The selected model was unavailable, so another model was used.',
      retry: false,
    }),
  ];
  const set = variantSet('Banner', comps);
  arrangeVariants(set, 30, 32);
  set.x = 520;
  set.y = BANNER_Y;
}

async function iconButtonVariant(state, spec) {
  const button = frame({
    name: `State=${state}`,
    layout: 'H',
    align: { main: 'CENTER', cross: 'CENTER' },
    radius: 'radius/full',
    fill: spec.fill,
    width: 40,
    height: 40,
    sizing: { h: 'FIXED', v: 'FIXED' },
  });
  iconInstance({ parent: button, icon: 'send', size: 20, fill: spec.icon, name: 'ic_send' });
  return figma.createComponentFromNode(button);
}

if (!find('Icon button filled')) {
  const comps = [
    await iconButtonVariant('Enabled', { fill: 'color/primary', icon: 'color/onPrimary' }),
    await iconButtonVariant('Disabled', { fill: 'color/surfaceVariant', icon: 'color/textMuted' }),
  ];
  const set = variantSet('Icon button filled', comps);
  arrangeVariants(set);
  set.x = 400;
  set.y = CONTROLS_Y;
}

async function fieldVariant(state, spec) {
  const field = frame({
    name: `State=${state}`,
    layout: 'V',
    gap: 'spacing/xs',
    width: 320,
    sizing: { h: 'FIXED', v: 'HUG' },
  });
  const box = frame({
    parent: field,
    name: 'box',
    layout: 'V',
    gap: 'spacing/none',
    pad: { h: 'spacing/mdLg', v: 'spacing/sm' },
    radius: 'radius/sm2',
    stroke: spec.stroke,
    sizing: { h: 'FILL', v: 'HUG' },
  });
  await text({ parent: box, name: 'Label', chars: spec.label, style: 'text/labelSmall', fill: spec.labelFill });
  await text({ parent: box, name: 'Value', chars: spec.value, style: 'text/bodyMedium', fill: 'color/textPrimary' });
  const helper = await text({
    parent: field,
    name: 'Helper',
    chars: spec.helper,
    style: 'text/bodySmall',
    fill: spec.helperFill,
    sizing: { h: 'FILL' },
  });
  helper.textAutoResize = 'HEIGHT';
  const component = figma.createComponentFromNode(field);
  const boxPart = part(component, 'box');
  textProp(component, part(boxPart, 'Label'), 'Label', spec.label);
  textProp(component, part(boxPart, 'Value'), 'Value', spec.value);
  textProp(component, part(component, 'Helper'), 'Helper', spec.helper);
  return component;
}

if (!find('Field')) {
  const comps = [
    await fieldVariant('Default', {
      stroke: 'color/border',
      label: 'Context length (tokens)',
      labelFill: 'color/textSecondary',
      value: '4096',
      helper: 'Maximum 131,072',
      helperFill: 'color/textTertiary',
    }),
    await fieldVariant('Error', {
      stroke: 'color/error',
      label: 'Server URL',
      labelFill: 'color/error',
      value: 'localhost',
      helper: 'Enter an absolute http(s) address, e.g. http://localhost:11434',
      helperFill: 'color/error',
    }),
  ];
  const set = variantSet('Field', comps);
  arrangeVariants(set, 30, 40);
  set.x = 540;
  set.y = CONTROLS_Y;
}

if (!find('Text Field')) {
  const field = frame({
    name: 'Text Field',
    layout: 'H',
    align: { main: 'MIN', cross: 'CENTER' },
    pad: { h: 'spacing/mdLg', v: 'spacing/md' },
    radius: 'radius/sm2',
    fill: 'color/surfaceContainerHighest',
    stroke: 'color/border',
    width: 320,
    height: 48,
    sizing: { h: 'FIXED', v: 'FIXED' },
  });
  await text({
    parent: field,
    name: 'Placeholder',
    chars: 'Enter text...',
    style: 'text/bodyMedium',
    fill: 'color/textSecondary',
  });
  const component = figma.createComponentFromNode(field);
  textProp(component, part(component, 'Placeholder'), 'Placeholder', 'Enter text...');
  component.x = 960;
  component.y = CONTROLS_Y;
}

if (!find('Search Bar')) {
  const bar = frame({
    name: 'Search Bar',
    layout: 'H',
    gap: 'spacing/md',
    align: { main: 'MIN', cross: 'CENTER' },
    pad: { h: 'spacing/mdLg', v: 'spacing/md' },
    radius: 'radius/xl',
    fill: 'color/surfaceVariant',
    width: 320,
    height: 48,
    sizing: { h: 'FIXED', v: 'FIXED' },
  });
  const mark = figma.createEllipse();
  mark.name = 'Search icon';
  append(bar, mark);
  mark.resize(16, 16);
  mark.fills = [];
  mark.strokes = [solid('color/textTertiary')];
  mark.strokeWeight = BORDER_WIDTHS['border/widthFocus'];
  bind(mark, 'strokeWeight', 'border/widthFocus');
  bindStroke(mark, 'color/textTertiary');
  await text({
    parent: bar,
    name: 'Placeholder',
    chars: 'Search...',
    style: 'text/bodyMedium',
    fill: 'color/textSecondary',
  });
  const component = figma.createComponentFromNode(bar);
  textProp(component, part(component, 'Placeholder'), 'Placeholder', 'Search...');
  component.x = 960;
  component.y = CONTROLS_Y + 80;
}

if (!find('Search field')) {
  const field = frame({
    name: 'Search field',
    layout: 'H',
    gap: 'spacing/sm',
    align: { main: 'MIN', cross: 'CENTER' },
    pad: { h: 'spacing/mdLg', v: 'spacing/md' },
    radius: 'radius/sm2',
    stroke: 'color/border',
    width: 358,
    sizing: { h: 'FIXED', v: 'HUG' },
  });
  iconInstance({ parent: field, icon: 'search', size: 20, fill: 'color/textTertiary', name: 'ic_search' });
  const hint = await text({
    parent: field,
    name: 'Hint',
    chars: 'Search models',
    style: 'text/bodyMedium',
    fill: 'color/textTertiary',
    sizing: { h: 'FILL' },
  });
  hint.textAutoResize = 'HEIGHT';
  const component = figma.createComponentFromNode(field);
  textProp(component, part(component, 'Hint'), 'Hint', 'Search models');
  component.x = 960;
  component.y = CONTROLS_Y + 160;
}

async function segment(parent, label, selected) {
  const seg = frame({
    parent,
    name: label,
    layout: 'H',
    gap: 'spacing/sm',
    align: { main: 'CENTER', cross: 'CENTER' },
    pad: { h: 'spacing/mdLg', v: 'spacing/md' },
    fill: selected ? 'color/secondaryContainer' : undefined,
    sizing: { h: 'FILL', v: 'HUG' },
  });
  await text({
    parent: seg,
    name: 'Label',
    chars: label,
    style: 'text/labelLarge',
    fill: selected ? 'color/onSecondaryContainer' : 'color/textPrimary',
  });
}

async function segmentedVariant(selected, labels) {
  const pill = frame({
    name: `Selected=${selected}`,
    layout: 'H',
    align: { main: 'MIN', cross: 'CENTER' },
    radius: 'radius/full',
    stroke: 'color/border',
    clip: true,
    width: 310,
    sizing: { h: 'FIXED', v: 'HUG' },
  });
  for (const label of labels) await segment(pill, label, label === selected);
  const component = figma.createComponentFromNode(pill);
  for (const label of labels) {
    textProp(component, part(part(component, label), 'Label'), `${label} label`, label);
  }
  return component;
}

if (!find('Segmented backend')) {
  const comps = [];
  for (const label of BACKEND_LABELS) comps.push(await segmentedVariant(label, BACKEND_LABELS));
  const set = variantSet('Segmented backend', comps);
  arrangeVariants(set, 30, 22);
  set.x = 1320;
  set.y = CONTROLS_Y;
}

if (!find('Segmented search')) {
  const comps = [];
  for (const label of SEARCH_LABELS) comps.push(await segmentedVariant(label, SEARCH_LABELS));
  const set = variantSet('Segmented search', comps);
  arrangeVariants(set, 30, 22);
  set.x = 1320;
  set.y = CONTROLS_Y + SEGMENTED_SEARCH_OFFSET_Y;
}

const MODELS = [
  { name: 'llama3.2:3b', detail: '3B · Q4_K_M · 2.0 GB' },
  { name: 'qwen2.5-coder:7b', detail: '7B · Q4_K_M · 4.7 GB' },
  { name: 'nomic-embed-text', detail: '137M · F16 · 274 MB' },
];

async function modelRow(menu, model) {
  const row = frame({
    parent: menu,
    name: model.name,
    layout: 'V',
    gap: 'spacing/none',
    pad: { h: 'spacing/mdLg', v: 'spacing/sm' },
    sizing: { h: 'FILL', v: 'HUG' },
  });
  await text({ parent: row, name: 'Name', chars: model.name, style: 'text/bodyMedium', fill: 'color/textPrimary' });
  await text({ parent: row, name: 'Detail', chars: model.detail, style: 'text/labelSmall', fill: 'color/textTertiary' });
}

async function modelSelectorVariant(state) {
  const root = frame({
    name: `State=${state}`,
    layout: 'V',
    gap: 'spacing/xs',
    width: 240,
    sizing: { h: 'FIXED', v: 'HUG' },
  });
  const field = frame({
    parent: root,
    name: 'field',
    layout: 'H',
    gap: 'spacing/sm',
    align: { main: 'MIN', cross: 'CENTER' },
    pad: { h: 'spacing/md', v: 'spacing/sm' },
    sizing: { h: 'FILL', v: 'HUG' },
  });
  const selected = await text({
    parent: field,
    name: 'Selected',
    chars: MODELS[0].name,
    style: 'text/bodyMedium',
    fill: 'color/textPrimary',
    sizing: { h: 'FILL' },
  });
  selected.textAutoResize = 'HEIGHT';
  iconInstance({ parent: field, icon: 'arrow_drop_down', size: 20, fill: 'color/textSecondary', name: 'ic_arrow_drop_down' });
  if (state === 'Open') {
    const menu = frame({
      parent: root,
      name: 'menu',
      layout: 'V',
      gap: 'spacing/none',
      pad: { t: 'spacing/sm', b: 'spacing/sm' },
      radius: 'radius/md',
      fill: 'color/surface',
      sizing: { h: 'FILL', v: 'HUG' },
    });
    shadow(menu, 'elevation/level2');
    for (const model of MODELS) await modelRow(menu, model);
  }
  const component = figma.createComponentFromNode(root);
  textProp(component, part(part(component, 'field'), 'Selected'), 'Selected', MODELS[0].name);
  if (state === 'Open') {
    for (const [i, model] of MODELS.entries()) {
      const row = part(part(component, 'menu'), model.name);
      textProp(component, part(row, 'Name'), `Model ${i + 1} name`, model.name);
      textProp(component, part(row, 'Detail'), `Model ${i + 1} detail`, model.detail);
    }
  }
  return component;
}

if (!find('Model selector')) {
  const comps = [await modelSelectorVariant('Closed'), await modelSelectorVariant('Open')];
  const set = variantSet('Model selector', comps);
  arrangeVariants(set);
  set.x = 1730;
  set.y = CONTROLS_Y;
}

const SLASH_PICKER_WIDTH = 366;
const SLASH_COMMANDS = [
  { name: '/summarize', description: 'Summarize text concisely' },
  { name: '/explain', description: 'Explain step by step' },
  { name: '/translate', description: 'Translate into English or another language' },
  { name: '/fix', description: 'Fix grammar and spelling' },
  { name: '/rename', description: 'Rename this conversation', hint: '<title>' },
  { name: '/new', description: 'Start a new chat' },
  { name: '/status', description: 'Show conversation details' },
  { name: '/clear', description: 'Clear this conversation' },
];

async function slashCommandRow(menu, command, highlighted) {
  const row = frame({
    parent: menu,
    name: command.name,
    layout: 'V',
    gap: 'spacing/none',
    pad: { h: 'spacing/mdLg', v: 'spacing/sm' },
    fill: highlighted ? 'color/secondaryContainer' : undefined,
    sizing: { h: 'FILL', v: 'HUG' },
  });
  const title = frame({
    parent: row,
    name: 'title',
    layout: 'H',
    gap: 'spacing/sm',
    align: { main: 'MIN', cross: 'CENTER' },
    sizing: { h: 'FILL', v: 'HUG' },
  });
  const nameFill = highlighted ? 'color/onSecondaryContainer' : 'color/textPrimary';
  const detailFill = highlighted ? 'color/onSecondaryContainer' : 'color/textTertiary';
  await text({ parent: title, name: 'Name', chars: command.name, style: 'text/bodyMedium', fill: nameFill });
  if (command.hint) {
    await text({ parent: title, name: 'Hint', chars: command.hint, style: 'text/bodyMedium', fill: detailFill });
  }
  const description = await text({
    parent: row,
    name: 'Description',
    chars: command.description,
    style: 'text/labelSmall',
    fill: detailFill,
    sizing: { h: 'FILL' },
  });
  description.textAutoResize = 'HEIGHT';
}

async function slashCommandPickerVariant(filter, commands) {
  const menu = frame({
    name: `Filter=${filter}`,
    layout: 'V',
    gap: 'spacing/none',
    pad: { t: 'spacing/sm', b: 'spacing/sm' },
    radius: 'radius/md',
    fill: 'color/surface',
    width: SLASH_PICKER_WIDTH,
    sizing: { h: 'FIXED', v: 'HUG' },
  });
  shadow(menu, 'elevation/level2');
  for (const [i, command] of commands.entries()) await slashCommandRow(menu, command, i === 0);
  const component = figma.createComponentFromNode(menu);
  for (const [i, command] of commands.entries()) {
    const row = part(component, command.name);
    const title = part(row, 'title');
    textProp(component, part(title, 'Name'), `Command ${i + 1} name`, command.name);
    if (command.hint) textProp(component, part(title, 'Hint'), `Command ${i + 1} hint`, command.hint);
    textProp(component, part(row, 'Description'), `Command ${i + 1} description`, command.description);
  }
  return component;
}

if (!find('Slash command picker')) {
  const rename = SLASH_COMMANDS.filter((c) => c.name === '/rename');
  const comps = [
    await slashCommandPickerVariant('All', SLASH_COMMANDS),
    await slashCommandPickerVariant('Rename', rename),
  ];
  const set = variantSet('Slash command picker', comps);
  arrangeVariants(set, 30, 30);
  set.x = 2400;
  set.y = CONTROLS_Y;
}

async function fabVariant(label, icon) {
  const fab = frame({
    name: `Label=${label}`,
    layout: 'H',
    gap: 'spacing/sm',
    align: { main: 'MIN', cross: 'CENTER' },
    pad: { h: 'spacing/lg', v: 'spacing/md' },
    radius: 'radius/full',
    fill: 'color/primary',
    height: FAB_HEIGHT,
    sizing: { h: 'HUG', v: 'FIXED' },
  });
  shadow(fab, 'elevation/level3');
  iconInstance({ parent: fab, icon, size: 24, fill: 'color/onPrimary', name: `ic_${icon}` });
  await text({ parent: fab, name: 'Label', chars: label, style: 'text/labelLarge', fill: 'color/onPrimary' });
  const component = figma.createComponentFromNode(fab);
  textProp(component, part(component, 'Label'), 'Text', label);
  return component;
}

if (!find('FAB')) {
  const comps = [
    await fabVariant('New chat', 'add_comment_outlined'),
    await fabVariant('Add server', 'add'),
  ];
  const set = variantSet('FAB', comps);
  arrangeVariants(set, 30, 42);
  set.x = 2070;
  set.y = CONTROLS_Y;
}

JSON.stringify(page().children.filter((c) => c.y >= BANNER_Y).map((c) => [c.id, c.type, c.name]));
