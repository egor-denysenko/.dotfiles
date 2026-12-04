# Scripts

## Skills Structure

All skills live in `dot_agents/skills/`, managed by chezmoi and synced to `~/.agents/skills/`. The tree is split:

- `dot_agents/skills/personal/<name>/` — hand-written, not vendored
- `dot_agents/skills/vendored/<name>/` — pulled by `vendor-skills.sh`; each contains a `dot_vendored-version` marker (`<source>@<ref>`)

Both opencode and pi recurse under `~/.agents/skills/`, so the split is purely organizational — discovery still works.

## install-skills.sh

Copies skills from the chezmoi source to `~/.agents/skills/`.

```bash
./scripts/install-skills.sh
```

## vendor-skills.sh

Vendors third-party skills into `dot_agents/skills/` using the `skills` CLI.
YAML parsing is done via `chezmoi execute-template` (no `yq` required).

### Prerequisites

- `skills` CLI installed: `pnpm add -g skills`
- `chezmoi` installed (already a hard dep of this repo)

### Usage

```bash
./scripts/vendor-skills.sh            # vendor everything in YAML
./scripts/vendor-skills.sh --dry-run  # print planned actions, write nothing
```

Reads pinned sources from `.chezmoidata/third_party_skills.yaml` (under
the `third_party_skills:` key). Git checks out each pinned tag or commit before
the skills CLI runs local, full-depth discovery (including nested plugin skills).

### Pinning

- **With tags**: `ref: skill-v3.1.1`
- **Without tags**: `ref: <commit-hash>`

### Upgrade workflow

```bash
$EDITOR .chezmoidata/third_party_skills.yaml  # change ref
./scripts/vendor-skills.sh
git add .chezmoidata/third_party_skills.yaml dot_agents/skills/
git commit -m "Upgrade third-party skills"
chezmoi apply
```

## Pi provider-filter regression tests

Run `node --experimental-vm-modules --test scripts/pi-model-provider-filter.test.mjs`
with Node 22.18+ (native TypeScript support). Tests cover exact model identity,
provider cycling, snapshot-load filtering, and hook cleanup using a mocked Pi runtime.

## DJI dictation helper

`scripts/dji-dictation/` contains the dependency-free Linux Go recording-toggle helper and tests (no Enter action or click delay). `run_onchange_after_build-dji-dictation.sh.tmpl` tests and builds it to `~/.local/bin/dji-dictation` on machines with `[data] dji_dictation = true`. Go is required; binaries are not committed. The Sway binding calls the binary directly.

Validation: `cd scripts/dji-dictation && go test -race ./... && go vet ./...` (rendered-binding tests require chezmoi).

Run `dji-dictation doctor` in the Sway session to check receiver IDs, the live layout plus installed F20 remap, executables, and Voxtype status. Sway exposes layout names, not the full active keymap: doctor is a sanity check, not proof of physical-button delivery. Verify that by pressing the button. Supported Consumer Control product IDs are 16661 and 16405; update both the Sway template and helper allowlist for additional variants. Concurrent toggle invocations are discarded using a per-session nonblocking lock; transcribing is a deliberate no-op, and unexpected states/session failures are reported on stderr.

## Waybar Voxtype spinner

`scripts/voxtype-spinner/` contains the dependency-free Go filter for Waybar's `custom/voxtype` module and tests (language emoji, animation only during transcription, tooltip augmentation). `run_onchange_after_build-voxtype-spinner.sh.tmpl` tests and builds it to `~/.local/bin/voxtype-spinner`; gated by the `voxtype_spinner` data flag, which defaults to enabled. Go is required; binaries are not committed. The Waybar `exec` pipes `voxtype status --follow` into the binary.

Validation: `cd scripts/voxtype-spinner && go test -race ./... && go vet ./...`.

## seal-of-approval

`dot_local/bin/executable_seal-of-approval` deploys to `~/.local/bin/seal-of-approval` (first on PATH). It approves a PR with the seal GIF as the only review comment: `seal-of-approval [PR] [ALT TEXT]`. `PR` defaults to the current branch; `ALT TEXT` defaults to "Seal of approval" and should be in the PR's language. Written in the POSIX subset, so it works under `sh`, `bash`, and `zsh`. The `seal-of-approval` skill is a thin wrapper around it.

## run_once scripts

Scripts prefixed with `executable_run_once_` in `dot_config/scripts/` are deployed to `~/.config/scripts/` and run once on `chezmoi apply`. Chezmoi tracks execution state — they won't re-run unless you clear `~/.local/share/chezmoi/run_once/`.

| Script | Purpose |
|--------|---------|
| `executable_run_once_ensure_agents_skills_dir.sh` | Creates `~/.agents/skills/` |

Pi discovers `~/.agents/skills/` natively (see `docs/skills.md` in the installed
package), so no symlink into the agent directory is needed. `PI_CODING_AGENT_DIR`
is `~/.config/pi/agent` (set in `dot_zshenv`); the legacy `~/.pi/agent` tree is gone.

---

**Rules:**
- When adding or moving scripts, update this file.
