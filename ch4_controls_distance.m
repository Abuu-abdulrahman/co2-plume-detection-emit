%% ch4_controls_distance.m: methane plume vs controls at two shift distances
%   Uses the standard crop from config.m (same as main.m), so results are
%   comparable with the CO2 analysis. Controls with < 1000 valid pixels are
%   excluded and listed.
clear; clc;
root = 'C:\Users\User\Downloads\co2-plume-detection-emit';
addpath(fullfile(root, 'src'));
cfg = config();
rfl = cfg.scene.rfl;
ch4tif = fullfile(cfg.dataDir, 'EMIT_L2B_CH4ENH_002_20250531T025218_2515102_007.tif');
minPx = 1000;

wl   = double(ncread(rfl, '/sensor_band_parameters/wavelengths'));
good = logical(ncread(rfl, '/sensor_band_parameters/good_wavelengths'));
lat  = double(ncread(rfl, '/location/lat'));
lon  = double(ncread(rfl, '/location/lon'));
nb   = numel(wl);
bm = find(good & wl >= 2100 & wl <= 2400);
A  = find(wl >= 2250 & wl <= 2350 & good);

% Standard crop, as in main.m
[rows, cols] = find(abs(lat - cfg.plume.lat) < cfg.crop.halfWidthDeg & ...
                    abs(lon - cfg.plume.lon) < cfg.crop.halfWidthDeg);
i0 = min(rows); ni = max(rows) - i0 + 1;
j0 = min(cols); nj = max(cols) - j0 + 1;
latS = lat(i0:i0+ni-1, j0:j0+nj-1);
lonS = lon(i0:i0+ni-1, j0:j0+nj-1);
Rf = double(ncread(rfl, 'reflectance', [1 i0 j0], [nb ni nj]));
Rf(Rf <= -9000) = NaN;
Rv = reshape(Rf, nb, []);
clear Rf

% NASA methane enhancement on the same grid
[ch, Rc] = readgeoraster(ch4tif);
ch = double(ch); ch(ch == -9999) = NaN;
[cc, cr] = meshgrid(1:size(ch,2), 1:size(ch,1));
cLon = Rc.LongitudeLimits(1) + (cc - 0.5) * Rc.CellExtentInLongitude;
cLat = Rc.LatitudeLimits(2) - (cr - 0.5) * Rc.CellExtentInLatitude;
okC  = ~isnan(ch);
F    = scatteredInterpolant(double(cLon(okC)), double(cLat(okC)), double(ch(okC)), 'nearest', 'none');
pmax = max(ch(:), [], 'omitnan');
nasa = F(lonS, latS);
hot  = nasa > cfg.mask.frac * pmax;
hot(isnan(hot)) = false;

% Matched filter on the standard crop
t = ch4_target(wl, A);
s = reshape(matched_filter(Rv(bm,:), t(bm), cfg.mf.nClusters, cfg.mf.reflFloor), ni, nj);
mIn = mean(s(hot), 'omitnan');

% Controls at two distances, excluding plume pixels and sparse controls
dists = [0.09 0.20];
dirs  = [1 0; -1 0; 0 1; 0 -1; 1 1; -1 -1; 1 -1; -1 1];
fprintf('%8s %4s %14s %8s %s\n', 'shift', 'dir', 'control (ppm*m)', 'px', 'status');
for dd = dists
    mC = nan(size(dirs,1), 1);
    for q = 1:size(dirs,1)
        dLon = dirs(q,1) * dd;  dLat = dirs(q,2) * dd;
        c = (F(lonS - dLon, latS - dLat) > cfg.mask.frac * pmax) & ~hot;
        n = nnz(c);
        if n < minPx
            fprintf('%8.2f %4d %14s %8d excluded (< %d px)\n', dd, q, '-', n, minPx);
            continue
        end
        mC(q) = mean(s(c), 'omitnan');
        fprintf('%8.2f %4d %14.0f %8d used\n', dd, q, mC(q), n);
    end
    used = ~isnan(mC);
    fprintf('--- shift %.2f deg: plume %+.0f, controls mean %+.0f, sd %.0f, n=%d, plume above %d of %d\n\n', ...
        dd, mIn, mean(mC(used)), std(mC(used)), sum(used), sum(mIn > mC(used)), sum(used));
end