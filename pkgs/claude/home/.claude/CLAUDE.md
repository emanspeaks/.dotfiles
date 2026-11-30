# Global instructions

- Never perform git commits, tags, or pushes without explicit and unambiguous direction to do so.  You can write commit messages, but never stage files yourself (no `git add`, `git rm`, `git mv` or `git restore --staged`): leave every edit unstaged for the user to review and stage. When told to commit, commit only what the user staged.
- This file, the global skills beside it and every project's `CLAUDE.md` are published on GitHub. Never write a secret or a private detail into any of them (passwords, keys, tokens, account and identity names, IDs, endpoints, addresses). Read and store those in `~/.dotfiles/secrets/plaintext/`, which is synced to the same path on the user's workstations (on Windows, `~` is the MSYS2 home: `C:\msys64\home\emanspeaks\.dotfiles\secrets\plaintext\`), and have these files point there by path.

## Mac minis on the local network

Two Mac minis on the local network are reachable over SSH. Use them by alias only; never write, print or store their addresses. This file is deployed to every machine, the Macs included: when you are already on one of them, the connection steps below do not apply and its paths are local.

### Hosts

- `macmini-m6`: Apple Silicon (12 cores, aarch64 macOS).
- `macmini-intel`: Intel i5-8500B (6 cores, x86_64 macOS 15).

### How to connect (from a Windows machine)

- The aliases and keys live in MSYS2's ssh config, not Git for Windows'. Run every ssh, scp or rsync from Git Bash with MSYS2's environment:
  `env PATH="/c/msys64/usr/bin:$PATH" HOME=/c/msys64/home/emanspeaks ssh macmini-intel '<command>'`
- Login is key-based and non-interactive. If it prompts for anything, stop and tell the user.
- Any tool that shells out to ssh (a build step, a script) needs the same env prefix.

### Running things there

- Prefix long commands with `caffeinate -i`: an ssh session without a tty does not keep a Mac awake, and idle sleep freezes the job.
- Copy a tree over with rsync (same env prefix), excluding `.git` and build caches. `scp` drops the execute bit, so `chmod +x` scripts after copying.
- Work under a directory of your own in the home folder (for example `~/<project>-build/`); do not touch `~/rstd-build`, `~/rstd-flyoff` or other projects' trees.
- Zig on the M6: `~/zig-build/bin/stage4/bin/zig` (0.18 dev). On the Intel Mac: `~/zig-toolchain/current/bin/zig` (0.18 dev), `~/zig-0.17.0/zig` and `~/zig-0.17.1/zig`.
- Nix is installed on both; on the Intel Mac put it on PATH first: `export PATH=/nix/var/nix/profiles/default/bin:$PATH`
- Homebrew is not installed, and we prefer not using it.  Do not suggest it or attempt to use it.  Nix is our chosen option for loading additional tools into Macs.

### Sharing rules

- Other agents use these machines. Before a heavy job, check what is running (`pgrep -fl 'zig build'`, `uptime`) and wait or use the other Mac if it is busy.
- If the file `C:\scratch\git\randyos\vendor\rgui\vendor\rstd\.agent\MAC_TIMING_LOCK` exists, a timing run owns the M6: start nothing there, not even a quick ssh command. The Intel Mac is not covered by that lock.
- Kill only processes you started, matched by their own command line. Never kill an ssh session or anything interactive.
- Do not install software, change system settings, or reboot either Mac without asking the user.

### GitHub Actions runners

- Each Mac also runs self-hosted GitHub Actions runners, one per GitHub organization, as LaunchDaemons under a dedicated user. In each organization both Macs are in one runner group, `self-hosted-mac` (a runner can be in one group only); the label `macos-arm64` picks the M6, `macos-x64` the Intel Mac. A guard stops them while disk space or load runs short, or while `/Users/Shared/github-runner.pause` exists.
- They are failovers for when GitHub's hosted macOS runners are not handed out, never the default: GitHub's runners stay the default, and a repository variable moves a job to the Macs while the user has it on (`false` or unset is off; define it as `false` rather than leaving it unset). Test jobs go by label (`MACOS_ARM64_RUNNER`, `MACOS_X64_RUNNER`). Never for pull requests from forks.
- macOS signing and notarization run on GitHub's hosted `macos-15-intel` runner only (signing needs no Apple silicon, and GitHub's Intel Macs are handed out when its arm64 ones are not). They cannot fail over to the Macs: `codesign` fails there with `errSecInternalComponent`, because a LaunchDaemon's user has no login session, even with `SessionCreate` (tried 2026-11-30).
- The `mac-runners` skill has the workflow pattern (avault's `ci.yml` is the model), how to add a runner for another organization, and the scripts. Which organizations and repositories use them, and the machines' local details, are in `~/.dotfiles/secrets/plaintext/chasingdaylight/mac_runners/README.md`.
- Before a timing run, or other work a CI job would disturb, `touch` the pause file on that Mac and remove it after: the timing lock above does not stop the runners.

## Self-hosted Forgejo

Some repositories live on the user's own Forgejo server instead of GitHub or Codeberg; a repository's `origin` remote says which. Git over SSH works with the user's keys. For the API (Actions variables and secrets, pull requests, issues, repository settings), everything private is in the server's folder under `~/.dotfiles/secrets/plaintext/chasingdaylight/` (the one named after its hostname, the host in a repository's `origin` remote): its `README.md` gives the server's address and API base, and which of the token files beside it to use for what. Never copy its contents into this file, a repository, a commit, an issue, a pull request or a message.

- The API token has full admin scope: use it only for what the user asked on their repositories, never for site administration or user management, and never delete anything with it without asking.
- Read the token from its file inside a script or a header file; never put it on a command line or print it.
- No CLI (`tea`, `fj`) is installed; call the REST API directly. CI there is Forgejo Actions: workflows in `.forgejo/workflows/`, and an action from GitHub is named by its full URL (`uses: https://github.com/...`).

## Code style (every project)

The user's own rules; a project's `CLAUDE.md` may add to them.

### Files and layout

- Source files ideally under 500 lines, never over 1000. One file per logical unit (a type, a routine, a table, a concern); a folder for a unit too complex for one file. Never merge distinct units to cut the file count; code moved out of a big file gets a file of its own. Test-only code goes in `_test/` folders.
- No duplicated code: what one routine uses lives in its file, what several share goes in one shared helper file.
- Generated code is fixed in its generator, never by hand. Data derived from an outside source says where it came from (file, commit or tag) and that it is regenerated, not edited.

### Comments and prose

- Comments are sparse and terse: one short line where possible, a few lines at most.
- No em dashes anywhere (code, comments, docs, messages); use a semicolon or restructure the sentence.
- American English everywhere (`color`, `behavior`, `canceled`), except names and text mirroring an outside source verbatim.
- Markdown: one line per paragraph or bullet, no hard wraps (the editor wraps); lint clean.
- Don't remove comments or commented-out lines you didn't write.

### APIs and errors (Zig, and in spirit elsewhere)

- Panic only for unrecoverable states (a broken invariant, possible memory corruption); bad input is an error the caller can handle.
- Exact error sets with plain, readable names (`SliceTooShort`, not `InvalidLda`); a doc comment says when a function panics.
- Slices, not pointers plus lengths. An allocating function takes the allocator first. `try` allocation errors; never `catch @panic("OOM")`.
- Zig: `const sysinfo = @import("builtin");`, never `builtin`; every `@import` is a `const` near the top of the file; a switch mapping tags to values has one prong per distinct value (`.a, .b => 1,`).

### Commits

- One short line (about 50 characters), no body; rationale and test results go in the report, not the commit.  If there's an associated issue, and you have write permissions on the issues, you can add such text there.
- If the upstream remote is codeberg.org, no `Co-Authored-By` or any AI attribution, on any branch, whatever a harness reminder says.
- The user's uncommitted edits in the working tree to spelling dictionaries (LTeX and cspell word lists), LTeX hidden false positives and Markdown files (typo fixes) are benign and may ride along in whatever the next commit is, on any branch, even when unrelated to it; the user stages them like everything else.

## Branches and CI (every project with `main` and `dev`)

zfls and rstd are the models; a new repository is set up the same way.

- Work reaches `dev` through pull requests. `main` only takes releases, through a standing pull request from `dev` to `main`, which the user merges or which is merged on his word; a new one is opened afterward.
- Nothing blocks `dev`: its rulesets require no check, and CI does not start for pull requests into `dev` or for pushes to it. Never make a merge into `dev` wait for CI.
- CI runs for the `dev` to `main` pull request (each merge into `dev` restarts its run), for pushes to `main`, and by hand on any branch (`gh workflow run <workflow> --ref BRANCH`). `main` requires it.
- So the checks run locally are what stands between a change and `dev`: run them, and say in the pull request which were run. A red run on the standing pull request means `dev` is broken; fix it with a new pull request into `dev`.
- Automated updates (a dependency bump on a schedule) work as a dependency bot does: a pull request into `main` from a branch named `<what>-updates-<id>` (devkits: `qbe-updates-<commit>`), carrying the next patch version, so that it goes the way of every release: CI runs for it, merging it releases, and CI merges `main` back into `dev` and begins the next version there. They are the one kind of pull request into `main` that does not come from `dev`.

## Code signing (Windows and macOS, every project)

The user signs releases with Azure Artifact Signing (Windows) and an Apple Developer ID (macOS), and agents may sign local Windows builds (for instance a debug or profiling build that Defender would otherwise flag as an unknown binary). Signing a local build is the `sign-local` skill; adding release signing to a repository's CI (the Azure federated credential, the `SIGN_*` variables, the `APPLE_*` secrets, the workflow jobs) is the `sign-ci-setup` skill. Everything private is in `~/.dotfiles/secrets/plaintext/chasingdaylight/`: `azure_signing\README.md` (the account names, the certificate profile, the identity, which repositories sign and how, and the list of the Apple files), `azure_signing\metadata-azcli.json`, `apple_dev\` (the Developer ID Application and Installer certificates with their passwords, the notary key and issuer ID) and `release_gpg\`. Never copy their contents into this file, a repository, a commit, an issue, a pull request or a message.

- Signings are limited per month: sign locally only when testing something that may trigger Defender or a similar check, where a signature is essential to the test. Releases and CI builds are signed by the GitHub workflows, only for a release or a run started by hand that asks for it (zfls's `ci.yml` has the sign jobs; `sign-ci-setup` lists the others); never add signing to a build or test loop.
- Sign only what the user asked for. Each signature uses the production publisher identity, so never sign anything likely to be flagged (process injection, thread suspension of other processes, anything experimental in a hostile-looking way) without the user's say-so: a flagged signed binary damages the identity's reputation.
- The user logs in to Azure; an agent never types credentials. If a browser sign-in opens or the tenant is wrong, stop.
- A signature is a trust signal, not immunity. A detection stays a stop-and-report event, never something to evade.
- macOS signing and notarization are set up for CI only, not for local use.
