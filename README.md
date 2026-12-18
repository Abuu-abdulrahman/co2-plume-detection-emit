# CO₂ plume detection with EMIT hyperspectral data

A CO₂ detection algorithm for NASA's EMIT imaging spectrometer, with geospatial visualization. The algorithm uses a physical CO₂ absorption signature from the HITRAN line list, a clustered matched filter, and band-depth detectors. It is applied to two industrial plume scenes: plume 2704 (Mailiao industrial area, Taiwan, 31 May 2025) and plume 2513 (Shanxi, China, 27 July 2025).

## Result in brief

The NASA EMIT CO₂ plume product detects the plume in scene 2704, and this study uses it as the reference. The algorithm developed here does not detect that plume. The matched filter gives a column of 2,183 ppm·m over the plume against 2,158 ppm·m over the controls. It is calibrated only above about 100,000 ppm·m, so it cannot resolve a column of this size. The result is a null for this method at this column, not evidence that the plume is absent. The matched filter was applied to scene 2704 only; band-depth methods were applied to both scenes.

- **CO₂ matched filter (physical target):** plume mean 2,183 ppm·m against controls 2,158 ppm·m, a difference of 25 ppm·m against a control spread of 8,449 ppm·m. Calibrated above about 100,000 ppm·m.
- **CO₂ calibration:** injected columns are recovered within 4% above about 100,000 ppm·m, and to 0.01% at 300,000 ppm·m. Below that range recovery is unreliable, so no lower detection limit is quoted.
- **Methane matched filter (physical target):** calibrated linearly from 300 to 10,000 ppm·m, recovering injected columns within 5–8%. On the Taiwan plume it gives 905 ppm·m against NASA's methane column of 1,691 ppm·m over the same pixels. The plume exceeds six of eight controls at 0.09°, but the difference is within the control spread, and at 0.20° it does not exceed the controls. No methane detection is claimed.
- **Reflectance product:** contains no CO₂ column at NASA's level. EMIT's built-in CO₂ retrieval (`--retrieve_co2`, recorded for both scenes) removes the absorption before the product is written. The method therefore cannot detect CO₂ in this product. Its calibration on injected absorption shows the method works on absorption that is present.
- **Band depth (CIBR):** a weak, threshold-dependent offset over the plume (+0.014 against controls) in scene 2704, and no reliable offset in scene 2513.
- **Radiance band depth:** a contrast of +0.0685, mostly from aerosol and smoke visible in true-colour imagery. After a two-band continuum, the excess is +0.022.

Full-scene NASA columns (for visualization only): CO₂ 311,139 ppm·m (Taiwan, full mask) and 52,371 ppm·m (Shanxi, full mask); methane 1,716 ppm·m (Taiwan, full mask).

## Development methodology

The project follows a four-stage cycle. Each stage leaves an artefact in the repository.

| Stage | What it means here | Artefact |
|---|---|---|
| 01 Define the requirements | Physical parameters (1000 ppm·m, 1 atm, 296 K), calibrated range (above 100,000 ppm·m), acceptance criteria | `REQUIREMENTS.md` |
| 02 Build the model | One component at a time, earlier versions kept | `src/`, `make_co2_target.py`, `make_ch4_target.py` |
| 03 Run the tests | Unit tests, real-data regression, calibration by injection, seed stability | `tests/`, `run_acceptance.m`, `results/` |
| 04 Review and revise | Failures logged with the change they caused; requirements revised when the evidence changes | `DEVELOPMENT_LOG.md`, revision history in `REQUIREMENTS.md` |

When a test fails, the cycle returns to stage 2 for a fix. If the failure shows the requirement was wrong, it returns to stage 1. Two examples are in the log. The brightness-only test forced a normalisation step (stage 2). The finding that the reflectance product removes CO₂ absorption revised the CO₂ requirement (stage 1).

**Check the requirements**

```matlab
cd('C:\Users\User\Downloads\co2-plume-detection-emit')
run_acceptance
```

This runs the unit tests, checks the verified results against `REQUIREMENTS.md`, and writes `results/acceptance.csv`. Requirements R9 and R10 are calibration checks, marked MANUAL, which you confirm by running `calibrate_mf` and `calibrate_ch4`.

## Repository layout

```
config.m                 all settings (paths, bands, thresholds, seed)
main.m                   runs the full analysis, writes results/metrics.csv
run_acceptance.m         stage 3: checks every requirement
REQUIREMENTS.md          requirements, acceptance criteria, revision history
DEVELOPMENT_LOG.md       each stage cycle: change, evidence, finding, revision
run_mf_stability.m       matched-filter seed and cluster sensitivity sweep
run_main_once.m          runs main.m in its own workspace (used by the sweep)
calibrate_mf.m           CO2 calibration by injected columns
calibrate_ch4.m          CH4 calibration by injected columns
ch4_controls.m           methane plume vs controls (0.09°)
ch4_controls_distance.m  methane plume vs controls at 0.09° and 0.20°
make_co2_target.py       CO2 signature from HITRAN (needs hitran-api)
make_ch4_target.py       CH4 signature from HITRAN
make_co2_map.m           matched-filter CO2 column beside the NASA column
make_gas_columns_map.m   NASA CO2 and CH4 columns on a world map
make_figures.m           report figures
src/
  cibr_depth.m           band depth (CIBR), one- or two-band continuum
  radiance_ratio.m       band depth after division by a background spectrum
  injection_test.m       recovery of known injected absorption
  co2_target.m           reads the CO2 signature, per 1000 ppm·m
  ch4_target.m           reads the CH4 signature, per 1 ppm·m
  co2_target_physical.csv  CO2 signature (generated by make_co2_target.py)
  ch4_target_physical.csv  CH4 signature (generated by make_ch4_target.py)
  matched_filter.m       clustered matched filter with brightness normalisation
tests/
  test_cibr.m            4 synthetic tests
  test_matched_filter.m  5 synthetic tests (including brightness-only case)
results/
  metrics.csv            every number quoted in the report
  mf_stability.csv       matched-filter sensitivity to seed and cluster count
  figures/               PNG figures used in the report
docs/
  report.docx            project report
```

## Requirements

- MATLAB R2020a or later. `geoaxes` needs R2019b or later; `readgeoraster` needs R2020a; `clim` in the figure code needs R2022a or later.
- Mapping Toolbox (map display, `readgeoraster`).
- Statistics and Machine Learning Toolbox (`kmeans`).
- Python 3 with `hitran-api` (`python -m pip install hitran-api`), needed only to rebuild the CO₂ and CH₄ signatures.
- Data are read with MATLAB's built-in `ncread`, which handles NetCDF-4 files.

## Data

The data files are large and are not included in this repository. Download them from NASA Earthdata Search (https://search.earthdata.nasa.gov, free account required) and place them in the folder set by `cfg.dataDir` in `config.m`.

| Product | Short name | Version | Granule | Use |
|---|---|---|---|---|
| EMIT L2A Surface Reflectance | EMITL2ARFL | 002 | EMIT_L2A_RFL_002_20250531T025218 | reflectance analysis, matched filter |
| EMIT L1B Radiance | EMITL1BRAD | 002 | EMIT_L1B_RAD_002_20250531T025218 | radiance ratio analysis |
| EMIT L2B CO₂ Plume Complexes, 60 m | EMITL2BCO2PLM | 002 | EMIT_L2B_CO2PLM_002_20250531T025218_002704 | plume mask and CO₂ reference |
| EMIT L2B CH₄ Enhancement | EMITL2BCH4ENH | 002 | EMIT_L2B_CH4ENH_002_20250531T025218_2515102_007 | methane reference |

Scene 2513 was processed with the reflectance product only (granule EMIT_L2A_RFL_002_20250727T054351), with its plume product EMIT_L2B_CO2PLM_002_20250727T054351_002513.

The CO₂ line data and the CH₄ line data come from HITRAN (https://hitran.org). The plume product's DOI is 10.5067/EMIT/EMITL2BCO2PLM.002.

## How to run

1. Edit `config.m` if your data folder differs from the default.
2. Run the tests (synthetic data, no downloads needed):

   ```matlab
   cd tests
   test_cibr
   test_matched_filter
   ```

   Expected: `all 4 tests passed` and `all 5 tests passed`.

3. Check every requirement:

   ```matlab
   run_acceptance
   ```

4. Run the full analysis:

   ```matlab
   main
   ```

   This prints a summary and writes `results/metrics.csv`. It takes a few minutes, mostly for the k-means step.

5. Calibrate the matched filters against injected columns:

   ```matlab
   calibrate_mf
   calibrate_ch4
   ```

6. Make the figures:

   ```matlab
   make_co2_map
   make_gas_columns_map
   ```

7. Optional: rebuild the signatures (only needed if the CSV files in `src/` are missing):

   ```
   python make_co2_target.py
   python make_ch4_target.py
   ```

8. Optional: matched-filter sensitivity to the random seed and cluster count:

   ```matlab
   run_mf_stability
   ```

   This runs `main` six times and restores `config.m` afterwards.

## Method notes

- **CO₂ and CH₄ signatures.** Absorption is computed directly from the HITRAN line lists for a 1000 ppm·m CO₂ column and a 1000 ppb·m CH₄ column (1 ppm·m), at 1 atm and 296 K, using Lorentzian line shapes and air broadening. Each is convolved to the EMIT bands with its Gaussian response. The CO₂ peak optical depth agrees with a hand estimate (0.014 against 0.015).
- **Matched filter.** Pixels are normalised by their own mean outside the absorption window, which removes broadband brightness. The filter works in log-reflectance space with a clustered background covariance (k-means, k = 4). Deviations are measured from the scene-wide background mean, so a cluster formed by the plume cannot remove its own signal. Scores are in units of 1000 ppm·m for CO₂ and 1 ppm·m for CH₄.
- **Band depth (CIBR).** The 2000–2080 nm window (11 good bands) is compared with a straight continuum between shoulders at about 1997 and 2086 nm, or between two-band means on each side.
- **Radiance ratio.** Each pixel's radiance spectrum is divided by the median spectrum of background pixels more than about 0.9 km from the plume mask, then the band-depth calculation is applied.
- **Calibration.** Known columns are injected into plume pixels with the Beer–Lambert form and recovered with the same filter as `main`.
- **Controls.** Eight copies of the plume mask, shifted 0.09° in each direction (and at 0.20° for methane), with plume pixels excluded. Controls with fewer than 1,000 valid pixels are excluded and reported.

## Known limitations

- The CO₂ signature assumes a uniformly mixed column at 1 atm and 296 K with air broadening. A real plume sits in warmer, denser air, so the calibration is approximate.
- The matched filter is calibrated only above about 100,000 ppm·m for CO₂, and the plume's column (about 2,000 ppm·m) lies below that range. The CO₂ filter cannot quantify this plume.
- The reflectance product has its CO₂ absorption removed by NASA's retrieval, so the CO₂ method cannot be tested on it for concentration.
- The methane filter is calibrated, but the plume does not separate from a positive background at either control distance in scene 2704.
- The plume's radiance contrast is dominated by aerosol and smoke, which the band-depth methods do not separate from absorption.
- One scene (2704) carries the matched-filter analysis. Scene 2513 was analysed with the reflectance product only.
- Terrain effects are not corrected. Scene 2513 is mountainous.
- Wind data are absent from the metadata, so plume transport cannot be tested.
- Measuring CO₂ concentration from this project's own processing requires the radiance with an atmospheric correction built by us. That is future work.

## Generative AI use

Claude (Anthropic) was used to draft MATLAB and Python code, debug errors, and structure the report. The author selected the scenes; verified every file's time, footprint, and band layout against NASA metadata; and checked every reported number against program output. The author made the scientific decisions, including:

- rejecting the first matched-filter version after finding a sign error;
- adding brightness normalisation after a synthetic test showed that brightness alone produced a spurious score;
- replacing the empirical target with a physical CO₂ signature, checked against a hand calculation;
- calibrating the filters and stating their valid ranges, rather than quoting detection limits they could not support;
- reporting the matched filters' results as nulls at these columns, not as evidence that the gases are absent.

AI suggestions that proved wrong were tested and corrected before use. These included an early claim that the reflectance product removes CO₂ by design, which was then confirmed from the file history; a wrong HAPI package name and a unit conversion error in the CO₂ signature; and an incorrect background distance in the code. The tests in `tests/` were written to fail on the defects they target, and the matched filter was not accepted until its synthetic tests passed.

## Citation

If you use this code, cite the EMIT data products listed above, the HITRAN database, and the DOI for the plume product.