# Noop: read this first

`AGENTS.md` is longer than Antigravity's limit for one rules file, so the essential is here. **Then open `AGENTS.md` (Part 1), `HANDOFF.md` and `docs-noop/LISEZ-MOI.md` yourself.**

- **`../PLAN.md` comes first** (27 December 2026): NOOP 12 with raw data on the iPhone, food and workouts on a website. PR 2 (the coach, this branch) is paused: keep it, do not merge it.
- Talk to Youssef in simple French, with "tu". Short answers. Say plainly what was not tested.
- **Noop 1 is frozen**: the published app (`../noop-whoop`, `main`) and its server record the raw data of the strap, which exists nowhere else. Never deploy to it, never touch `/opt/noop`, its container or its data. This app gets its own server, Noop 2.
- Never merge, publish, deploy or change Caddy without Youssef's agreement for that one time.
- Never push or open a PR on `ryanbr/noop`. With `gh`, always write `--repo youssef-aitelourf/noop-base`: without it, `gh` picks `ryanbr/noop`.
- Never invent a value: missing data is shown as missing.
- No secret, server address, e-mail or health data in Git, logs or the conversation.
- Add files one by one: no `git add -A`, no force push. Never delete `server/build/` in `noop-whoop`.
- One Xcode build at a time, never during Maestro. Turn the simulator off after the tests.
- A test that fails is a fault in the code until proven otherwise. Give real results, failures included.
- Mac tests: only `Tests-E2E/strand-tests.sh`. Never run `xcodebuild test` on the `Strand` scheme directly, nor open the Mac app: macOS would ask Youssef for Bluetooth after each build.
