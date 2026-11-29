#!/usr/bin/env bash
set -euo pipefail
script_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
project_dir="$(CDPATH= cd -- "${script_dir}/.." && pwd)"
output_dir="$(mktemp -d "${TMPDIR:-/tmp}/deg-analysis-smoke.XXXXXX")"
docker run --rm --platform linux/amd64 --user "$(id -u):$(id -g)" --mount "type=bind,src=${project_dir}/test_data,dst=/data,readonly" --mount "type=bind,src=${output_dir},dst=/output" "${1:-differential-expression-analysis:local}" --counts /data/counts.tsv --metadata /data/metadata.tsv --gene_names_column GeneName --sample_names_column Sample --contrast_variable_columns Group --contrasts B-A --write_normalization_diagnostics false --output_dir /output
for file in DEG_Analysis.csv Sample_Metadata.csv run_summary.txt; do test -s "${output_dir}/${file}" || exit 1; done
for file in tables/DEG_Analysis.csv tables/Sample_Metadata.csv logs/run_summary.txt logs/sessionInfo.txt RUN_METADATA.md run_manifest.json; do test -s "${output_dir}/${file}" || exit 1; done
# Fractional RSEM expected_count values are supported raw count-scale input.
rsem_output_dir="$(mktemp -d "${TMPDIR:-/tmp}/deg-analysis-rsem-smoke.XXXXXX")"
docker run --rm --platform linux/amd64 --user "$(id -u):$(id -g)" --mount "type=bind,src=${project_dir}/test_data,dst=/data,readonly" --mount "type=bind,src=${rsem_output_dir},dst=/output" "${1:-differential-expression-analysis:local}" --counts /data/rsem_expected_counts.tsv --metadata /data/metadata.tsv --gene_names_column GeneName --sample_names_column Sample --contrast_variable_columns Group --contrasts B-A --write_normalization_diagnostics false --output_dir /output
test -s "${rsem_output_dir}/tables/DEG_Analysis.csv" || exit 1
# The standalone contract deliberately excludes continuous-expression modes.
if docker run --rm --platform linux/amd64 --user "$(id -u):$(id -g)" --mount "type=bind,src=${project_dir}/test_data,dst=/data,readonly" "${1:-differential-expression-analysis:local}" --counts /data/counts.tsv --metadata /data/metadata.tsv --analysis_mode harmony_mean_expression; then
  printf '%s\n' 'Continuous-expression mode unexpectedly passed the raw-count application preflight.' >&2
  exit 1
fi
# Whole-dataset normalization (OMIX DEG 1.1.0): paired tumour/normal on a subset of
# samples. Released factors and whole-matrix normalization must give identical
# statistics, and both must differ from normalizing the compared subset alone.
run_paired() {
  local out="$1"; shift
  docker run --rm --platform linux/amd64 --user "$(id -u):$(id -g)" --mount "type=bind,src=${project_dir}/test_data,dst=/data,readonly" --mount "type=bind,src=${out},dst=/output" "${1}" --counts /data/paired_counts.tsv --metadata /data/paired_metadata_subset.tsv --gene_names_column GeneName --sample_names_column Sample --contrast_variable_columns Group --contrasts Tumor-Normal --donor_variable_column Donor --paired_design blocked --write_normalization_diagnostics false --remove_donor_effect_for_downstream false --output_dir /output "${@:2}"
}
image="${1:-differential-expression-analysis:local}"
factors_dir="$(mktemp -d "${TMPDIR:-/tmp}/deg-factors.XXXXXX")"
whole_dir="$(mktemp -d "${TMPDIR:-/tmp}/deg-whole.XXXXXX")"
subset_dir="$(mktemp -d "${TMPDIR:-/tmp}/deg-subset.XXXXXX")"
run_paired "${factors_dir}" "${image}" --normalization_factors /data/paired_tmm_normalization_factors.tsv
run_paired "${whole_dir}" "${image}" --normalization_scope supplied_matrix --low_count_filter none
run_paired "${subset_dir}" "${image}" --filter_low_expression false
grep -q 'normalization factor source: supplied' "${factors_dir}/logs/run_summary.txt"
grep -q 'normalization factor source: computed_on_supplied_matrix' "${whole_dir}/logs/run_summary.txt"
grep -q 'paired design: blocked' "${factors_dir}/logs/run_summary.txt"
docker run --rm --platform linux/amd64 --user "$(id -u):$(id -g)" --entrypoint Rscript \
  --mount "type=bind,src=${factors_dir},dst=/a,readonly" --mount "type=bind,src=${whole_dir},dst=/b,readonly" --mount "type=bind,src=${subset_dir},dst=/c,readonly" \
  "${image}" --vanilla -e 'a <- read.csv("/a/DEG_Analysis.csv"); b <- read.csv("/b/DEG_Analysis.csv"); c <- read.csv("/c/DEG_Analysis.csv"); k <- "Tumor.Normal_tstat"; stopifnot(isTRUE(all.equal(a[[k]], b[[k]], tolerance = 1e-10)), !isTRUE(all.equal(a[[k]], c[[k]], tolerance = 1e-6)))'
# A numeric covariate and the declared low-count filter run end to end.
covariate_dir="$(mktemp -d "${TMPDIR:-/tmp}/deg-covariate.XXXXXX")"
run_paired "${covariate_dir}" "${image}" --normalization_scope supplied_matrix --low_count_filter cpm --whole_matrix_cpm_threshold 0.1 --whole_matrix_min_samples 3 --covariate_columns TIN --numeric_covariate_columns TIN
grep -q 'numeric covariates: TIN' "${covariate_dir}/logs/run_summary.txt"
# Requesting filterByExpr together with released factors is rejected.
if run_paired "$(mktemp -d "${TMPDIR:-/tmp}/deg-reject.XXXXXX")" "${image}" --normalization_factors /data/paired_tmm_normalization_factors.tsv --filter_low_expression true; then
  printf '%s\n' 'filter_low_expression true with released factors unexpectedly passed.' >&2
  exit 1
fi
printf 'DEG container smoke test passed: %s\n' "${output_dir}"
