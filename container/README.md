# Container contract

Build a local AMD64 image from the pinned OMIX R-statistics runtime:

```bash
container/build_docker.sh differential-expression-analysis:local
```

The container runs as an unprivileged `deg` user. Mount `/data` read-only and
`/output` writable. It accepts only a raw count-scale table and aligned
metadata: observed integer counts and fractional RSEM `expected_count` values
are supported, while TPM, FPKM, CPM, and transformed values are not. See the
repository README for the public parameters.

Validate a built image before publication:

```bash
container/smoke_test.sh differential-expression-analysis:local
container/parity_test.sh differential-expression-analysis:local
```

The smoke test checks the public entrypoint and stable result bundle. The
parity test confirms that the adapter preserves the canonical differential-
expression table and modeled metadata.

The approved `v1.0.0` application image is:

```text
ghcr.io/nidap-community/differential-expression-analysis@sha256:5899368a54f428c7e1b238b1b6998b1d0c4c61248129bb753efd22653a75bb1a
```

Use the digest for deployment. `run_docker.sh` and `run_apptainer.sh` provide
equivalent `/data` read-only and `/output` writable mounts for Docker and HPC
execution. The full contract is in [../docs/container_contract.md](../docs/container_contract.md).
