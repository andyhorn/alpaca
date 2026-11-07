const ROW_Y = 320;
const SPINNER_SIZES = { 14: 11, 20: 16, 24: 19 };
const ARC_VISIBLE = 0.75;

function spinnerVariant(componentSize) {
  const holder = frame({
    name: `Size=${componentSize}`,
    layout: 'V',
    align: { main: 'CENTER', cross: 'CENTER' },
    width: Number(componentSize),
    height: Number(componentSize),
    sizing: { h: 'FIXED', v: 'FIXED' },
  });
  const ringSize = SPINNER_SIZES[componentSize];
  const ring = figma.createEllipse();
  ring.name = 'ring';
  append(holder, ring);
  ring.resize(ringSize, ringSize);
  ring.fills = [];
  ring.strokes = [solid('color/primary')];
  ring.strokeWeight = BORDER_WIDTHS['border/widthFocus'];
  bind(ring, 'strokeWeight', 'border/widthFocus');
  bindStroke(ring, 'color/primary');
  // Dashes run along the outline of the ellipse's bounding box, so the period is pi * diameter.
  const circumference = Math.PI * ringSize;
  ring.dashPattern = [circumference * ARC_VISIBLE, circumference * (1 - ARC_VISIBLE)];
  return figma.createComponentFromNode(holder);
}

if (!find('Spinner')) {
  const comps = Object.keys(SPINNER_SIZES).map(spinnerVariant);
  const set = variantSet('Spinner', comps);
  arrangeVariants(set);
  set.x = 0;
  set.y = ROW_Y;
}

if (!find('Chip')) {
  const chip = frame({
    name: 'Chip',
    layout: 'H',
    align: { main: 'MIN', cross: 'CENTER' },
    pad: { h: 'spacing/sm', v: 'spacing/xs' },
    radius: 'radius/sm2',
    fill: 'color/primaryContainer',
    sizing: { h: 'HUG', v: 'HUG' },
  });
  const label = await text({
    parent: chip,
    name: 'Label',
    chars: 'Active',
    style: 'text/labelSmall',
    fill: 'color/onPrimaryContainer',
  });
  const component = figma.createComponentFromNode(chip);
  textProp(component, component.children.find((c) => c.name === 'Label'), 'Label', 'Active');
  component.x = 120;
  component.y = ROW_Y;
}

async function statusLineVariant(status, leading, chars, textFill) {
  const line = frame({
    name: `Status=${status}`,
    layout: 'H',
    gap: 'spacing/xs',
    align: { main: 'MIN', cross: 'CENTER' },
    sizing: { h: 'HUG', v: 'HUG' },
  });
  if (leading.spinner) {
    const spinner = find('Spinner').children.find((c) => c.name === 'Size=14');
    const instance = spinner.createInstance();
    instance.name = 'Spinner';
    append(line, instance);
  } else {
    iconInstance({ parent: line, icon: leading.icon, size: 14, fill: leading.fill });
  }
  await text({
    parent: line,
    name: 'Status text',
    chars,
    style: 'text/bodySmall',
    fill: textFill,
  });
  const component = figma.createComponentFromNode(line);
  const statusText = component.children.find((c) => c.name === 'Status text');
  textProp(component, statusText, 'Status text', chars);
  return component;
}

if (!find('Status line')) {
  const comps = [
    await statusLineVariant(
      'Reachable',
      { icon: 'check_circle_outline', fill: 'color/primary' },
      'Ollama 0.5.1 · 42 ms',
      'color/textSecondary',
    ),
    await statusLineVariant(
      'Unreachable',
      { icon: 'error_outline', fill: 'color/error' },
      'Connection failed',
      'color/error',
    ),
    await statusLineVariant('Testing', { spinner: true }, 'Testing…', 'color/textSecondary'),
  ];
  const set = variantSet('Status line', comps);
  arrangeVariants(set);
  set.x = 200;
  set.y = ROW_Y;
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
  iconInstance({ parent: banner, icon: spec.icon, size: 24, fill: spec.onFill });
  const message = await text({
    parent: banner,
    name: 'Message',
    chars: spec.message,
    style: 'text/bodyMedium',
    fill: spec.onFill,
    sizing: { h: 'FILL' },
  });
  message.textAutoResize = 'HEIGHT';
  const retry = frame({
    parent: banner,
    name: 'Retry',
    layout: 'H',
    align: { main: 'CENTER', cross: 'CENTER' },
    pad: { h: 'spacing/xl', v: 'spacing/md' },
    radius: 'radius/sm2',
    height: 48,
    sizing: { h: 'HUG', v: 'FIXED' },
  });
  await text({
    parent: retry,
    name: 'Label',
    chars: 'Retry',
    style: 'text/labelLarge',
    fill: 'color/primary',
  });
  iconInstance({ parent: banner, icon: 'close', size: 20, fill: spec.onFill });

  const component = figma.createComponentFromNode(banner);
  const part = (name) => component.children.find((c) => c.name === name);
  textProp(component, part('Message'), 'Message', spec.message);
  boolProp(component, part('Retry'), 'Show retry', spec.retry);
  textProp(component, part('Retry').children.find((c) => c.name === 'Label'), 'Retry label', 'Retry');
  part('Retry').visible = spec.retry;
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
  arrangeVariants(set);
  set.x = 520;
  set.y = ROW_Y;
}

if (!find('Empty state')) {
  const empty = frame({
    name: 'Empty state',
    layout: 'V',
    gap: 'spacing/xs',
    pad: { all: 'spacing/xxl' },
    align: { main: 'MIN', cross: 'CENTER' },
    width: 390,
    sizing: { h: 'FIXED', v: 'HUG' },
  });
  iconInstance({ parent: empty, icon: 'forum_outlined', size: 48 });
  await text({
    parent: empty,
    name: 'Title',
    chars: 'No chats yet',
    style: 'text/titleMedium',
    fill: 'color/textPrimary',
  });
  const message = await text({
    parent: empty,
    name: 'Message',
    chars: 'Start a new conversation.',
    style: 'text/bodyMedium',
    fill: 'color/textSecondary',
    align: 'CENTER',
    sizing: { h: 'FILL' },
  });
  message.textAutoResize = 'HEIGHT';
  const component = figma.createComponentFromNode(empty);
  const part = (name) => component.children.find((c) => c.name === name);
  textProp(component, part('Title'), 'Title', 'No chats yet');
  textProp(component, part('Message'), 'Message', 'Start a new conversation.');
  component.x = 1020;
  component.y = ROW_Y;
}

JSON.stringify(page().children.filter((c) => c.y >= ROW_Y).map((c) => [c.id, c.type, c.name]));
