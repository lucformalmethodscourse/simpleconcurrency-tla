# TLA+ Simple Concurrency Example

[![Syntax-check models](https://github.com/lucformalmethodscourse/simpleconcurrency-tla/actions/workflows/main.yml/badge.svg)](https://github.com/lucformalmethodscourse/simpleconcurrency-tla/actions/workflows/main.yml)

This example models a very basic system where N threads concurrently attempt to increment a shared variable.

## Command-line usage

Install Java, Make, and curl. The Makefile downloads `tla2tools.jar` into
`.tools/` on first use; no editor is required. The default release tag is
`v1.8.0`. Override `TLA_VERSION` or `TLA_JAR_URL` to select another download,
or set `TLA2TOOLS_JAR` to use an existing JAR instead. Changing the version or
URL does not replace an already cached JAR: remove it first to download again.

```sh
make help
make list-models                   # list available MODEL values
make setup                         # optional: download ahead of time
make doctor                        # check Java and the selected JAR
make syntax                        # SANY checks all modules
make translate                     # translate PlusCal into .build/
make check MODEL=Concurrent
make check MODEL=ConcurrentMultiple WORKERS=4
make check MODEL=ConcurrentMultiplePluscal
make check MODEL=Concurrent CONFIG=Concurrent.cfg DEADLOCK=on
make check-all
make pdf MODEL=Concurrent          # .build/pdf/Concurrent.pdf
make pdf-all                       # typeset all three modules
make clean                         # remove .build/, not .tools/ or states/
```

For example, use an existing JAR with
`make syntax TLA2TOOLS_JAR='/path with spaces/tla2tools.jar'` or export
`TLA2TOOLS_JAR` in your shell. An explicitly selected missing JAR is an error;
it is never downloaded to that path.

PDF generation additionally requires a TeX distribution with `pdflatex` and the
packages used by TLATeX. Set `PDFLATEX` to select a different executable.
`pdf` typesets the selected source module (including the PlusCal algorithm,
without generating its TLA+ translation); `pdf-all` typesets every module.
PDFs and intermediate files are written under `.build/pdf/` and removed by
`make clean`.

`check` uses the selected module's `.cfg` by default. PlusCal translation is
performed on a copy, so the source and configuration remain unchanged. TLC
output and state files are kept under `.build/` where possible. Deadlock
checking is disabled by default to match the editor settings; use `DEADLOCK=on`
to enable it. Additional TLC options can be passed with `TLC_FLAGS`.

The configurations are experiments: a TLC counterexample may be intentional.
`check` returns a failure in that case, and `check-all` runs every model before
returning failure if any check fails. Larger model parameters can make checks
expensive. The default `v1.8.0` release is a rolling pre-release, not an
immutable dependency; use a separately managed JAR if reproducibility matters.

## References

- Section 3 in the instructor's [book chapter on concurrency](https://arxiv.org/abs/1705.02899)
- Sections 6.1-6.3 in the [programming languages lecture notes](https://lucproglangcourse.github.io/concurrency.html)
- [Excercises 23 and 24](homes.cs.aau.dk/~kgl/esv04/exercises/#Exercise_23) from the Aarhus systems validation course
