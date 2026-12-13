# Changelog

Released versions are described in their
[GitHub releases](https://github.com/0xble/toolkit/releases).

## Next release

- `bin/ci gate` and `nightly` no longer write a local readiness receipt under
  `~/.local/state/ci-receipts`, and `CI_SKIP_LOCAL_RECEIPT` and
  `CI_RECEIPT_ROOT` are gone. The hosted exact-head check is the only merge
  gate. Tools that copied `templates/tool/bin/ci` should drop
  `write_local_receipt` the same way.
- Add a `go-private-modules` input and `go-private-ssh-key` secret to both
  reusable workflows, so a tool can import a private Go module. The key is a
  read-only deploy key, written under `RUNNER_TEMP` with GitHub's pinned host
  key; image mode refuses the input.
- Add a fail-open nightly guard for scheduled tool workflows. It skips the
  expensive lane only when the latest successful scheduled run covers the
  current default-branch SHA and is less than seven days old; manual dispatches
  always run and the weekly floor preserves drift coverage.

## v0.1.14

- Add the `sendguard` package for process-safe outbound duplicate-send claims.
  It stores only a SHA-256 digest in a flock-guarded, pruned JSONL ledger,
  preserves unverified claims, supports explicit duplicate overrides and
  caller-supplied remote-history checks, and maps duplicate claims to the
  `duplicate_send` operation kind and conflict exit/status.

## v0.1.13

- Add an opt-in `caller-qualification` input and a `lane-result` output to the
  reusable gate. A caller that sets it runs the lane check in its own required
  `qualification` job, which must require both the workflow result and
  `lane-result` to be `success`, and the reusable `gate / qualification` job is
  skipped. The default keeps existing callers unchanged.
