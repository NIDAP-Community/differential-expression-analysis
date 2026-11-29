# Differential Expression Analysis

A containerized R application for differential expression from a tabular
raw-count matrix and matching sample metadata. It runs from the command line,
in Docker, or on HPC with explicit input tables and a writable output
directory.

The application intentionally supports only raw count-scale values: observed integer counts and fractional RSEM `expected_count` values are accepted. The canonical OMIX module also has MOO and continuous-expression modes, but those are not part of this portable application contract.

## Validated published image

```text
ghcr.io/nidap-community/differential-expression-analysis@sha256:c8c1d629a23915a4c1f87ff5007418d059d5f88a4bb73e09ebb80a603c198d41
```

This `v1.0.1` GHCR image was built for `linux/amd64` from source commit
`ac46755b356c66b5d635a6e4913e9ae6354a4421` and contains the donor-correlation
fix. Use the digest for reproducible deployment; `latest` is not a deployment
identity. A Git tag and GitHub Release for `v1.0.1` remain pending. See
[image provenance](docs/releases/v1.0.1-image.md).

## Quick start

Build a local AMD64 image:

```bash
container/build_docker.sh differential-expression-analysis:local
```

Run it with read-only input and a writable output directory:

```bash
docker run --rm --platform linux/amd64 \
  -v /path/to/input:/data:ro \
  -v /path/to/output:/output \
  differential-expression-analysis:local \
  --counts /data/counts.tsv \
  --metadata /data/metadata.tsv \
  --gene_names_column GeneName \
  --sample_names_column Sample \
  --contrast_variable_columns Group \
  --contrasts B-A \
  --output_dir /output
```

`B-A` means the reported log fold change is the group `B` estimate minus group `A`.
`--contrasts` has no default: when it is omitted, a comparison is inferred only
when exactly two groups each have at least two selected samples, otherwise the
run stops and asks for an explicit contrast.

The same command can use the approved image digest in place of the local tag.
For convenience, `container/run_docker.sh <image> <data_dir> <output_dir> ...`
creates the same `/data` and `/output` mounts.

## Input contract

`--counts` is a CSV, TSV, or TXT table with genes in rows, a gene-identifier column, and one column per sample. Values must be finite, non-negative count-scale values: observed integer counts and fractional RSEM `expected_count` values are accepted. Do not supply TPM, FPKM, CPM, normalized, log-transformed, Harmony-corrected, or SCTransform values.

```text
GeneName  A1  A2  B1  B2
Gene1     80  82 160 158
Gene2     90  88 170 168
```

`--metadata` is a CSV, TSV, or TXT table with one row per sample. Values in `--sample_names_column` must match count-table sample columns.

```text
Sample  Group  Batch
A1      A      1
A2      A      1
B1      B      2
B2      B      2
```

## Parameters

| Parameter | Default | Purpose |
| --- | --- | --- |
| `--counts` | required | Tabular gene-by-sample raw count-scale values, including RSEM `expected_count`. |
| `--metadata` | required | Matching sample metadata. |
| `--gene_names_column` | `GeneName` | Gene-identifier column in counts. |
| `--sample_names_column` | `Sample` | Sample-ID column in metadata. |
| `--contrast_variable_columns` | `Group` | Metadata column defining comparison groups. |
| `--contrasts` | blank | Comma-separated numerator-minus-denominator contrasts; inferred only for two replicated groups. |
| `--covariate_columns` | empty | Optional fixed-effect metadata columns. |
| `--batch_effect_columns` | `auto` | Uses `Batch` when present; otherwise no batch term. |
| `--donor_variable_column` | empty | Optional donor column for true repeated measures. |
| `--paired_design` | `duplicate_correlation` | `blocked` adds the donor as a fixed effect (classical paired design). |
| `--numeric_covariate_columns` | empty | Covariates (also in `--covariate_columns`) modelled as centred, scaled numbers. |
| `--normalization_scope` | `selected_samples` | `supplied_matrix` normalizes every sample column of `--counts` before selecting the compared samples. |
| `--low_count_filter` | `cpm` | `supplied_matrix` only: `cpm` filters unfiltered counts; `none` keeps every gene (counts already filtered). |
| `--whole_matrix_cpm_threshold` | `0.1` | `cpm` filter: CPM above this value… |
| `--whole_matrix_min_samples` | `3` | …in at least this many samples of the whole matrix. |
| `--normalization_factors` | empty | Released library sizes and TMM factors, applied instead of recomputing. |
| `--filter_low_expression` | `auto` | edgeR `filterByExpr` on the compared samples; off in the two whole-dataset modes. |
| `--write_normalization_diagnostics` | `auto` | Write raw-count normalization and voom diagnostic plots. |
| `--output_dir` | `results` | Writable result directory. |

`--input_type` is fixed to `table` and `--analysis_mode` is fixed to
`raw_counts`. The application rejects MOO, pseudobulk-manifest, and
continuous-expression inputs so its behavior is reproducible across supported
execution environments.

## Normalizing the whole dataset

By default, genes are filtered and TMM factors computed on the compared samples
only, so the normalization depends on which samples a comparison uses. To keep
one normalization for every comparison drawn from a count table:

| Your counts | Use |
| --- | --- |
| Unfiltered whole dataset | `--normalization_scope supplied_matrix --low_count_filter cpm` (optionally `--whole_matrix_cpm_threshold`, `--whole_matrix_min_samples`) |
| Whole dataset already filtered for low counts | `--normalization_scope supplied_matrix --low_count_filter none` |
| A released matrix with its normalization factor file | `--normalization_factors /data/<factors>.tsv` |

voom precision weights, the linear model and empirical Bayes are still computed
for the compared samples and design. Example, paired tumour versus normal from a
released matrix:

```bash
docker run --rm --mount type=bind,src="$PWD/data",dst=/data,readonly \
  --mount type=bind,src="$PWD/results",dst=/output \
  differential-expression-analysis:local \
  --counts /data/counts.tsv --metadata /data/metadata.tsv \
  --gene_names_column Gene --sample_names_column Sample \
  --contrast_variable_columns Group --contrasts Tumor-Normal \
  --normalization_factors /data/tmm_normalization_factors.tsv \
  --donor_variable_column Donor --paired_design blocked \
  --output_dir /output
```

## Outputs

The canonical OMIX files remain at the output root for command-line
compatibility. The tool also creates stable result paths for downstream review.

| Stable path | Contents |
| --- | --- |
| `tables/DEG_Analysis.csv` | Differential-expression statistics and modeled expression values. |
| `tables/Sample_Metadata.csv` | Metadata for modeled samples. |
| `logs/run_summary.txt` | Model, normalization, and variance-model provenance. |
| `logs/sessionInfo.txt` | R session information for the completed container run. |
| `figures/` | Normalization and voom diagnostics, when requested. |
| `run_manifest.json` | Machine-readable status, arguments, and artifact paths. |
| `RUN_METADATA.md` | Human-readable run handoff. |

Raw p-values and multiple-testing-adjusted values are retained in the differential-expression table. This application is for exploratory research, not clinical decision support.

## Validation

```bash
container/build_docker.sh differential-expression-analysis:local
container/smoke_test.sh differential-expression-analysis:local
container/parity_test.sh differential-expression-analysis:local
```

The parity test confirms that the application adapter does not change canonical differential-expression tables or modeled metadata.

## Container and HPC use

The published image targets `linux/amd64` and can be pulled into Apptainer or Singularity:

```bash
apptainer pull differential-expression-analysis.sif \
  docker://ghcr.io/nidap-community/differential-expression-analysis:VERSION
```

Bind input to `/data` and results to `/output` exactly as in the Docker example.
`container/run_apptainer.sh` supplies the equivalent launch contract once the
OCI image has been converted to `.sif`. See
[docs/container_contract.md](docs/container_contract.md) for the complete
filesystem, process, and provenance contract.

## Provenance

Canonical OMIX science is intentionally preserved byte-for-byte in `R/OMIX_DEG_Analysis.R` and `scripts/run_deg_analysis.R`. The standalone adapter is limited to input validation, execution, and stable artifact handoff; it does not alter model settings or calculated values. See [docs/architecture.md](docs/architecture.md).
