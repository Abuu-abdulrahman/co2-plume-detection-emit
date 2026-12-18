# Requirements and acceptance criteria

Each requirement has a criterion that can fail. Stage 1 of the development methodology sets the criteria; stage 3 checks them with `run_acceptance`.

| ID | Requirement | Acceptance criterion | Checked by | Status |
|---|---|---|---|---|
| R1 | CIBR band depth recovers a known absorption | Exact recovery on synthetic spectra (error < 1e-10) | `tests/test_cibr.m` | Pass |
| R2 | Matched filter separates planted absorption, gives no signal from brightness alone, and has a target confined to the window | Separation > 0.5; brightness-only mean < 0.5; target zero outside window | `tests/test_matched_filter.m` | Pass (5 tests) |
| R3 | Radiance-ratio result is reproducible | Contrast 0.0685 ± 0.0005, scene 2704 | `results/metrics.csv` | Pass |
| R4 | Radiance-ratio plume exceeds all eight controls | 8 of 8 | `results/metrics.csv` | Pass (brightness confound noted) |
| R5 | Radiance method recovers injected absorption linearly | Slope in [0.90, 1.10] | `results/metrics.csv` | Pass (0.94) |
| R6 | Reflectance method recovers injected absorption linearly | Slope in [0.90, 1.10] | `results/metrics.csv` | Pass (1.00) |
| R7 | Physical CO₂ target matches the HITRAN calculation | Maximum window band depth in [1.6, 1.8] × 10⁻³ per 1000 ppm·m | `src/co2_target_physical.csv` | Pass (1.69 × 10⁻³) |
| R8 | Matched filter is stable across k-means seeds | Range < 0.01 across seeds 1–5, in units of 1000 ppm·m | `results/mf_stability.csv` | Pass |
| R9 | CO₂ matched filter recovers columns above 100,000 ppm·m | Recovery within 10% | `calibrate_mf` (manual) | Pass (within 4%) |
| R10 | CH₄ matched filter recovers 1,000–10,000 ppm·m | Recovery within 10% | `calibrate_ch4` (manual) | Pass (within 8%) |

## Revision history

**Revision 1 (stage 1 → stage 4).** Original requirement: detect the CO₂ plume in scene 2704 with our method. Revised after two findings. The reflectance file's history records `--retrieve_co2` for both scenes, so the product's CO₂ absorption is removed before distribution. And the calibration shows the CO₂ filter is reliable only above about 100,000 ppm·m, well above the plume's column. The revised requirement is to calibrate the method, state its valid range, and report the null with its cause (R9).

**Revision 2 (stage 1 → stage 4).** Original requirement: the methane filter identifies the plume against its controls. Revised after the controls at 0.09° and 0.20° showed the plume does not stand out from a positive background (R4 and the methane result). The revised requirement is to calibrate the methane filter (R10) and report the controls, without a detection claim.

**Units.** The `mf_*` values in `metrics.csv` and `mf_stability.csv` are in units of 1000 ppm·m. R8 is therefore checked as a range of 0.01 in those units, which is 10 ppm·m.