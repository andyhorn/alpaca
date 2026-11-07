buildTokens();

for (const stale of page().children.filter((c) => c.name.startsWith('Smoke/'))) {
  stale.remove();
}

const card = frame({
  name: 'Smoke/Card',
  layout: 'V',
  gap: 'spacing/sm',
  pad: { h: 'spacing/lg', v: 'spacing/md' },
  radius: 'radius/md',
  fill: 'color/surfaceContainer',
  stroke: 'color/border',
  sizing: { h: 'HUG', v: 'HUG' },
});
await text({
  parent: card,
  name: 'Label',
  chars: 'Alpaca label',
  style: 'text/titleMedium',
  fill: 'color/textPrimary',
});
shadow(card, 'elevation/level2');

const icon = iconComponent('ic_add');

const dark = frame({
  name: 'Smoke/Dark',
  layout: 'H',
  gap: 'spacing/md',
  pad: { all: 'spacing/lg' },
  radius: 'radius/lg',
  fill: 'color/surface',
  sizing: { h: 'HUG', v: 'HUG' },
});
setMode(dark, 'Color', 'Dark');
const inner = frame({
  parent: dark,
  name: 'Inner',
  layout: 'H',
  gap: 'spacing/sm',
  pad: { all: 'spacing/sm' },
  radius: 'radius/sm',
  fill: 'color/primaryContainer',
  sizing: { h: 'HUG', v: 'HUG' },
});
const instance = icon.createInstance();
append(inner, instance);
instance.resize(48, 48);
await text({
  parent: dark,
  chars: 'Dark label',
  style: 'text/bodyMedium',
  fill: 'color/textPrimary',
});

card.x = 0;
card.y = 0;
dark.x = 0;
dark.y = 160;
JSON.stringify({ card: card.id, dark: dark.id, icon: icon.id });
