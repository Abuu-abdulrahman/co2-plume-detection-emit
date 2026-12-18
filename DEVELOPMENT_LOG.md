# Development log

Each row is one cycle of the methodology: a build (stage 2), a test (stage 3), or a review (stage 4), with the change it caused.

| # | Stage | Change | Evidence | Finding | Revision |
|---|---|---|---|---|---|
| 1 | 2 Build | CIBR on reflectance, one- and two-band continua | Injection slope 1.00 | Recovers injected absorption | None |
| 2 | 3 Test | Crop and threshold sensitivity on the CIBR result | Centroid agreement 0.88 km at ±0.05°, lost at ±0.10° | Earlier agreement was an artefact of the crop | Reported as unstable; 0.88 km agreement withdrawn |
| 3 | 2 Build | Radiance ratio over a background spectrum | Contrast +0.068; true-colour image | Mostly aerosol brightness | Brightness check added; excess reported as +0.022 |
| 4 | 3 Test | Matched filter v1 on real data | Peak 50.56 at dark pixels | Dark-pixel artefact | Reflectance floor added |
| 5 | 3 Test | Sign check of the matched filter | Sign error identified | Scores inverted | Corrected; earlier results excluded |
| 6 | 3 Test | Brightness-only synthetic case (Test 5) | Score −7.39 with no absorption | Filter responds to brightness | Per-pixel brightness normalisation; all 5 tests pass |
| 7 | 2 Build | Physical CO₂ target from HITRAN | Band depth 1.7 × 10⁻³; peak optical depth 0.014 against a hand estimate of 0.015 | Wavenumber range, HAPI API, and units errors found and fixed | Target replaces the empirical one |
| 8 | 3 Test | Calibration by injection (CO₂) | Linear above about 100,000 ppm·m; 10,000 and 30,000 both recovered as about 32,000 | Lower range unreliable | Range stated; no lower limit quoted |
| 9 | 4 Review | Reflectance history and scene results | `--retrieve_co2` in both scenes | CO₂ absorption removed by the product | Requirement revised (see REQUIREMENTS.md) |
| 10 | 2 Build | Methane target and calibration | Recovery within 8% | Linear over 300–10,000 ppm·m | Methane added as a second gas |
| 11 | 3 Test | Methane controls at ±0.3° crop | Plume above 3 of 5 controls; values differed from the ±0.1° run | Result changed with crop size | ±0.3° run excluded; standard ±0.1° crop reinstated |
| 12 | 3 Test | Methane controls at 0.09° and 0.20°, standard crop | Plume above 6 of 8 at 0.09°; above 3 of 5 at 0.20° | No separation from the positive background | Methane reported as calibrated, no detection claimed |