# Imported-source baseline

`source-sha256.txt` records SHA-256 digests of the immutable originals imported
before portability work began. It is provenance evidence, not a golden-file
test for the current runtime.

The portable derivatives under `libexec/radar-suite/` are expected to differ
from these hashes as packaging, path, configuration, and safety adaptations
are applied. Do not update the baseline to make current files match it. Any
future baseline change must identify a newly imported original and document
its source and review.
