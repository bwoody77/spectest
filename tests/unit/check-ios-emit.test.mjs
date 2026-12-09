// Rule 67 (I-8292): a branch that changes the web nav or pages, or the iOS
// compiler, carries spectest's re-emitted iOS output. scripts/check-ios-emit.mjs
// fails when ios/Spectest is stale; these tests prove it on the case the rule
// names (a nav row added in src/ with no re-emit) and on the checked-in tree.

import { describe, it, expect, beforeAll, afterAll } from 'vitest';
import { spawnSync } from 'node:child_process';
import { cp, mkdtemp, mkdir, readFile, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { compareTrees, entryHoldsShell, HAND_KEPT } from '../../scripts/check-ios-emit.mjs';

const REPO = resolve(import.meta.dirname, '../..');
const SCRIPT = join(REPO, 'scripts', 'check-ios-emit.mjs');

const run = (...args) => spawnSync(process.execPath, [SCRIPT, ...args], { cwd: REPO, encoding: 'utf8' });

async function tree(base, files) {
  for (const [rel, text] of Object.entries(files)) {
    await mkdir(join(base, rel, '..'), { recursive: true });
    await writeFile(join(base, rel), text);
  }
}

describe('compareTrees', () => {
  let tmp;
  beforeAll(async () => { tmp = await mkdtemp(join(tmpdir(), 'ios-emit-cmp-')); });
  afterAll(async () => { await rm(tmp, { recursive: true, force: true }); });

  it('names missing, extra and different files; ignores line endings and hand-kept views', async () => {
    const emitted = join(tmp, 'emitted');
    const checkedIn = join(tmp, 'checked-in');
    await tree(emitted, {
      'Views/NavShell.swift': 'enum NavDestination { case layouts }\n',
      'Views/SameView.swift': 'struct SameView {}\n',
      'Views/NewView.swift': 'struct NewView {}\n',
      'Functions/f.swift': 'func f() {}\n',
      'SpectestApp.swift': 'not compared\n',
    });
    await tree(checkedIn, {
      'Views/NavShell.swift': 'enum NavDestination { case landing2 }\n',
      'Views/SameView.swift': 'struct SameView {}\r\n',
      'Views/OldView.swift': 'struct OldView {}\n',
      'Views/KanbanBoardView.swift': 'hand-kept\n',
      'Functions/f.swift': 'func f() {}\n',
      'SpectestApp.swift': 'the app\'s own\n',
    });
    expect('Views/KanbanBoardView.swift' in HAND_KEPT).toBe(true);
    const r = await compareTrees(emitted, checkedIn);
    expect(r).toEqual({
      missing: ['Views/NewView.swift'],
      extra: ['Views/OldView.swift'],
      different: ['Views/NavShell.swift'],
    });
  });

  it('knows an app entry that still declares the nav shell', () => {
    expect(entryHoldsShell('enum NavDestination: String {}\n@main struct A: App {}')).toBe(true);
    expect(entryHoldsShell('struct AdaptiveRootView: View {}')).toBe(true);
    expect(entryHoldsShell('@main struct A: App { var body: some Scene { WindowGroup { AdaptiveRootView() } } }')).toBe(false);
  });
});

describe('check-ios-emit on the app', () => {
  it('passes on the checked-in ios/Spectest (main starts clean)', () => {
    const r = run();
    expect(r.stderr).toBe('');
    expect(r.stdout).toContain('matches a fresh emit');
    expect(r.status).toBe(0);
  }, 60_000);

  describe('a branch that adds a nav row and does not re-emit', () => {
    let copy;
    beforeAll(async () => {
      copy = await mkdtemp(join(tmpdir(), 'ios-emit-app-'));
      for (const rel of ['src', 'i18n', 'visual-system.spec', 'spec.config.json']) {
        await cp(join(REPO, rel), join(copy, rel), { recursive: true });
      }
      for (const rel of ['Views', 'Functions', 'Fonts', 'SpectestApp.swift']) {
        await cp(join(REPO, 'ios', 'Spectest', rel), join(copy, 'ios', 'Spectest', rel), { recursive: true });
      }
      // The web nav gains a row: Settings appears twice, the second as "Preferences".
      const app = join(copy, 'src', 'app.spec');
      const text = await readFile(app, 'utf8');
      const row = '{id: "settings", label: "Settings", icon: "settings", surface: SettingsPanel}';
      expect(text).toContain(row);
      await writeFile(app, text.replace(row, `${row},\n      {id: "prefs", label: "Preferences", icon: "settings", surface: SettingsPanel}`));
    }, 60_000);
    afterAll(async () => { await rm(copy, { recursive: true, force: true }); });

    it('fails, naming the stale nav shell and the command that re-emits it', () => {
      const r = run('--root', copy);
      expect(r.status).toBe(1);
      expect(r.stderr).toContain('ios/Spectest is stale');
      expect(r.stderr).toContain('ios/Spectest/Views/NavShell.swift');
      expect(r.stderr).toContain('node scripts/check-ios-emit.mjs --write');
    }, 60_000);

    it('passes once the branch re-emits with --write', async () => {
      const w = run('--root', copy, '--write');
      expect(w.status).toBe(0);
      expect(await readFile(join(copy, 'ios', 'Spectest', 'Views', 'NavShell.swift'), 'utf8')).toContain('"Preferences"');
      const r = run('--root', copy);
      expect(r.status).toBe(0);
      expect(r.stdout).toContain('matches a fresh emit');
    }, 60_000);
  });
});
