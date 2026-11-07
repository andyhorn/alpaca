const DARK_STEP_X = 440;

// Each entry clones a light screen into a sibling with the explicit Dark mode. Append Tier 2 names here.
const DARK_CLONES = ['Chat', 'Servers'];

function darkClone(lightName) {
  const darkName = `${lightName} (Dark)`;
  if (find(darkName)) return null;
  const light = find(lightName);
  if (!light) throw new Error(`light screen ${lightName} not found`);
  const clone = light.clone();
  clone.name = darkName;
  clone.x = light.x + DARK_STEP_X;
  clone.y = light.y;
  setMode(clone, MODE_COLLECTION, 'Dark');
  return clone;
}

for (const name of DARK_CLONES) darkClone(name);

JSON.stringify(page().children.filter((c) => c.name.endsWith('(Dark)')).map((c) => [c.id, c.name, c.x, c.y, c.explicitVariableModes]));
