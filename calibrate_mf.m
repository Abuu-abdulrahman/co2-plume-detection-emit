%% calibrate_mf.m: inject known columns into the reflectance, recover them with the matched filter
clear; clc;
root = 'C:\Users\User\Downloads\co2-plume-detection-emit';
addpath(fullfile(root, 'src'));
cfg = config();

wl   = double(ncread(cfg.scene.rfl, '/sensor_band_parameters/wavelengths'));
good = logical(ncread(cfg.scene.rfl, '/sensor_band_parameters/good_wavelengths'));
lat  = double(ncread(cfg.scene.rfl, '/location/lat'));
lon  = double(ncread(cfg.scene.rfl, '/location/lon'));
nb   = numel(wl);
A  = find(wl >= cfg.band.absLo & wl <= cfg.band.absHi & good);
bm = find(good & wl >= cfg.band.mfLo & wl <= cfg.band.mfHi);

% Crop as in main.m
[rows, cols] = find(abs(lat - cfg.plume.lat) < cfg.crop.halfWidthDeg & ...
                    abs(lon - cfg.plume.lon) < cfg.crop.halfWidthDeg);
i0 = min(rows); ni = max(rows) - i0 + 1;
j0 = min(cols); nj = max(cols) - j0 + 1;
latS = lat(i0:i0+ni-1, j0:j0+nj-1);
lonS = lon(i0:i0+ni-1, j0:j0+nj-1);
Rf = double(ncread(cfg.scene.rfl, 'reflectance', [1 i0 j0], [nb ni nj]));
Rf(Rf <= -9000) = NaN;
Rv = reshape(Rf, nb, []);
clear Rf

% NASA plume mask, as in main.m
[pl, Rp] = readgeoraster(cfg.scene.tif);
pl = double(pl);  pl(pl == -9999) = NaN;
[pc, pr] = meshgrid(1:size(pl,2), 1:size(pl,1));
pLon = Rp.LongitudeLimits(1) + (pc - 0.5) * Rp.CellExtentInLongitude;
pLat = Rp.LatitudeLimits(2) - (pr - 0.5) * Rp.CellExtentInLatitude;
okP  = ~isnan(pl);
F    = scatteredInterpolant(double(pLon(okP)), double(pLat(okP)), double(pl(okP)), 'nearest', 'none');
pmax = max(pl(:), [], 'omitnan');
hot  = F(lonS, latS) > cfg.mask.frac * pmax;
hot(isnan(hot)) = false;
hotV = hot(:)';

% Physical target: log-transmittance per 1000 ppm*m
t = co2_target(wl, A);

% Inject known columns, recover with the same filter as main.m
colPPM = [0 10000 30000 100000 300000];
fprintf('%12s %16s %16s\n', 'injected', 'plume-bg (ppm m)', 'recovered (ppm m)');
base0 = NaN;
for q = 1:numel(colPPM)
    s  = colPPM(q) / 1000;                    % column in units of 1000 ppm*m
    Ri = Rv;
    Ri(:, hotV) = Ri(:, hotV) .* exp(s * t);  % Beer-Lambert, exact at any strength
    sc = matched_filter(Ri(bm, :), t(bm), cfg.mf.nClusters, cfg.mf.reflFloor) * 1000;
    d  = mean(sc(hotV), 'omitnan') - mean(sc(~hotV), 'omitnan');
    if q == 1, base0 = d; end
    fprintf('%12.0f %16.0f %16.0f\n', colPPM(q), d, d - base0);
end