# Partial Lean verification

Lean 4.33.1, mathlib commit `0df444a360eaa60ab8c11dca51a86af692955474`. The root Lake project pins both. In a clean copy with Lean managed by elan, run from the repository root.

```sh
lake update
lake exe cache get
lake env lean -j2 proof/Anchor.lean
lake env lean -j2 proof/Audit.lean
lake env lean -j2 proof/Moments.lean
```

Alternatively, in a shell with that exact Lean and the built mathlib and its dependencies on LEAN_PATH, run each file directly, for example `lean -j2 --stdin < proof/Audit.lean`. The latter method was used with a pre-existing cache. [Transcript](checked.txt) includes the compiler and mathlib versions, file digests, wall times from one run and the transitive axiom lists. The checked exports use only propext, Classical.choice and Quot.sound. No external checker or fresh dependency download is implied.

| Paper | Declarations and exact scope |
|---|---|
| Section 3 | [Anchor.lean](Anchor.lean) defines a binary expectation recursion over the reals. Evidence.explicit_correction proves the reciprocal-size expectation for all natural numbers of possible neighbors and nonzero sensitivity. The interpretation uses independent Bernoulli trials. |
| Section 6 | [Moments.lean](Moments.lean) checks the one-step depletion inequality, likelihood factor ratio and exponential cancellation. SourceMoments.mixed bounds the log expression from two component recurrences and positivity. The embedding enumeration yielding those recurrences is a paper argument. |
| Sections 5 and 12 | SourceMoments.centered and same_visible check the centering algebra and the equal visible intensities with separated source densities. |
| Section 8 | [Audit.lean](Audit.lean) constructs a Gas by summing over independent sets in a finite symmetric loopless conflict graph with positive weights. SourceAudit.packing includes the proof of deletion and partition-function positivity. SourceAudit.stable works for every residual subset given cap domination, log weight distance at most d and neighbor cap sum at most one half. |
| Section 9 | kl_bound and adaptive give a one-test divergence bound and a variational bound on finite testing trees. Test.stop allows a randomized final decision. Batch.pay creates credit W for testing candidate sites and Batch.step spends each site cap. A positive answer clears the unused credit. charge converts a batch tree to a binary tree of expected total cap at most initial credit plus W times the first law's expected paid cost. |
| Section 9, common graph measure | SourceAudit.common takes an arbitrary finite weighted family of such experiments and batch trees, with common mass at least 1/2, nonnegative weights, both weighted errors at most r in (0,1/4], and weighted expected cost at most budget. It proves log(1/r)/4 − 1 ≤ 4d²W · budget. The single-tree batch_lower uses the sharper log(1/r)/2 − log 2. |

The model-specific identification of a pair policy with a batch tree, weight caps, concentration, construction of the common measure, uniform error-to-test reduction and asymptotic rate statements are outside these declarations. The passive variance estimates, high-precision posterior anti-concentration, extreme-confidence transfer and empirical claims are also outside Lean. This is a formal proof of several steps used in the manuscript, including the conditional adaptive lower bound, with no claim of end-to-end verification.
