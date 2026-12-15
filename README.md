# CO₂ plume detection with EMIT hyperspectral data

Detection and visualization of CO₂ plumes from NASA's EMIT imaging spectrometer, using band-depth and matched-filter methods in MATLAB. The analysis is applied to two industrial plume scenes: plume 2704 (Mailiao industrial area, Taiwan, 31 May 2025) and plume 2513 (Shanxi, China, 27 July 2025).

## Result in brief

No CO₂ detection is confirmed in either scene. The methods were verified on synthetic data before use, and the report describes the limits of what the data can show.

- **Method sensitivity:** injected absorption is recovered linearly. The detection limit in this scene is about 1% band depth.
- **Reflectance band depth (CIBR):** a weak, threshold-dependent offset over the plume (+0.014 against controls).
- **Radiance band depth:** a large contrast (+0.0685), mostly from aerosol brightness. True-colour imagery shows smoke leaving the industrial complex. After a two-band continuum, the excess is +0.022.
- **Matched filter (clustered):** no detection. Plume mean −0.212, control mean −0.131, and no plume pixels above 3 sd. The result is stable across k-means seeds and with the global filter.

The NASA plume product (EMIT L2B CO₂ Plume Complexes, V002) is used as the reference for location.

## Repository layout

```
config.m                 all settings (paths, bands, thresholds, seed)
main.m                   runs the full analysis, writes results/metrics.csv
run_mf_stability.m       matched-filter seed and cluster sensitivity sweep
run_main_once.m          runs main.m in its own workspace (used by the sweep)
src/
  cibr_depth.m           band depth (CIBR), one- or two-band continuum
  radiance_ratio.m       band depth after division by a background spectrum
  injection_test.m       recovery of known injected absorption
  co2_target.m           log-reflectance target for the 2 µm window
  matched_filter.m       clustered matched filter with brightness normalisation
tests/
  test_cibr.m            4 synthetic tests
  test_matched_filter.m  5 synthetic tests (including brightness-only case)
results/
  metrics.csv            every number quoted in the report
  mf_stability.csv       matched-filter sensitivity to seed and cluster count
docs/
  report.docx            project report
```

## Requirements

- MATLAB R2020a or later. `geoaxes` needs R2019b or later; `readgeoraster` needs R2020a; `clim` in the figure code needs R2022a or later.
- Mapping Toolbox (map display, `readgeoraster`).
- Statistics and Machine Learning Toolbox (`kmeans`).
- Data are read with MATLAB's built-in `ncread`, which handles NetCDF-4 files.

## Data

The data files are large and are not included in this repository. Download them from NASA Earthdata Search (https://search.earthdata.nasa.gov, free account required) and place them in the folder set by `cfg.dataDir` in `config.m`.

| Product | Short name | Version | Granule | Use |
|---|---|---|---|---|
| EMIT L2A Surface Reflectance | EMITL2ARFL | 002 | EMIT_L2A_RFL_002_20250531T025218 | reflectance analysis, matched filter |
| EMIT L1B Radiance | EMITL1BRAD | 002 | EMIT_L1B_RAD_002_20250531T025218 | radiance ratio analysis |
| EMIT L2B CO₂ Plume Complexes, 60 m | EMITL2BCO2PLM | 002 | EMIT_L2B_CO2PLM_002_20250531T025218_002704 | plume mask and reference |

Scene 2513 was processed with the reflectance product only (granule EMIT_L2A_RFL_002_20250727T054351). Its plume product is EMIT_L2B_CO2PLM_002_20250727T054351_002513.

The plume product's DOI is 10.5067/EMIT/EMITL2BCO2PLM.002.

## How to run

1. Edit `config.m` if your data folder differs from the default.
2. Run the tests (they use synthetic data and need no downloads):

   ```matlab
   cd tests
   test_cibr
   test_matched_filter
   ```

   Expected: `all 4 tests passed` and `all 5 tests passed`.

3. Run the full analysis:

   ```matlab
   main
   ```

   This prints a summary table and writes `results/metrics.csv`. It takes a few minutes, mostly for the k-means step.

4. Optional: test sensitivity of the matched filter to the random seed and cluster count:

   ```matlab
   run_mf_stability
   ```

   This runs `main` six times and restores `config.m` afterwards.

## Method notes

- **Band depth (CIBR).** The 2000–2080 nm absorption window (11 good bands) is compared with a straight continuum between shoulders at about 1997 and 2086 nm, or between two-band means on each side. Depth is one minus the observed mean over the window divided by the continuum mean.
- **Radiance ratio.** Each pixel's radiance spectrum is divided by the median spectrum of background pixels more than about 0.9 km from the plume mask, then the band-depth calculation is applied.
- **Matched filter.** Pixels are normalised by their own mean outside the absorption window, which removes broadband brightness. The filter works in log-reflectance space with a clustered background covariance (k-means, k = 4). Deviations are measured from the scene-wide background mean, so a cluster formed by the plume cannot remove its own signal.
- **Validation.** Known fractional absorption (0–5%) is injected into plume pixels and recovered with the same method. Controls are eight copies of the plume mask shifted by 0.09° in each direction.

## Known limitations

- One scene (2704) carries the main analysis. Scene 2513 was analysed with the reflectance product only.
- The plume's radiance contrast is dominated by aerosol and smoke, which the method does not separate from absorption.
- Terrain effects are not corrected. Scene 2513 is mountainous.
- Wind data are absent from the metadata, so plume transport cannot be tested.
- Results are relative band depths and are not calibrated to concentration or emission rate.
- One earlier post-fix matched-filter run disagrees with the repository version (plume mean −0.125 against −0.212). The cause has not been traced. The repository version is authoritative.

## Generative AI use

Claude (Anthropic) was used to draft MATLAB and Python code, debug errors, and structure the report. The author selected the scenes; verified every file's time, footprint, and band layout against NASA metadata; and checked every reported number against program output. The author made the scientific decisions, including:

- rejecting the first matched-filter version after finding a sign error;
- adding brightness normalisation after a synthetic test showed that brightness alone produced a spurious score of −6.6;
- interpreting the radiance contrast as aerosol rather than CO₂, supported by true-colour imagery;
- reporting the matched filter as a null result.

AI suggestions that proved wrong were tested and corrected before use. These included an early claim that the reflectance product removes CO₂ by design, which the file's state variables did not confirm, and an incorrect background distance in the code. The tests in `tests/` were written to fail on the defects they target, and the matched filter was not accepted until its synthetic tests passed.

## Citation

If you use this code, cite the EMIT data products listed above, and the DOI for the plume product.