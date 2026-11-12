// Files the one-page build onto named pages with a section per group, then lays each section out.
// Idempotent: boards are found wherever they sit, so a second run only re-lays-out.
const GAP = 80;
const PAD = 60;
const TITLE = 60;
const WRAP = 2600;

const SCREENS = [
  ['Home', ['Home']],
  ['Settings', ['Settings', 'Settings (web)'], true],
  ['Chat', ['Chat', 'Chat (empty)', 'Chat (no models)', 'Chat (picker)', 'Chat (cleared)']],
  ['Chat sessions', ['Chat sessions', 'Chat sessions (empty)', 'Chat sessions (error)']],
  ['Models', ['Models', 'Models (empty)', 'Models (pulling)']],
  ['Servers', ['Servers', 'Servers (empty)', 'Servers (discovered)']],
  ['Dialogs', ['Dialog: add server', 'Dialog: delete chat', 'Dialog: load model', 'Dialog: system prompt', 'Dialog: status']],
];

const ICON_NAMES = Object.keys(ICONS).map((key) => `Icon/${key.replace(/^ic_/, '')}`);

const PAGES = [
  { name: 'Cover', sections: [{ name: 'Cover', items: ['Cover'] }] },
  {
    name: 'Foundations',
    sections: [
      { name: 'Color', items: ['Colors', 'Colors (Dark)'] },
      { name: 'Typography', items: ['Typography'] },
      { name: 'Spacing, radius and elevation', items: ['Spacing, Radius & Elevation'] },
    ],
  },
  { name: 'Icons', sections: [{ name: 'Icons', items: ICON_NAMES, grid: 8 }] },
  {
    name: 'Components',
    sections: [
      { name: 'Primitives', items: ['Spinner', 'Chip', 'Status line', 'Empty state'] },
      {
        name: 'Controls',
        items: ['Button', 'Banner', 'Icon button filled', 'Field', 'Text Field', 'Search Bar', 'Search field', 'Segmented backend', 'Segmented search', 'Model selector', 'Slash command picker', 'FAB'],
      },
      {
        name: 'Cards and bars',
        items: ['Card', 'Chat session card', 'Home tile', 'Pull progress', 'Pull bar', 'Server card', 'Model card', 'Discovered server card', 'App bar', 'Chat input', 'Proxy editor', 'Web search editor'],
      },
      { name: 'Messages and dialogs', items: ['Message', 'Dialog confirm delete', 'Dialog server edit', 'Dialog system prompt', 'Dialog model load', 'Dialog status', 'Snackbar'] },
    ],
  },
  { name: 'Components (Dark)', sections: [{ name: 'All variants in Dark mode', items: ['Components (Dark)'] }] },
  { name: 'Screens (Light)', sections: SCREENS.map(([name, items, beside]) => ({ name, items, beside })) },
  { name: 'Screens (Dark)', sections: SCREENS.map(([name, items, beside]) => ({ name, items: items.map((i) => `${i} (Dark)`), beside })) },
];

function pageNamed(name, index) {
  let pg = figma.root.children.find((p) => p.name === name);
  if (!pg) {
    pg = index === 0 ? figma.root.children[0] : figma.createPage();
    pg.name = name;
  }
  return pg;
}

function sectionOn(pg, name) {
  let s = pg.children.find((c) => c.type === 'SECTION' && c.name === name);
  if (!s) {
    s = figma.createSection();
    s.name = name;
    s.fills = [];
    pg.appendChild(s);
  }
  return s;
}

// Resizing a section rescales the children it already holds, so size it first and place the children after.
function layOut(section, items, grid) {
  const spots = [];
  let x = PAD;
  let y = PAD + TITLE;
  let rowH = 0;
  let maxX = 0;
  items.forEach((n, i) => {
    const wrap = grid ? i > 0 && i % grid === 0 : x > PAD && x + n.width > WRAP;
    if (wrap) {
      x = PAD;
      y += rowH + GAP;
      rowH = 0;
    }
    spots.push([n, x, y]);
    x += n.width + GAP;
    rowH = Math.max(rowH, n.height);
    maxX = Math.max(maxX, x - GAP);
  });
  section.resize(maxX + PAD, y + rowH + PAD);
  for (const [n, nx, ny] of spots) {
    n.x = nx;
    n.y = ny;
  }
}

const missing = [];
const report = [];
PAGES.forEach((spec, index) => {
  const pg = pageNamed(spec.name, index);
  let offsetY = 0;
  let previous = null;
  for (const sec of spec.sections) {
    const found = sec.items.map((n) => [n, findTopLevel(n)]);
    found.filter(([, n]) => !n).forEach(([n]) => missing.push(n));
    const nodes = found.map(([, n]) => n).filter(Boolean);
    const section = sectionOn(pg, sec.name);
    nodes.forEach((n) => section.appendChild(n));
    layOut(section, nodes, sec.grid);
    // A section marked `beside` sits to the right of the one before it, because the headless PNG export at 2x fails once a page passes roughly 13 million px (1x) in area.
    section.x = sec.beside ? previous.x + previous.width + GAP : 0;
    section.y = sec.beside ? previous.y : offsetY;
    if (!sec.beside) offsetY += section.height + GAP;
    previous = section;
    report.push(`${spec.name}/${sec.name}: ${nodes.length}`);
  }
});

figma.currentPage = figma.root.children[0];
JSON.stringify({ missing, report });
