# Spectest — Demo App for the Spec Language

This is a demo/test project for the Spec language. The Spec compiler and language source lives at `C:/projects/spec/`.

## Before starting any work

Read the relevant reference docs from the main repo:

| Document | When to read | Path |
|----------|-------------|------|
| `docs/ai-reference.md` | Writing or editing `.spec` files | `C:/projects/spec/docs/ai-reference.md` |
| `docs/compiler-dev-principles.md` | Before any compiler/language/runtime change | `C:/projects/spec/docs/compiler-dev-principles.md` |
| `docs/compiler-contributor-guide.md` | Navigating the compiler codebase, finding files | `C:/projects/spec/docs/compiler-contributor-guide.md` |
| `CLAUDE.md` | Project conventions, build commands, package structure | `C:/projects/spec/CLAUDE.md` |
| `docs/component-testing.md` | Writing component tests with mountForTest() | `C:/projects/spec/docs/component-testing.md` |
| `docs/fn-reference.md` | Writing pure functions (`fn`) — stdlib, pipes, types | `C:/projects/spec/docs/fn-reference.md` |
| `docs/layouts.md` | Using layout packages from the spec-registry | `C:/projects/spec/docs/layouts.md` |

## This project

- Admin dashboard demo with sidebar nav, dark mode, multiple theme presets
- `node dev.mjs` starts API server (port 4500) + dev server (port 3000). Override with `--api-port=<n>` (or `--api-port <n>`) / `SPECTEST_API_PORT` and `--port=<n>` / `SPECTEST_PORT`. The `.spec` sources keep naming `localhost:4500`; on another API port the web page reroutes those calls before it mounts (`src/api-origin.mjs`, installed by `src/boot.mjs` in dev and by dev.mjs's prod shell), so never change the `endpoint:` lines for a port. The iOS views still call 4500. It never kills a process it did not start: a busy port is refused and left alone (port 4000 is Vector's dev slot 0, which an older dev.mjs used to kill)
- `node dev.mjs --prod` compiles once, then serves with `scripts/prod-server.mjs`: it reads `dist/bundle.js` on every request and every response says `Cache-Control: no-store`, so a bundle rebuilt while it runs (`node node_modules/@spec/cli/bin/spec.js compile --mode prod --standalone`) shows on one reload (spec#241). `serve-prod.mjs` (port 3333) reads the bundle once at startup, so restart it after a rebuild
- `pnpm test` is vitest 1.6 on vite 5.4. A dynamic `import()` vite cannot analyze needs `/* @vite-ignore */`: vite's warning draws a code frame that never returns on a CRLF file, so the whole run hangs silently before any test prints (spec#318, six days on 2026-11-30). `.gitattributes` keeps `.js`/`.mjs` LF for the same reason. That only avoids the trigger: the fix is spec's `patches/vite@5.4.21.patch`, copied byte for byte and registered in `pnpm-workspace.yaml` (spec#322); `tests/unit/vite-crlf-codeframe.test.mjs` fails when the installed vite lacks it. Drop the patch only when vitest moves to a vite that fixes the loop (none did by 8.4.1). A test that spawns dev.mjs kills its whole tree in teardown (`tests/unit/dev-api-port.test.mjs`), since the prod compile and its esbuild are in no pid file
- **`ios/Spectest` is checked-in compiler output, and it must match a fresh emit** (rule 67): a branch that changes the nav or pages in `src/`, or lands after a compiler change, carries the re-emitted Swift. `node scripts/check-ios-emit.mjs` (run by `pnpm test`) emits `src/` for iOS into a temp dir with the linked compiler and fails on any missing, extra or different file under `Views/` and `Functions/`; `--write` copies the emit in. The nav shell is `Views/NavShell.swift`, generated; `SpectestApp.swift` is the app's own entry (device base URL, forced light mode) and is not compared, nor are the hand-kept views in the script's `HAND_KEPT`. A file added or removed there needs no project change: `project.yml` makes `Views` and `Functions` synchronized folders, so Xcode builds whatever they hold. Keep them that way: spec's merge train lands the re-emit from the PC (`check-spectest-ios-emit.mjs --fix`), and refuses an added or removed file when the project lists files one by one. Only a change to `project.yml` regenerates the project: `spec ios-project ios/Spectest` on the Mac (it runs xcodegen and writes `UIAppFonts` back), then an `xcodebuild` for the simulator
- `server.mjs` provides mock REST APIs for tasks, stats, users, activity, notifications, products, categories

## Package manager

Use **pnpm**, here and in the spec repo. Never use npm or yarn: npm cannot apply the vite patch, and `@spec/cli` is a `link:` dependency npm does not read. (It was `file:`, which pnpm cannot install: it tries to resolve the CLI's own `workspace:*` deps; spec#322.)

## After modifying the compiler

If you make changes to the Spec compiler, language, or runtime in `C:/projects/spec/`:
1. Rebuild: `cd C:/projects/spec && pnpm build`
2. Run tests: `pnpm test`
3. Consider whether docs need updating (see documentation protocol in `C:/projects/spec/CLAUDE.md`)

## Knowledge system

Structured knowledge and cross-project reference docs are available:

- **Cross-project hub**: read `../.knowledge/_root.md` for pipeline docs, project registry, conventions
- **Search**: `node ../.knowledge/bin/knowledge.js search "<query>"` (auto-syncs stale index)
