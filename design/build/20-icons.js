const ICON_GRID_COLUMNS = 8;
const ICON_PITCH = 48;

Object.keys(ICONS).forEach((key, i) => {
  const c = iconComponent(key);
  c.x = (i % ICON_GRID_COLUMNS) * ICON_PITCH;
  c.y = Math.floor(i / ICON_GRID_COLUMNS) * ICON_PITCH;
});
