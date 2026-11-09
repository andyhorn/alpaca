// Saving a clone drops the fill bindings overridden on nested icon instances, so a later phase (a fresh
// process, after the clones are on disk) copies them back from each light twin.
const fillOf = (n) => figma.graph.getNode(n.id).boundVariables?.['fills/0/color'];
const glyphsOf = (root) => root.findAll((n) => n.type === 'VECTOR' && n.name === 'Glyph');

const SCREEN_TWINS = figma.root.children
  .flatMap((pg) => pg.children)
  .flatMap((c) => (c.type === 'SECTION' ? c.children : [c]))
  .filter((c) => c.type === 'FRAME' && c.name.endsWith(' (Dark)') && c.width === 390)
  .map((c) => c.name.slice(0, -' (Dark)'.length));

if (SCREEN_TWINS.length === 0) throw new Error('no dark screen twins found');

let restored = 0;
for (const name of SCREEN_TWINS) {
  const light = find(name);
  const clone = find(`${name} (Dark)`);
  if (!light || !clone) throw new Error(`${name}: light or dark board not found`);
  const lightGlyphs = glyphsOf(light);
  const cloneGlyphs = glyphsOf(clone);
  if (lightGlyphs.length !== cloneGlyphs.length) throw new Error(`${clone.name}: glyph count differs from ${light.name}`);
  lightGlyphs.forEach((glyph, i) => {
    const variableId = fillOf(glyph);
    if (variableId && fillOf(cloneGlyphs[i]) !== variableId) {
      figma.bindVariable(cloneGlyphs[i].id, 'fills/0/color', variableId);
      restored += 1;
    }
  });
}
`restored ${restored} glyph fills`
