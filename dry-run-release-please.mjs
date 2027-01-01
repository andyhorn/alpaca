// Dry-run release-please's versioning against a scratch repo built from
// tests/fixtures/release-please/breaking-changes.log, using the pinned
// release-please library in tools/release-please (no GitHub API, no network
// once installed). Prints the computed next version; does not touch the
// real repo.
//
// The library is pinned in tools/release-please/package.json and locked in
// tools/release-please/package-lock.json (release-please 17.13.1). If
// node_modules is missing, this script installs it with `npm ci` (which
// needs network access once); after that it runs fully offline. It never
// resolves the library from the ~/.npm/_npx cache or a global install,
// whose version is unpinned.
import { execFileSync, execSync } from 'node:child_process';
import { mkdtempSync, writeFileSync, readFileSync, rmSync, existsSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const repoRoot = dirname(fileURLToPath(import.meta.url));
const fixture = readFileSync(join(repoRoot, 'tests/fixtures/release-please/breaking-changes.log'), 'utf8');
const config = JSON.parse(readFileSync(join(repoRoot, 'release-please-config.json'), 'utf8'));
const pinnedDir = join(repoRoot, 'tools/release-please');
const pinnedBuild = join(pinnedDir, 'node_modules/release-please/build/src');

if (!existsSync(join(pinnedBuild, 'commit.js'))) {
  console.log('release-please not installed in tools/release-please; running npm ci (needs network once)...');
  execSync('npm ci --ignore-scripts --no-audit --no-fund', { cwd: pinnedDir, stdio: 'inherit' });
}
if (!existsSync(join(pinnedBuild, 'commit.js'))) {
  throw new Error(`release-please not found at ${pinnedBuild} after npm ci`);
}

const scratch = mkdtempSync(join(tmpdir(), 'release-please-dry-run-'));
const git = (...args) => execFileSync('git', args, { cwd: scratch, stdio: 'pipe' });
try {
  git('init', '-q', '-b', 'main');
  git('config', 'user.email', 'test@example.com');
  git('config', 'user.name', 'Test');
  writeFileSync(join(scratch, '.release-please-manifest.json'), '{\n  ".": "1.2.3"\n}\n');
  writeFileSync(join(scratch, 'release-please-config.json'), JSON.stringify(config, null, 2));
  writeFileSync(join(scratch, 'README.md'), 'initial\n');
  git('add', '-A');
  git('commit', '-q', '-m', 'chore: initial commit');

  // Replay the fixture: each '---'-separated block is one commit.
  const blocks = fixture.split(/^---\s*$/m).map((b) => b.trim()).filter(Boolean);
  blocks.forEach((block, i) => {
    const lines = block.split('\n');
    const subject = lines[0];
    const body = lines.slice(1).join('\n').trim();
    writeFileSync(join(scratch, `file-${i}.txt`), `${subject}\n`);
    git('add', '-A');
    if (body) {
      git('commit', '-q', '-m', subject, '-m', body);
    } else {
      git('commit', '-q', '-m', subject);
    }
  });

  console.log('=== scratch log ===');
  console.log(git('log', '--format=%H %s').toString());

  // Use release-please's own commit parser + default versioning strategy,
  // from the pinned install in tools/release-please.
  const { parseConventionalCommits } = await import(join(pinnedBuild, 'commit.js'));
  const { DefaultVersioningStrategy } = await import(join(pinnedBuild, 'versioning-strategies/default.js'));
  const { Version } = await import(join(pinnedBuild, 'version.js'));

  const raw = git('log', '--format=%H%x00%B%x1e').toString().split('\x1e').filter(Boolean).map((entry) => {
    const [sha, ...rest] = entry.split('\x00');
    return { sha: sha.trim(), message: rest.join('\x00').trim() };
  });
  const commits = parseConventionalCommits(raw);
  console.log('=== parsed commits ===');
  for (const c of commits) {
    console.log(`${c.type}${c.scope ? `(${c.scope})` : ''}: ${c.bareMessage} breaking=${c.breaking}`);
  }
  const strategy = new DefaultVersioningStrategy();
  const next = strategy.determineReleaseType(Version.parse('1.2.3'), commits).bump(Version.parse('1.2.3'));
  console.log(`=== next version: 1.2.3 -> ${next.toString()} ===`);
} finally {
  rmSync(scratch, { recursive: true, force: true });
}
