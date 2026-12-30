# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.1.4] - 2026-12-30

### Fixed
- Clean up temporary files after installing a release and support unauthenticated
  downloads with macOS Bash 3.2.

### Changed
- Build the CLI with Go 1.27.5 and `golang.org/x/tools` v0.54.0. The action
  continues to use the target project's Go version when running tests.
- Update CI to golangci-lint-action v10.0.0, golangci-lint v2.16.0 and
  govulncheck v1.11.0. Sign release assets with cosign v3.1.7.

## [1.1.3] - 2026-10-22

### Changed
- Build with Go 1.27.3 and restore the target project's Go toolchain before
  running its tests. Pin the released report actions in CI.

## [1.1.2] - 2026-10-11

### Fixed
- The release workflow now runs when a Release is published, not only on the tag
  push. GitHub skips push-triggered runs when the head commit message contains
  `[skip ci]`, and for a tag push the head commit is the tagged commit. The
  Go Report Card job commits `chore: update Go Report Card badge [skip ci]` to
  `main` on every push, so `main`'s tip carries that marker much of the time --
  and v1.1.1 was tagged at exactly such a commit, so no release run started and
  the release went out with no assets. The `release` trigger is not subject to
  the skip directive.
- The version is checked for a stable `vMAJOR.MINOR.PATCH` shape on every path
  into the workflow. Only the push trigger filtered the tag, so a
  `workflow_dispatch` naming `v1.2.0-rc.1` -- or a Release published at such a
  tag -- reached the alias step, which derives the major with `%%` and would
  have force-moved `v1` onto a prerelease. Prerelease Releases are skipped
  outright, and concurrent runs for one tag no longer race to upload assets.


## [1.1.1] - 2026-09-13

### Fixed
- Releases now actually carry their artifacts. The release workflow had run
  exactly once, on v1.0.0, and failed; all three existing releases were created
  by hand and carry no assets. Because `scripts/install-release.sh` downloads
  those archives, every consumer hit
  `::warning::release download failed; falling back to source build` on every
  run and paid for a source build. Three defects had to be fixed before a run
  could finish:
  - `gh release create` was not idempotent, which is what actually killed the
    one run: creating a Release through the UI also creates its tag, which is
    what starts this workflow, so the Release usually already exists by then.
    The build, SBOM, signing and attestation had all succeeded and every
    artifact was discarded on that one line.
  - cosign was still passing `--output-signature` / `--output-certificate`,
    which cosign v3 ignores under its bundle format; with no `--bundle` it
    aborts and `set -e` stops the job. Signing now writes
    `<artifact>.cosign.bundle`, and `cosign-release` is pinned explicitly so a
    future installer bump cannot move the tool silently.
  - the `v*.*.*` tag filter matched prerelease tags such as `v1.2.0-rc.1`, and
    the alias step derives the major with `${v%%.*}`, so publishing a release
    candidate would have force-moved `v1` onto it. The filter is now
    `v[0-9]+.[0-9]+.[0-9]+`.
- `gh release upload --clobber` can no longer overwrite a published release's
  assets. The checkout step has no `ref:`, so a manual dispatch naming an
  existing tag builds the dispatch ref; the upload branch now refuses unless
  the run's own ref is a tag and that tag is the one being published. Checking
  the name alone would not do it — `GITHUB_REF_NAME` is the short name of a
  branch just as much as of a tag, so a dispatch from a branch named `v1.1.1`
  would have passed while building the branch. A dispatch started from the tag
  itself still works; that is the documented recovery path.
- `README.md` and `SECURITY.md` documented verification with
  `cosign verify-blob --signature ....sig --certificate ....pem`. The bundle
  format ships a single `.cosign.bundle` instead, so the project's own
  documented verification would have failed on every newly published artifact.

No change to the Action's behaviour or its inputs and outputs; the Go code is
untouched. The effect for consumers is that prebuilt binaries become available
for the first time, replacing the per-run source build.

## [1.1.0] - 2026-08-25

### Added
- `.gitignore`, `.editorconfig`, Dependabot config, issue/PR templates,
  `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`, and a `.golangci.yml` lint config.
- Full CLI reference in the README (`run` flags and the `validate-paths`
  subcommand), plus a note about the differing default `cover-mode` between the
  CLI (`set`) and the Action (`atomic`).
- `golangci-lint` step in CI and a `make lint` target.
- Supply-chain hardening: a `govulncheck` CI job, and release-time cosign
  keyless signing, an SBOM (Syft, CycloneDX), and SLSA build provenance
  attestations for every archive and `checksums.txt`.
- Go Report Card workflow (`soulteary/goreportcard-action`) that grades the
  project locally, renders a self-contained SVG badge, and commits it back —
  no dependency on the (now sunset) `goreportcard.com` service.
- Patch-coverage gate (`scripts/check-patch-coverage.sh`, new lines `>= 90%`)
  wired into CI on pull requests, with a `--selftest` mode the CI verifies.
- `lefthook` pre-commit/pre-push config for local `gofmt`/`vet`/`lint`/`test`.
- `CODEOWNERS` and `.github/FUNDING.yml` governance files.
- Documented artifact verification (`cosign verify-blob` and
  `gh attestation verify`) in `SECURITY.md` and the README release section.

### Changed
- Renamed the CLI binary and install path from `gotestreport` to `gtr`
  (`go install .../cmd/gtr@latest`); all docs, scripts, and the Makefile now
  use `gtr`.
- Bumped the Go toolchain to 1.26.6 across `go.mod` and the test fixtures.
- Pinned all third-party GitHub Actions to full commit SHAs (with a trailing
  version comment) instead of floating major tags.
- Expanded `.golangci.yml` to an explicit allow-list that additionally enables
  `gosec`, `revive`, `gocritic`, `bodyclose`, and `nolintlint`, and pinned the
  linter version in CI.
- README coverage numbers are now derived from CI artifacts (single source of
  truth) rather than hand-maintained per-package percentages.

### Fixed
- Resolve a relative `-coverprofile` path against the process working
  directory rather than the `go test` directory, so coverage is collected
  correctly when `--directory` is set.

## [1.0.0]

### Added
- Initial release: single `go test -json` run producing a deterministic
  Markdown report, self-contained SVG coverage badge, and JSON output, with a
  GitHub Actions Job Summary, coverage gates, and optional in-repo write-back.

[Unreleased]: https://github.com/soulteary/go-test-report-action/compare/v1.1.4...HEAD
[1.1.4]: https://github.com/soulteary/go-test-report-action/compare/v1.1.3...v1.1.4
[1.1.3]: https://github.com/soulteary/go-test-report-action/compare/v1.1.2...v1.1.3
[1.1.2]: https://github.com/soulteary/go-test-report-action/compare/v1.1.1...v1.1.2
[1.1.1]: https://github.com/soulteary/go-test-report-action/compare/v1.1.0...v1.1.1
[1.1.0]: https://github.com/soulteary/go-test-report-action/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/soulteary/go-test-report-action/releases/tag/v1.0.0
