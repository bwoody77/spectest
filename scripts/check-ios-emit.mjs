#!/usr/bin/env node
// check-ios-emit: the checked-in iOS app (ios/Spectest) is exactly what the
// Spec compiler emits from src/ today (rule 67, I-8292).
//
// Why: the iOS views and nav shell are generated from the .spec sources, but
// they are checked in. A branch that changed the web nav or pages, or a
// compiler landing, used to leave them stale, and each time a session left a
// "re-emit spectest's iOS target" follow-up instead of committing the emit
// (Layout Packages missing from the iOS nav, the removed Landing Page still in
// it, 2026-11-24). Now a stale copy fails this check, and the branch commits
// the regenerated files.
//
// How: `spec build src --target ios` into a temporary directory with the
// compiler this checkout links (node_modules/@spec/cli, spec main's build),
// then Views/ and Functions/ there are compared with ios/Spectest's, line
// endings aside. Views/NavShell.swift is the generated nav shell. Missing,
// extra or different files fail. Not compared: the app's own files
// (SpectestApp.swift, Info.plist, Package.swift, project.yml, the Xcode
// project, Fonts/) and the views in HAND_KEPT, which the emitter does not
// write.
//
// Fix: `node scripts/check-ios-emit.mjs --write` copies the fresh emit over
// Views/ and Functions/ (removing files the emit no longer writes, never a
// HAND_KEPT one); commit the result. A new or removed file also needs the
// Xcode project regenerated: `xcodegen` in ios/Spectest on the Mac.
//
// Usage: node scripts/check-ios-emit.mjs [--write] [--cli <path to spec.js>] [--root <app copy>]
// The test: tests/unit/check-ios-emit.test.mjs.

import { spawnSync } from 'node:child_process';
import { cp, mkdtemp, readdir, readFile, rm, mkdir, copyFile } from 'node:fs/promises';
import { existsSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

export const APP = 'Spectest';
export const COMPARED_DIRS = ['Views', 'Functions'];

/** Views the emitter does not write, so a fresh emit lacks them: the app keeps them by hand. */
export const HAND_KEPT = {
  'Views/PerfGridView.swift': 'stub for PerfGrid, which spec.config.json ios.exclude skips',
  'Views/PerfSignalsView.swift': 'stub for PerfSignals, which spec.config.json ios.exclude skips',
  'Views/ListTSView.swift': 'stand-in for the TypeScript List component',
  'Views/EditableGridTSView.swift': 'stand-in for the TypeScript EditableGrid component',
  'Views/TaskWizardView.swift': 'hand-written: the wizard surface does not emit for iOS',
  'Views/SortableView.swift': 'hand-written stand-in for the Sortable registry component',
  'Views/KanbanBoardView.swift': 'hand-written stand-in for the KanbanBoard registry component',
};

/** A type only the generated nav shell declares (spec's build-ios SHELL_IN_ENTRY). */
const SHELL_IN_ENTRY = /^\s*(?:struct\s+AdaptiveRootView\b|enum\s+NavDestination\b)/m;

const normalize = (text) => text.replace(/\r\n/g, '\n');

async function listUnder(appDir) {
  const out = [];
  for (const sub of COMPARED_DIRS) {
    const dir = join(appDir, sub);
    if (!existsSync(dir)) continue;
    for (const ent of await readdir(dir, { withFileTypes: true })) {
      if (ent.isFile()) out.push(`${sub}/${ent.name}`);
    }
  }
  return out.sort();
}

/**
 * Compare a fresh emit with the checked-in app. Returns the files the emit
 * writes that are not checked in (missing), checked-in files it no longer
 * writes (extra, HAND_KEPT aside) and files whose text differs (different).
 */
export async function compareTrees(emittedAppDir, checkedInAppDir, handKept = HAND_KEPT) {
  const emitted = await listUnder(emittedAppDir);
  const checkedIn = new Set(await listUnder(checkedInAppDir));
  const missing = [];
  const different = [];
  for (const rel of emitted) {
    if (!checkedIn.has(rel)) { missing.push(rel); continue; }
    const [a, b] = await Promise.all([
      readFile(join(emittedAppDir, rel), 'utf8'),
      readFile(join(checkedInAppDir, rel), 'utf8'),
    ]);
    if (normalize(a) !== normalize(b)) different.push(rel);
  }
  const emittedSet = new Set(emitted);
  const extra = [...checkedIn].filter((rel) => !emittedSet.has(rel) && !(rel in handKept)).sort();
  return { missing, extra, different };
}

/** True when the app entry still declares the nav shell (it predates Views/NavShell.swift). */
export function entryHoldsShell(entryText) {
  return SHELL_IN_ENTRY.test(entryText);
}

/**
 * Emit src/ for iOS into `outDir` with the given CLI. The checked-in fonts are
 * copied in first, so the build finds them cached instead of downloading them.
 */
export async function emitIOS({ root, cli, outDir }) {
  const appOut = join(outDir, APP);
  await mkdir(appOut, { recursive: true });
  const fonts = join(root, 'ios', APP, 'Fonts');
  if (existsSync(fonts)) await cp(fonts, join(appOut, 'Fonts'), { recursive: true });
  const r = spawnSync(process.execPath, [cli, 'build', 'src', '--target', 'ios', '--name', APP, '--output', outDir], {
    cwd: root,
    encoding: 'utf8',
  });
  if (r.status !== 0) {
    throw new Error(`spec build --target ios failed (exit ${r.status}):\n${r.stderr || r.stdout}`);
  }
  return appOut;
}

/** Copy the fresh emit's Views/ and Functions/ over the checked-in app; drop what it no longer writes. */
export async function writeEmit(emittedAppDir, checkedInAppDir, result, handKept = HAND_KEPT) {
  for (const rel of [...result.missing, ...result.different]) {
    await mkdir(dirname(join(checkedInAppDir, rel)), { recursive: true });
    await copyFile(join(emittedAppDir, rel), join(checkedInAppDir, rel));
  }
  for (const rel of result.extra) {
    if (rel in handKept) continue;
    await rm(join(checkedInAppDir, rel));
  }
}

export function formatReport(result) {
  const lines = [];
  for (const [label, files] of [['missing (the emit writes it, not checked in)', result.missing],
    ['extra (checked in, the emit no longer writes it)', result.extra],
    ['different', result.different]]) {
    if (files.length === 0) continue;
    lines.push(`  ${label}:`);
    for (const f of files) lines.push(`    ios/${APP}/${f}`);
  }
  return lines.join('\n');
}

export async function main(argv) {
  const flag = (name) => {
    const i = argv.indexOf(name);
    return i >= 0 ? resolve(argv[i + 1]) : null;
  };
  const repo = resolve(dirname(fileURLToPath(import.meta.url)), '..');
  // --root: check another copy of the app (the test runs it on a scratch copy).
  const root = flag('--root') ?? repo;
  const write = argv.includes('--write');
  const cli = flag('--cli') ?? join(repo, 'node_modules', '@spec', 'cli', 'bin', 'spec.js');
  const checkedIn = join(root, 'ios', APP);

  const entryPath = join(checkedIn, `${APP}App.swift`);
  if (existsSync(entryPath) && entryHoldsShell(await readFile(entryPath, 'utf8'))) {
    console.error(`check-ios-emit: ios/${APP}/${APP}App.swift still declares the nav shell (NavDestination / AdaptiveRootView).`);
    console.error(`  The compiler writes it to Views/NavShell.swift now; keep only the @main App struct in ${APP}App.swift.`);
    return 1;
  }

  const tmp = await mkdtemp(join(tmpdir(), 'spectest-ios-emit-'));
  try {
    const emitted = await emitIOS({ root, cli, outDir: tmp });
    const result = await compareTrees(emitted, checkedIn);
    const stale = result.missing.length + result.extra.length + result.different.length;
    if (stale === 0) {
      console.log(`check-ios-emit: ios/${APP} matches a fresh emit (${COMPARED_DIRS.join(', ')}).`);
      return 0;
    }
    if (write) {
      await writeEmit(emitted, checkedIn, result);
      console.log(`check-ios-emit: wrote ${stale} file(s) from a fresh emit:\n${formatReport(result)}`);
      if (result.missing.length || result.extra.length) {
        console.log(`  Files were added or removed: run \`xcodegen\` in ios/${APP} on the Mac and commit the project.`);
      }
      return 0;
    }
    console.error(`check-ios-emit: ios/${APP} is stale: ${stale} file(s) differ from what the compiler emits from src/ (rule 67).`);
    console.error(formatReport(result));
    console.error('  Re-emit and commit them in this branch: node scripts/check-ios-emit.mjs --write');
    return 1;
  } finally {
    await rm(tmp, { recursive: true, force: true });
  }
}

if (import.meta.url === pathToFileURL(process.argv[1] ?? '').href) {
  main(process.argv.slice(2)).then((code) => process.exit(code), (err) => {
    console.error(`check-ios-emit: ${err.message}`);
    process.exit(2);
  });
}
