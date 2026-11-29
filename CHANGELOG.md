# Changelog

All notable changes to this project are documented here.

## Unreleased

- Import canonical DEG 1.1.1 to retain donor correlation in exact contrast
  refits with numeric covariates. The `v1.0.1` GHCR image is published and
  validated; its Git tag and GitHub Release remain pending. See
  [image provenance](docs/releases/v1.0.1-image.md).

## 2026-11-29 — v1.0.0

- Published an AMD64 application image with immutable digest
  `sha256:5899368a54f428c7e1b238b1b6998b1d0c4c61248129bb753efd22653a75bb1a`, built from source commit `2995f187905209bd72a1d91cc6ba9cb365399617`.

- Imported canonical `OMIX-DEG-Analysis` v1.1.0 (tag
  `module/omix-deg-analysis/v1.1.0`, commit `66696fc`; previously 0.4.4).
- New options: `--paired_design blocked` (donor as fixed effect),
  `--numeric_covariate_columns`, `--normalization_scope supplied_matrix` with
  `--low_count_filter cpm|none`, `--whole_matrix_cpm_threshold`,
  `--whole_matrix_min_samples`, and `--normalization_factors` for released
  whole-dataset TMM factors.
- Breaking: `--contrasts` has no default (canonical OMIX 1.0.0 change). A
  comparison is inferred only for exactly two replicated groups; otherwise pass
  one explicitly. Application interface version 2; `run_manifest.json` reports
  `application_interface` `raw-count-table-v2`.
- Defaults otherwise unchanged; container base image unchanged.

## 2026-10-25 — v0.1.1

- Published an AMD64 application image with immutable digest
  `sha256:b78e452318131927b5a140e399d59350e1834d1f63239376f18637ebb0568854`.
- Added documented Docker and Apptainer/Singularity launch paths, a public
  smoke/parity validation entry point, container-contract documentation, and
  an MIT license.
- Included applicable documentation and launch helpers in the OCI image.
- Kept the byte-preserved canonical OMIX science, raw-count/RSEM contract, and
  user-visible model defaults unchanged.

## 2026-10-25 — v0.1.0

- Established the standalone Container-as-a-Function application boundary for
  tabular raw-count differential-expression analysis, with explicit `/data`
  and `/output` mounts and a stable result bundle for orchestration.
- Added the application interface schema, OncoChat adapter contract,
  architecture documentation, container usage guide, ignore rules, and
  GitHub validation workflow.
- Pinned the byte-preserved canonical OMIX DEG source and its SHA-256 record;
  CI verifies the export before running the container smoke and parity tests.
- Added support for fractional RSEM `expected_count` count-scale input through
  canonical OMIX v0.4.4, with direct CLI and container smoke-test coverage.
- Kept MOO and continuous-expression modes outside this standalone application
  contract. They remain canonical OMIX capabilities rather than application
  inputs.

## Release policy

Each release requires an explicit version decision, a clean source commit,
successful CI, a linux/amd64 image validation, and publication of an immutable
image digest. The versioned GitHub Release is the authoritative record of the
published image digest.
