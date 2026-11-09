/*
 * prelude.js: every OpenPencil call the build scripts make lives here.
 * Target: @open-pencil/cli 0.16.0 (see design/SPIKES.md). Runs inside
 * `openpencil eval FILE --stdin -w`; run.sh prepends `const TOKENS = ...;` and
 * `const ICONS = ...;` (design/ref/tokens.json, design/ref/icons.json).
 * Names are token names: 'color/primary', 'spacing/md', 'radius/sm',
 * 'text/bodyMedium', 'elevation/level2'. Nothing else takes a literal style value.
 *
 * Data and conversion
 *   hexToRgba(hex, alpha = 1) -> {r,g,b,a} in 0-1
 * Variables (get-or-create by name, safe to re-run)
 *   collection(name) -> VariableCollection
 *   variable(collectionName, name, type = 'COLOR', initial?) -> Variable
 *   findVariable(name) -> Variable | null        (any collection)
 *   modeId(collectionName, modeName) -> string
 *   ensureModes(collectionName, ['Light', 'Dark']) -> collection
 *   setValue(variable, modeName, value)
 *   setMode(node, collectionName, modeName)      (merges with existing explicit modes)
 *   buildTokens() -> {color, spacing, radius, typography}
 * Binding
 *   bind(node, field, variableName)              (field names: SPIKES S5/S6)
 *   bindFill(node, variableName)                 (fills/0/color)
 *   bindStroke(node, variableName)               (strokes/0/color)
 * Fonts
 *   loadFonts()                                  load every Figtree weight and Geist Mono (async); run.sh awaits it before each phase
 *   normalizeText() -> count                     re-measure every text node with the fonts loaded (async)
 * Nodes
 *   ensureClean()                                (delete the seed's stray `div` frame)
 *   page() -> current page
 *   find(name, parent) -> child | null (without parent: top level of any page or section)
 *   node(name, parent = page()) -> child, created as a frame when missing
 *   append(parent, child) -> child
 *   frame({name, parent, layout, gap, pad, radius, fill, stroke, strokeWeight, width, height,
 *          sizing:{h,v}, align:{main,cross}, absolute, clip, opacity}) -> frame
 *     layout 'H' | 'V' | undefined; gap, radius, fill, stroke, width and height may be token
 *     names (bound) or, for width/height, numbers; pad is {all}, {h,v} or {l,r,t,b};
 *     radius is a name or {tl,tr,br,bl} (per-corner, rendered); sizing values FIXED | HUG | FILL;
 *     align values MIN | CENTER | MAX | SPACE_BETWEEN
 *   text({chars, style, fill, name, parent, sizing:{h,v}, align, width}) -> text node (async)
 *   size(node, h, v)                             (layoutSizingHorizontal/Vertical)
 *   absolute(node, x, y)                         (layoutPositioning = 'ABSOLUTE')
 *   shadow(node, 'elevation/level2')             (two literal DROP_SHADOW effects)
 * Icons and components
 *   iconComponent(name) -> component 'Icon/<name>' (name with or without 'ic_')
 *   variantSet(name, comps, parent = page()) -> component set, renamed
 *   textProp(component, textNode, propName, defaultValue) -> property key
 *   arrangeVariants(set, pad, gap)               stack the variants in a column and size the set around them
 *   boolProp(component, node, propName, defaultValue) -> property key  (node.visible)
 *   iconInstance({parent, icon, size, fill, name}) -> instance of Icon/<icon>, resized to size,
 *     vector fill rebound to the token `fill` when given
 *   variantInstance(setName, variantName, parent, name) -> instance of one variant of a set
 *     ('Type=Tertiary, State=Default'), appended to parent when given
 *   instanceTextProp(instance, propName, value)  set a TEXT property of an instance by its base name
 */

const FIGTREE = 'Figtree';
const WEIGHT_STYLE = { 400: 'Regular', 500: 'Medium', 700: 'Bold' };
const MONO_FAMILY = 'Geist Mono';
const MODE_COLLECTION = 'Color';
const ICON_FILL = 'color/textTertiary';
const TOUCH_TARGET = 48;
const ICON_PREFIX = 'Icon/';
const DEFAULT_STROKE_WEIGHT = 'border/width';
// Design-only tokens: the Flutter theme hard-codes 1 and 2 px outlines, so tokens.json has no entry for them.
const BORDER_WIDTHS = { 'border/width': 1, 'border/widthFocus': 2 };
const TYPE_BY_KIND = { color: 'COLOR', spacing: 'FLOAT', radius: 'FLOAT', typography: 'FLOAT' };

function hexToRgba(hex, alpha = 1) {
  const h = hex.replace('#', '');
  const full = h.length === 3 ? h.split('').map((c) => c + c).join('') : h.slice(0, 6);
  const n = (i) => parseInt(full.slice(i, i + 2), 16) / 255;
  const a = h.length === 8 ? parseInt(h.slice(6, 8), 16) / 255 : alpha;
  return { r: n(0), g: n(2), b: n(4), a };
}

function collection(name) {
  const existing = figma.getLocalVariableCollections().find((c) => c.name === name);
  return existing ?? figma.createVariableCollection(name);
}

function modeId(collectionName, modeName) {
  const c = collection(collectionName);
  const mode = c.modes.find((m) => m.name === modeName);
  if (!mode) throw new Error(`mode ${modeName} not in ${collectionName}`);
  return mode.modeId;
}

function ensureModes(collectionName, names) {
  const c = collection(collectionName);
  const [first, ...rest] = names;
  const fresh = () => figma.getVariableCollectionById(c.id);
  const defaultMode = fresh().modes.find((m) => m.modeId === fresh().defaultModeId);
  if (!fresh().modes.some((m) => m.name === first)) {
    figma.graph.renameMode(c.id, defaultMode.modeId, first);
  }
  for (const name of rest) {
    if (!fresh().modes.some((m) => m.name === name)) {
      figma.graph.createMode(c.id, name);
    }
  }
  return fresh();
}

const variableCache = new Map();

function findVariable(name) {
  const cached = variableCache.get(name);
  if (cached) return figma.getVariableById(cached);
  const found = figma.getLocalVariables().find((v) => v.name === name);
  if (found) variableCache.set(name, found.id);
  return found ?? null;
}

function variable(collectionName, name, type = 'COLOR', initial) {
  const c = collection(collectionName);
  const existing = figma
    .getLocalVariables()
    .find((v) => v.collectionId === c.id && v.name === name);
  if (existing) {
    variableCache.set(name, existing.id);
    return existing;
  }
  const created = figma.createVariable(name, type, c.id, initial);
  variableCache.set(name, created.id);
  return created;
}

function setValue(v, modeName, value) {
  figma.setVariableValue(v.id, modeId(figma.getVariableCollectionById(v.collectionId).name, modeName), value);
}

function setMode(n, collectionName, modeName) {
  const c = collection(collectionName);
  const existing = n.explicitVariableModes ?? {};
  figma.graph.updateNode(n.id, {
    variableModes: { ...existing, [c.id]: modeId(collectionName, modeName) },
  });
}

function bind(n, field, variableName) {
  const v = findVariable(variableName);
  if (!v) throw new Error(`unknown variable ${variableName}`);
  figma.bindVariable(n.id, field, v.id);
}

function bindFill(n, variableName) {
  bind(n, 'fills/0/color', variableName);
}

function bindStroke(n, variableName) {
  bind(n, 'strokes/0/color', variableName);
}

function defaultValueOf(variableName) {
  const v = findVariable(variableName);
  if (!v) throw new Error(`unknown variable ${variableName}`);
  const c = figma.getVariableCollectionById(v.collectionId);
  return v.valuesByMode[c.defaultModeId];
}

function solid(variableName) {
  const { r, g, b, a } = defaultValueOf(variableName);
  return { type: 'SOLID', color: { r, g, b }, opacity: a, visible: true };
}

function buildTokens() {
  const colorCollection = ensureModes(MODE_COLLECTION, ['Light', 'Dark']);
  for (const [name, hex] of Object.entries(TOKENS.color.light)) {
    const v = variable(MODE_COLLECTION, name, TYPE_BY_KIND.color, hexToRgba(hex));
    setValue(v, 'Light', hexToRgba(hex));
    setValue(v, 'Dark', hexToRgba(TOKENS.color.dark[name]));
  }
  for (const [name, px] of Object.entries(TOKENS.spacing)) {
    setValue(variable('Spacing', name, TYPE_BY_KIND.spacing, px), modeNameOf('Spacing'), px);
  }
  for (const [name, px] of Object.entries(TOKENS.radius)) {
    setValue(variable('Radius', name, TYPE_BY_KIND.radius, px), modeNameOf('Radius'), px);
  }
  for (const [name, t] of Object.entries(TOKENS.typography)) {
    const parts = { size: t.size, lineHeight: t.lineHeightPx, letterSpacing: t.letterSpacing };
    for (const [part, value] of Object.entries(parts)) {
      const v = variable('Typography', `${name}/${part}`, TYPE_BY_KIND.typography, value);
      setValue(v, modeNameOf('Typography'), value);
    }
  }
  for (const [name, px] of Object.entries(BORDER_WIDTHS)) {
    setValue(variable('Border', name, 'FLOAT', px), modeNameOf('Border'), px);
  }
  return {
    color: colorCollection,
    spacing: collection('Spacing'),
    radius: collection('Radius'),
    typography: collection('Typography'),
    border: collection('Border'),
  };
}

function modeNameOf(collectionName) {
  const c = collection(collectionName);
  return c.modes.find((m) => m.modeId === c.defaultModeId).name;
}

function page() {
  return figma.currentPage;
}

function ensureClean() {
  for (const child of [...page().children]) {
    if (child.name === 'div' && child.type === 'FRAME') child.remove();
  }
}

function find(name, parent = null) {
  if (parent) return parent.children.find((c) => c.name === name) ?? null;
  return findTopLevel(name);
}

// Top-level means directly on a page or inside one of its sections, because 99-organize files boards there.
// Sections never match: they share names with boards (Chat, Models, Servers).
function findTopLevel(name) {
  for (const pg of figma.root.children) {
    for (const child of pg.children) {
      if (child.type !== 'SECTION' && child.name === name) return child;
      if (child.type === 'SECTION') {
        const inner = child.children.find((c) => c.name === name);
        if (inner) return inner;
      }
    }
  }
  return null;
}

function append(parent, child) {
  parent.appendChild(child);
  return child;
}

function node(name, parent = page()) {
  const existing = find(name, parent);
  if (existing) return existing;
  const f = figma.createFrame();
  f.name = name;
  f.fills = [];
  return append(parent, f);
}

function size(n, h, v) {
  if (h) n.layoutSizingHorizontal = h;
  if (v) n.layoutSizingVertical = v;
}

function absolute(n, x, y) {
  n.layoutPositioning = 'ABSOLUTE';
  if (x !== undefined) n.x = x;
  if (y !== undefined) n.y = y;
}

function applyPadding(f, pad) {
  if (!pad) return;
  const { all, h = all, v = all, l = h, r = h, t = v, b = v } = pad;
  const sides = { paddingLeft: l, paddingRight: r, paddingTop: t, paddingBottom: b };
  for (const [field, token] of Object.entries(sides)) {
    if (token !== undefined) bind(f, field, token);
  }
}

function applyRadius(f, radius) {
  if (!radius) return;
  if (typeof radius === 'string') {
    bind(f, 'cornerRadius', radius);
    return;
  }
  const corners = {
    topLeftRadius: radius.tl,
    topRightRadius: radius.tr,
    bottomRightRadius: radius.br,
    bottomLeftRadius: radius.bl,
  };
  for (const [field, token] of Object.entries(corners)) {
    if (token === undefined) continue;
    bind(f, field, token);
    // A bound corner radius alone renders square; assigning the value makes the node draw per-corner radii and keeps the binding.
    f[field] = f[field];
  }
}

function applyDimension(f, field, value) {
  if (value === undefined) return;
  if (typeof value === 'string') bind(f, field, value);
  else f[field] = value;
}

function frame(opts = {}) {
  const { name, parent, layout, gap, pad, radius, fill, stroke, strokeWeight } = opts;
  const f = figma.createFrame();
  if (name) f.name = name;
  if (parent) append(parent, f);
  f.fills = [];
  if (layout) f.layoutMode = layout === 'H' ? 'HORIZONTAL' : 'VERTICAL';
  if (gap) bind(f, 'itemSpacing', gap);
  applyPadding(f, pad);
  applyRadius(f, radius);
  if (opts.align?.main) f.primaryAxisAlignItems = opts.align.main;
  if (opts.align?.cross) f.counterAxisAlignItems = opts.align.cross;
  if (fill) {
    f.fills = [solid(fill)];
    bindFill(f, fill);
  }
  if (stroke) {
    f.strokes = [solid(stroke)];
    const weightToken = strokeWeight ?? DEFAULT_STROKE_WEIGHT;
    f.strokeWeight = BORDER_WIDTHS[weightToken];
    bind(f, 'strokeWeight', weightToken);
    bindStroke(f, stroke);
  }
  if (opts.clip !== undefined) f.clipsContent = opts.clip;
  if (opts.opacity !== undefined) f.opacity = opts.opacity;
  applyDimension(f, 'width', opts.width);
  applyDimension(f, 'height', opts.height);
  if (typeof opts.width === 'number' || typeof opts.height === 'number') {
    f.resize(
      typeof opts.width === 'number' ? opts.width : f.width,
      typeof opts.height === 'number' ? opts.height : f.height,
    );
  }
  if (opts.sizing) size(f, opts.sizing.h, opts.sizing.v);
  if (opts.absolute) absolute(f, opts.absolute.x, opts.absolute.y);
  return f;
}

async function loadFonts() {
  for (const style of Object.values(WEIGHT_STYLE)) await figma.loadFontAsync({ family: FIGTREE, style });
  await figma.loadFontAsync({ family: MONO_FAMILY, style: 'Regular' });
}

// A text node keeps the width it was last measured at. A fresh eval process starts with no fonts and
// re-lays out whatever a phase touches (setting variable values, instance properties) with fallback
// metrics, so stored sizes depend on process history. Re-assigning the characters after loadFonts()
// measures every node with the real fonts and makes the result a pure function of the file.
async function normalizeText() {
  await loadFonts();
  let count = 0;
  const walk = (n) => {
    if (n.type === 'TEXT') {
      n.characters = n.characters;
      count += 1;
    }
    (n.children ?? []).forEach(walk);
  };
  figma.root.children.forEach((pg) => pg.children.forEach(walk));
  return count;
}

async function text(opts) {
  const { chars, style, fill, name, parent } = opts;
  const t = TOKENS.typography[style];
  if (!t) throw new Error(`unknown text style ${style}`);
  const fontStyle = t.family === FIGTREE ? WEIGHT_STYLE[t.weight] : 'Regular';
  const fontName = { family: t.family, style: fontStyle };
  await figma.loadFontAsync(fontName);
  const n = figma.createText();
  if (parent) append(parent, n);
  n.fontName = fontName;
  n.characters = chars;
  if (name) n.name = name;
  n.lineHeight = { unit: 'PIXELS', value: t.lineHeightPx };
  n.letterSpacing = { unit: 'PIXELS', value: t.letterSpacing };
  bind(n, 'fontSize', `${style}/size`);
  bind(n, 'lineHeight', `${style}/lineHeight`);
  bind(n, 'letterSpacing', `${style}/letterSpacing`);
  if (fill) {
    n.fills = [solid(fill)];
    bindFill(n, fill);
  }
  if (opts.align) n.textAlignHorizontal = opts.align;
  applyDimension(n, 'width', opts.width);
  if (opts.sizing) size(n, opts.sizing.h, opts.sizing.v);
  return n;
}

function shadow(n, elevation) {
  const layers = TOKENS.elevation[elevation];
  if (!layers) throw new Error(`unknown elevation ${elevation}`);
  n.effects = layers.map((s) => ({
    type: 'DROP_SHADOW',
    color: hexToRgba(s.color, s.alpha),
    offset: { x: s.x, y: s.y },
    radius: s.blur,
    spread: s.spread,
    visible: true,
    blendMode: 'NORMAL',
  }));
}

function vectorsIn(n) {
  const found = [];
  const walk = (x) => {
    if (x.type === 'VECTOR') found.push(x);
    (x.children ?? []).forEach(walk);
  };
  walk(n);
  return found;
}

function iconComponent(name) {
  const key = name.startsWith('ic_') ? name : `ic_${name}`;
  const bare = key.slice('ic_'.length);
  const componentName = `${ICON_PREFIX}${bare}`;
  const existing = find(componentName);
  if (existing) return existing;
  const entry = ICONS[key];
  if (!entry) throw new Error(`unknown icon ${key}`);
  const svgFrame = figma.createNodeFromSvg(entry.svg);
  svgFrame.fills = [];
  for (const vec of vectorsIn(svgFrame)) {
    vec.name = 'Glyph';
    vec.fills = [solid(ICON_FILL)];
    bindFill(vec, ICON_FILL);
    vec.constraints = { horizontal: 'SCALE', vertical: 'SCALE' };
  }
  const component = figma.createComponentFromNode(svgFrame);
  component.name = componentName;
  return component;
}

function variantSet(name, comps, parent = page()) {
  const set = figma.combineAsVariants(comps, parent);
  set.name = name;
  return set;
}

function textProp(component, textNode, propName, defaultValue) {
  const key = component.addComponentProperty(propName, 'TEXT', defaultValue);
  textNode.componentPropertyReferences = { characters: key };
  return key;
}

function boolProp(component, n, propName, defaultValue) {
  const key = component.addComponentProperty(propName, 'BOOLEAN', defaultValue);
  n.componentPropertyReferences = { visible: key };
  return key;
}

function iconInstance({ parent, icon, size: px, fill, name }) {
  const instance = iconComponent(icon).createInstance();
  if (parent) append(parent, instance);
  if (px) instance.resize(px, px);
  if (name) instance.name = name;
  if (fill) {
    for (const vec of vectorsIn(instance)) {
      vec.fills = [solid(fill)];
      bindFill(vec, fill);
    }
  }
  return instance;
}

function variantInstance(setName, variantName, parent, name) {
  const set = find(setName);
  if (!set) throw new Error(`component set ${setName} not found`);
  const variant = set.children.find((c) => c.name === variantName);
  if (!variant) throw new Error(`variant ${variantName} not found in ${setName}`);
  const instance = variant.createInstance();
  if (parent) append(parent, instance);
  if (name) instance.name = name;
  return instance;
}

function instanceTextProp(instance, propName, value) {
  const key = Object.keys(instance.componentProperties).find((k) => k.startsWith(`${propName}#`));
  if (!key) throw new Error(`no property ${propName} on ${instance.name}`);
  instance.setProperties({ [key]: value });
}

function arrangeVariants(set, pad = 30, gap = 20) {
  let y = pad;
  let widest = 0;
  for (const variant of set.children) {
    variant.x = pad;
    variant.y = y;
    y += variant.height + gap;
    widest = Math.max(widest, variant.width);
  }
  set.resize(widest + pad * 2, y - gap + pad);
}
