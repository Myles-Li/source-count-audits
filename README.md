# Counting sources from noisy links and exact pair audits

A search tool finds six accounts. Did three sources each get quoted twice, or did one get quoted three times alongside three other sources? Both give exactly three pairs with a common source. A system that can check the original records might want to know how many checks it needs before relying on a source count.

This project studies that question for bounded groups and an observed noisy graph. Existing work covers sampled component counts, candidate-link verification, noisy motif corrections and detection of planted matchings. Our main result gives a rate for **all adaptive pair-audit policies estimating the count**, together with a procedure that chooses centers in advance. [Paper](paper.pdf) · [Editable source](paper.typ) · [Lean scope](proof/README.md) · [Experiments](study/README.md)

## Main findings

Let n be the record count, K the number of groups, a the fixed known probability of a positive signal for a true pair, and b the false-positive probability. Assume independent binary signals given the partition, a fixed cap B ≥ 3, and b comparable to n^(−α), 0 < α < 1. Audit answers are exact.

| Information about b | Consistent estimation of K/n without audits |
|---|---|
| Known to o(1/n) | α > 1/3 |
| Any value between two distinct positive multiples of n^(−α) | α > 1/2 |

On the other side, **including equality**, consistency requires and is achieved by m/(nb) tending to infinity. Theorems 1 and 2 give interval refinements and the matching order nb log(1/δ)/ε² for additive error εn and failure probability δ in a moderate accuracy range. The lower bound permits worst-case expected cost. The upper bound respects a hard cap. The proof combines a second moment for mixed pairs and triples with control of the conditional law after every possible history.

* **High precision changes the problem.** For exact counting at fixed small failure probability, order n² checks are needed with missed links and order n²b with perfect sensitivity. See Theorem 3 and Appendix A for very small failure probabilities. A constant-factor transition band in precision remains open.
* **Calibration matters.** Group-dependent correlated misses or a fixed-width unknown sensitivity interval can increase the moderate-precision rate to order n log(1/δ)/ε². See Sections 11–12 and Appendix B for assumptions.
* **The target is provenance.** Matched sources can tell us different things. Distinct sources may share biases. On six-sentence bags constructed from held-out abstracts, two decision-directed checks often helped relative to cosine ranking. Uncertainty sampling was competitive. On ten annotated claims with multiple abstracts the simple stance model got six right even with full IDs, the same result as without them. No answer-quality improvement is established.

If reliable source IDs can be kept, use them. The model addresses situations in which they are missing and pairwise investigation is possible.

## Reproduce

Version 1.0. Python 3.13.7 was used. In an unpacked copy run the following from the top directory. The first two commands require only the standard library.

```sh
python -B audit.py
python -B verify.py
```

The example prints a half and three paid queries, followed by a half. Verification checks the SHA-256 manifest and reruns exact finite tests. The manifest covers distributed files other than itself. Preserve line endings for hash checks. [check.py](check.py) enumerates all five-record truth partitions and all 1,024 observation graphs, compares the general estimator with a bitset implementation, checks hard-cap aborts and answer reuse, enumerates mixed overlaps, and reconstructs residual posterior weights from original likelihoods.

[Audit functions](audit.py) expect a symmetric binary zero-diagonal list of lists. The oracle receives two zero-based indices and returns a Boolean. All estimators return fractions of n. Pass rational inputs from fractions.Fraction for exact small checks. For unknown b the final square root is floating point. No numerical certification is provided for arbitrary floating-point input.

* `anchors(X, oracle, a, t, m, rng)` returns the normalized estimate and number paid. The result is `(None, 0)` if preflight fails. Supply 1 ≤ t ≤ n and an instance of random.Random. Optional pi is indexed from zero with pi[0] = 1. The all_edges option queries full rows regardless of signal.
* `passive(X, a, B, b)` enumerates cliques up to B. Omit b for Section 5. A high empirical mean triggers a default of 1. `passive_three` uses integer triangle, wedge and edge counts for B = 3. Its time includes constructing bitsets and scanning all pairs. Outputs can lie outside the parameter range. Clipping to [1/B,1] cannot increase absolute error.
* [Lean verification](proof/README.md) is separate from the Python checks. [Data replay](study/README.md) is optional and requires the external archives. No datasets are bundled.
* Build the English manuscript with the Typst Python package 0.15.2 and Libertinus Serif available. The recorded compiler identifies itself as Typst 0.15.1. Font and PDF backend differences may affect bytes. Use an alternate filename to preserve the manifest.

```sh
python -c "import typst; typst.compile('paper.typ', output='rebuilt.pdf', timestamp=1797724800)"
```

## Attribution and licenses

Research and original code developed with OpenAI Codex. See Section 16 for mathematical dependencies and the bibliography for original contributions. The paper has no author line and has not received external peer review.

* Original Python, Lean and build configuration files (including the study scripts) are under the [MIT license](LICENSE-MIT). Keep the copyright and permission notices with substantial copies.
* The original paper, its Typst source, tables, README files and original written explanations are under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Cite *Counting sources from noisy links and exact pair audits*, version 1.0, with the source link where obtained and the license. Indicate changes.
* Reference outputs are supplied for verification. No exclusive rights are asserted over facts or numbers. Third-party tools, library output, fonts, data, names and referenced works remain under their own terms. No third-party archive, external source code or model weights are licensed here. See [source notices](study/README.md). The manifest supplies integrity information only.
