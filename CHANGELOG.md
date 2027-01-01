# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- CI also runs weekly (and on demand), so a removed Debian pin or a newly fixable
  CVE is noticed without waiting for a push. Scheduled runs test `main`.
- CI runs the shared pgTAP suite against the image it builds.
- `test/check-base-label.sh`, run in CI, fails when the base-image labels do not
  match `FROM`.
- CI checks shell formatting with shfmt, as the quality docs already said it did.
- `scripts/check-action-pins.sh`, run in CI, fails when an action is not pinned to a
  commit SHA or its version comment is not the tag that SHA belongs to.

### Security

- Everything the CI workflow names directly is pinned: actions by commit SHA, and
  shellcheck, shfmt, dprint, syft and grype by version and checksum
  (`scripts/install-ci-tool.sh`). syft, grype and dprint were installed by piping a
  remote script into a shell.

## [0.3.3] - 2027-01-01

### Fixed

- **Apache AGE upgrade scripts are now shipped.** The base image installs only the
  fresh-install script, so `ALTER EXTENSION age UPDATE` on an existing database failed
  with "no update path", and meanwhile the new library ran against the old catalog and
  broke queries on existing graphs (seen moving 1.7.0 to 1.8.0). The image now copies
  the `age--X.Y.Z--X.Y.Z.sql` upgrade scripts from the matching AGE source tag
  (`AGE_TAG`, `AGE_VERSION`). The build fails if that tag does not match the base
  image's AGE version.
- **Apt security pins refreshed.** The image no longer built: Debian had removed the
  pinned glibc version, so apt exited 100. The glibc set moves to deb13u6.
- **Base digest label corrected.** `org.opencontainers.image.base.digest` still named the
  previous base image; it now matches the digest in `FROM`.
- **`test/pgtap.sh` can no longer miss a failed assertion.** It piped the output into
  `grep -q` under `pipefail`, so an early match could make the pipeline report failure
  and the script carry on to report success.

### Changed

- CI lints shell scripts with shellcheck 0.12.0, pinned by version and checksum,
  instead of the version the runner provides.

### Security

- Moved the krb5 set to deb13u2, a Debian security update.
- Pinned the five packages grype newly reported with a fixable High finding: `apt`,
  `libapt-pkg7.0`, `zlib1g`, `login.defs` and `passwd`.

## [0.3.2] - 2026-10-26

### Fixed

- **Apt security pins refreshed.** The version-pinned `--only-upgrade` layer no longer
  built: Debian had superseded the pinned glibc, libcap2 and libsqlite3 versions, so
  apt exited 100. Refreshed those pins (glibc set → deb13u4, libcap2 → +b3,
  libsqlite3-0 → deb13u2).

### Security

- Pinned every package grype reported with a fixable High or Critical finding: the
  perl set (`perl`, `perl-base`, `perl-modules-5.40`, `libperl5.40`), the util-linux
  set (nine packages), `libpcre2-8-0`, `gzip` and `libtasn1-6`. Before the pins the
  gate failed with 20 Critical and 66 High findings; with them, and again on the
  final image, it exits 0 with no High or above.

### Changed

- **Apache AGE 1.7.0 → 1.8.0**, via the base image `apache/age:release_PG18_1.8.0`
  (digest re-pinned; the new base also moves PostgreSQL to 18.6). Fixes
  segfaults on CREATE/MERGE/SET with extra label columns and in the file loaders,
  a self-deadlock in variable-length-edge queries, and several wrong-result bugs;
  adds `MERGE ... ON CREATE SET / ON MATCH SET`, index scans, `shortest_path`,
  `reduce()` and `agtype`↔`jsonb` casts.
- **pg_textsearch 1.3.1 → 1.5.1** (still built from source via PGXS, pinned by git
  tag). 1.4.0 speeds up top-K queries with a `WHERE` filter and re-declares the
  standalone BM25 scoring functions `STABLE` (previously `IMMUTABLE`); 1.5.0 adds
  `tsquery` Boolean filtering, far less writer blocking during compaction and
  VACUUM, and fixes unstable BM25 scores and silent truncation in deep scans;
  1.5.1 fixes a concurrent spill/force-merge corruption bug. Upstream ships an
  upgrade script for every step (`1.3.1--1.4.0` through `1.5.0--1.5.1`).
- **pgvector 0.8.2 → 0.8.7** (still built from source, pinned by git tag). Picks up
  the HNSW vacuum fixes (possible index corruption, `hnsw graph not repaired`),
  IVFFlat build overflow and memory fixes, the PG18 Hamming/Jaccard performance
  regression fix, and the `avg` aggregate error on empty input.
- `.tmuxp.yml` (a per-machine tmuxp session file) is untracked and git-ignored.

## [0.3.1] - 2026-07-10

### Added

- **pgTAP test** (`test/pgtap.sh` + `test/sql/`): runs a **shared** pgTAP suite
  (`rag_trio.pgtap.sql`, byte-identical to the sibling `ragu-pglite`'s) that asserts
  the RAG-trio extensions and a `chunk` schema with one index per modality — HNSW
  (pgvector), GIN full-text, GIN trigram, and BM25 (pg_textsearch). Because the image
  ships extensions but no application schema, the runner builds `rag_trio.fixture.sql`
  in a throwaway container first, then asserts it. pgTAP is a **test-only** dependency,
  installed from PGDG (`postgresql-<major>-pgtap`) at test time — never shipped in the
  image. Runtime-agnostic like `smoke-test.sh` (`podman | container | docker`); scans
  the TAP for `not ok` via in-container `psql`, so no host `psql`/`pg_prove` is needed.
  This is the concrete cross-sibling proof that the same suite passes on both the WASM
  (PGlite) and native server engines.
- **[ADR-0009](docs/adr/0009-testing-strategy.md)** records the testing strategy:
  smoke (`smoke-test.sh`) + CVE scan (`scan.sh`) + the shared pgTAP suite
  (`pgtap.sh`), with pgTAP installed test-only (approach A, never in the image) and
  the suite kept byte-identical with the sibling `ragu-pglite` (its ADR-0008).

## [0.3.0] - 2026-07-09

### Security

- Patch newly-disclosed fixable base-image CVEs surfaced by grype (ADR-0006),
  version-pinned in the Dockerfile's security-upgrade layer:
  - glibc set (`libc6`/`libc-bin`/`libc-l10n`/`locales`) → `2.41-12+deb13u3`
    (CVE-2026-0915, CVE-2026-0861, CVE-2026-4046, CVE-2026-4437, CVE-2025-15281
    High; CVE-2026-4438 Medium);
  - krb5 runtime (`libgssapi-krb5-2`/`libk5crypto3`/`libkrb5-3`/`libkrb5support0`)
    → `1.21.3-5+deb13u1` (CVE-2026-40355, CVE-2026-40356 High);
  - `libsystemd0`/`libudev1` → `257.13-1~deb13u1`, `libgcrypt20` → `deb13u1`,
    `libsqlite3-0` → `deb13u1`, `sed` → `deb13u1` (Medium/Low).
  - Scan gate green again (only the policy-ignored gosu `golang.org/x/sys` Low
    remains, below the High threshold).

### Removed

- **Remove VectorChord (`vchord`)** — the image's sole copyleft /
  source-available component (AGPL-3.0 or Elastic License 2.0, dual) — ADR-0008,
  amends ADR-0004 by exercising its reserved permissive-only fallback:
  - **Vector search is now pgvector-only** (HNSW / IVFFlat). `01-create-extensions-rag.sql`
    creates `vector` directly (no `CASCADE`); the `vchord` `.deb` install layer and
    its per-arch sha256 block are dropped from the `Dockerfile`.
  - **The image becomes a fully permissive aggregate** —
    `Apache-2.0 AND PostgreSQL AND MIT`, **no copyleft floor**. No AGPL §13
    source-offer and no ELv2 managed-service prohibition apply to any component;
    public redistribution and SaaS are no longer license-constrained. OCI
    `licenses` label and `LICENSING.md` updated.
  - Preload drops to `shared_preload_libraries=age,pg_textsearch` (baked
    `postgresql.conf.sample` + `CMD`); the verify script and smoke test now
    expect **five** extensions (`age`, `vector`, `pg_textsearch`, `pg_trgm`,
    `libversion`).
  - **No `.deb` is fetched at build time anymore** — every non-base extension is
    source-built and git-tag-pinned (ADR-0006 check #3 dormant).
  - **Trade-off / capability loss:** VectorChord's disk-friendly RaBitQ
    quantization and scalable index build. At large corpus sizes pgvector HNSW is
    more memory-hungry and IVFFlat less accurate — revisit if the corpus outgrows
    pgvector.
  - **Breaking** for any consumer that created `vchord` indexes; fall back to
    pgvector index types.

## [0.2.0] - 2026-07-07

### Changed

- Replace ParadeDB `pg_search` (0.24.0) with **Tiger Data `pg_textsearch` 1.3.1**
  as the image's BM25 full-text engine (ADR-0007, supersedes ADR-0005):
  - `pg_textsearch` is **PostgreSQL-licensed** (permissive) and is now the only
    change to the license aggregate — the image's copyleft floor drops from hard
    **`AGPL-3.0-only`** back to VectorChord's **`AGPL-3.0-only OR Elastic-2.0`**,
    restoring a whole-image ELv2 path (no AGPL-only component remains). OCI
    `licenses` label and `LICENSING.md` updated accordingly.
  - Installed by **building from source via PGXS** (git tag `v1.3.1`) — pure C on
    native Postgres pages, no Tantivy/Rust, no upstream `.deb`; the same
    source-build pattern as pgvector and libversion.
  - Preload updated to `shared_preload_libraries=age,vchord,pg_textsearch`
    (baked into `postgresql.conf.sample` and the `CMD`); first-init
    `CREATE EXTENSION pg_textsearch`; the verify script expects it in place of
    `pg_search`.
  - **Breaking query-API change** for image consumers: BM25 indexes are now
    `USING bm25(col) WITH (text_config='english')` and ranked with the `<@>`
    operator in `ORDER BY` (pgvector-style), not `pg_search`'s `@@@` predicate /
    `paradedb.score`. Downstream `ragu-*` lexical queries must migrate.
  - **Capability loss:** no phrase/proximity queries (pg_textsearch stores no
    term positions). Not used by the current `ragu-*` consumers (bag-of-tokens
    BM25 fused by RRF), so no present functional impact.
  - Smoke test rewritten to the new BM25 index + `<@>` ranked-search syntax;
    verified end-to-end under Podman (all six extensions load; ranked query
    returns the expected row first).

## [0.1.10] - 2026-06-25

### Changed

- Harden the first-init against the intermittent `pg_search` flake:
  - bake `shared_preload_libraries = 'age,vchord,pg_search'` into
    `postgresql.conf.sample` so every initialized cluster (incl. the
    entrypoint's temporary init server) loads the preload from the config file,
    not solely from the CMD `-c` args;
  - add `02-verify-extensions.sql` to fail the init **loudly** if any of the six
    extensions is missing — a partial init can no longer produce a
    running-but-incomplete image;
  - smoke test now exercises a real `pg_search` BM25 index + `@@@` search.
  - Note: `pg_search` 0.24.0 **requires** preloading (verified) — it cannot be
    dropped from `shared_preload_libraries`.

## [0.1.9] - 2026-06-19

### Added

- Project roadmap (`docs/roadmap/roadmap.md`): vision, status, backlog, and
  release history. Top backlog item: harden the `pg_search` first-init against
  the transient v0.1.8 flake.

## [0.1.8] - 2026-06-15

### Changed

- CI: bump GitHub Actions (via Dependabot) — `actions/checkout` v6,
  `hadolint-action` v3.3.0, `gitleaks-action` v3, `upload-artifact` v7,
  `docker/setup-qemu`+`setup-buildx`+`login` v4, `build-push-action` v7.

## [0.1.7] - 2026-06-15

### Added

- CI **publish-on-tag** job: on `v*` tags (after lint + build-scan pass), build
  multi-arch (amd64 + arm64), push to `ghcr.io/jrjsmrtn/ragu-postgresql`
  (`:<version>` + `:latest`), and sign with **cosign keyless** (GitHub OIDC).
  README documents pulling and `cosign verify`.

## [0.1.6] - 2026-06-15

### Added

- Dependabot config (`.github/dependabot.yml`): GitHub Actions ecosystem
  (weekly, grouped, `ci:` prefix) and Docker ecosystem for the base image
  FROM/digest (weekly, `build:` prefix). Both target `develop`.

## [0.1.5] - 2026-06-15

### Added

- GitHub Actions CI (`.github/workflows/ci.yml`) on push/PR to `main`/`develop`
  (and `v*` tags): a **lint** job (hadolint, shellcheck, dprint, gitleaks) and a
  **build-scan** job that builds the image, runs the smoke test, and runs the
  syft SBOM + grype scan — reusing `build.sh` / `test/smoke-test.sh` /
  `test/scan.sh` so CI matches local. Runs on amd64 (pins verified to match).

## [0.1.4] - 2026-06-15

### Added

- OCI image labels (`org.opencontainers.image.*`): static title, description,
  licenses (`Apache-2.0 AND PostgreSQL AND MIT AND AGPL-3.0-only`), source, and
  base name + digest; plus `version` / `revision` / `created` as build-args.
  `build.sh [runtime] [tag]` stamps the dynamic ones from the git checkout.

## [0.1.3] - 2026-06-15

### Added

- repology `libversion` extension (version-string comparison functions +
  `versiontext` type, MIT): built from source — the `libversion` C library
  (CMake, `lib 3.0.4`) plus the PGXS extension (`2.0.0`); created on first init,
  no preloading. Smoke test asserts `version_compare2`.

## [0.1.2] - 2026-06-15

### Added

- README "Persistence" section: how PGDATA survives the container lifecycle
  (named volume / bind mount vs. no `-v`), the first-init-only behaviour of the
  extension scripts, and the **verified** Apple `container` anonymous-volume
  behaviour (bare `VOLUME` creates no anonymous volume; named volumes persist
  across `rm`) versus Docker/Podman.

## [0.1.1] - 2026-06-15

### Fixed

- Pre-push hook: guard the hadolint container fallback on `podman info`
  (reachability) instead of `command -v podman` (installed), so a stopped
  podman machine degrades to a skip-with-warning instead of hard-blocking
  pushes.

## [0.1.0] - 2026-06-15

### Added

- Ragù PostgreSQL image: `apache/age:release_PG18_1.7.0` (PostgreSQL 18 +
  Apache AGE 1.7.0) extended with pgvector 0.8.2 (built from source),
  VectorChord (`vchord`) 1.1.1 (upstream `.deb`), and `pg_trgm`, for graph +
  vector + lexical retrieval in one database.
- VectorChord support: installed from the per-arch upstream `.deb` and enabled
  via `shared_preload_libraries=age,vchord` (overrides the base `CMD`);
  `vchord` created with `CASCADE` on top of pgvector.
- ParadeDB `pg_search` 0.24.0 (BM25 full-text / hybrid): installed from the
  per-distro/per-arch upstream `.deb` (codename derived from the base image);
  preload extended to `age,vchord,pg_search`. **Note:** `pg_search` is
  AGPL-only, making AGPL-3.0 the image's copyleft floor (see `LICENSING.md`,
  ADR-0005).
- Container security checks (ADR-0006): base image pinned by digest; VectorChord
  and pg_search `.deb`s sha256-verified per arch before install; `test/scan.sh`
  for SBOM (syft) + vulnerability scan (grype) with a `.grype.yaml` policy.
- Runtime-agnostic smoke test (`test/smoke-test.sh`: podman | container | docker).
- Podman-first / Docker-compatible `compose.yaml` (PG18-correct
  `/var/lib/postgresql` volume).
- Project orchestration alignment at tier **t1**: CLAUDE.md, Apache-2.0 LICENSE,
  this changelog, foundation ADRs, and pre-commit quality gates.

### Security

- Patched `libgnutls30t64` (deb13u1 → deb13u4) and `libcap2`
  (→ deb13u1+b1), version-pinned, to clear the fixable High/Critical CVEs
  surfaced by grype (CVE-2026-42010, CVE-2026-33845 Critical; CVE-2026-42009/
  5260/3833/33846, CVE-2026-4878 High).
- `.grype.yaml` gate policy: fail only on fixable-and-unpatched High/Critical;
  CVEs with no apt remediation and the gosu Go-stdlib are ignored by documented
  policy. The grype gate now passes (no actionable High/Critical remain).

### Verified

- Built and smoke-tested under Podman and Apple `container` (AGE 1.7.0,
  pgvector 0.8.2, vchord 1.1.1, pg_search 0.24.0, pg_trgm 1.6; AGE Cypher
  round-trip and pgvector distance OK; `vchord` and `pg_search` load,
  confirming the `age,vchord,pg_search` preload override works).
