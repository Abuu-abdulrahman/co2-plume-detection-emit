function cfg = config()
%CONFIG Every setting for the CO2 plume analysis. Edit here, not in the code.

% Data (large files, kept outside the repository; see data/README.md)
cfg.dataDir   = 'C:\Users\User\Downloads\co2 detection data';
cfg.scene.rfl = fullfile(cfg.dataDir, 'EMIT_L2A_RFL_002_20250531T025218.nc');
cfg.scene.rad = fullfile(cfg.dataDir, 'plume_2704_L1B', 'EMIT_L1B_RAD_002_20250531T025218.nc');
cfg.scene.tif = fullfile(cfg.dataDir, 'EMIT_L2B_CO2PLM_002_20250531T025218_002704.tif');

% Plume location: NASA maximum, and centroid of the NASA plume mask
cfg.plume.lat = 23.79907;        cfg.plume.lon = 120.19451;
cfg.plume.centroidLat = 23.79748; cfg.plume.centroidLon = 120.19253;

% Crop half-width around the plume maximum (degrees)
cfg.crop.halfWidthDeg = 0.1;

% Spectral windows (nm)
cfg.band.absLo  = 2000;  cfg.band.absHi = 2080;   % CO2 absorption window
cfg.band.leftHi = 2000;                           % left shoulder: below this
cfg.band.rightLo = 2080;                          % right shoulder: above this
cfg.band.mfLo   = 1950;  cfg.band.mfHi  = 2150;   % matched-filter band range
cfg.band.visNm  = [540 560];                      % visible band for brightness check

% Plume mask and background
cfg.mask.frac      = 0.25;   % plume = NASA values above 25% of the maximum
cfg.bg.haloPixels  = 31;     % background excludes about 0.9 km around the plume

% Controls: copies of the plume mask shifted in eight directions
cfg.control.shiftDeg = 0.09;

% Validation
cfg.inject.levels = [0 0.01 0.02 0.03 0.05];

% Matched filter (settings fixed before the real-data run)
cfg.mf.nClusters = 4;
cfg.mf.reflFloor = 0.01;

% Detection threshold for matched-filter pixel counts
cfg.detect.sigmaMult = 3;

% Reproducibility and output
cfg.rngSeed = 1;
cfg.resultsDir = fullfile(fileparts(mfilename('fullpath')), 'results');
end