# OncoChat Adapter Contract

Validate request fields against `schemas/application_interface.yml`, materialize
only the selected raw-count and metadata artifacts under `/data`, and invoke a
released image by digest. Do not pass database credentials, host paths, MOO
objects, continuous-expression matrices, or arbitrary shell arguments into the
container.

For `--counts`, supply finite, non-negative count-scale values. Observed
integer counts and fractional RSEM `expected_count` values are supported; do
not submit TPM, FPKM, CPM, log-transformed, or other normalized values.

For an IODC raw-count release, stage the release's count matrix unchanged
together with its TMM normalization factor file and pass
`--normalization_factors`; never let the application recompute factors on the
selected samples. Always pass an explicit `--contrasts`; the application has no
default contrast. Pairing uses `--donor_variable_column` with
`--paired_design blocked`; numeric covariates are declared with
`--numeric_covariate_columns`.

Require `input_type=table` and `analysis_mode=raw_counts` (the application
defaults already resolve to those values). Consume `run_manifest.json` only
after a zero exit status and verify its `application_interface` value is
`raw-count-table-v2` (application interface 2: no default contrast; whole-dataset
normalization options). The flat canonical files are retained for
interoperability; downstream application code should use the adapter-owned
`tables/`, `figures/`, and `logs/` paths. Publication, database mapping, and
clinical-use decisions remain separate release gates.
