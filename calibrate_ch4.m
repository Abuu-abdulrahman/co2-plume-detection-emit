%% calibrate_ch4.m: CH4 matched filter, injection calibration, and NASA comparison
clear; clc;
root = 'C:\Users\User\Downloads\co2-plume-detection-emit';
addpath(fullfile(root, 'src'));
cfg = config();
rfl = cfg.scene.rfl;
ch4tif = fullfile(cfg.dataDir, 'EMIT_L2B_CH4ENH_002_20250531T025218_2515102_007.tif');

wl   = double(ncread(rfl, '/sensor_band_parameters/wavelengths'));
good = logical(ncread(rfl, '/sensor_band_parameters/good_wavelengths'));
lat  = double(ncread(rfl, '/location/lat'));
lon  = double(ncread(rfl, '/location/lon'));
nb   = numel(wl);
A  = find(wl >= 2250 & wl <= 2350 & good);
bm = find(good & wl >= 2100 & wl <= 2400);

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
nasa = F(lonS, latS);
pmax = max(ch(:), [], 'omitnan');
hot  = nasa > cfg.mask.frac * pmax;
hot(isnan(hot)) = false;
hotV = hot(:)';

t = ch4_target(wl, A);

%% Injection calibration: columns in ppm*m
colPPM = [0 300 1000 3000 10000];
fprintf('%10s %18s %18s\n', 'injected', 'plume-bg (ppm m)', 'recovered (ppm m)');
base0 = NaN;
for q = 1:numel(colPPM)
    Ri = Rv;
    Ri(:, hotV) = Ri(:, hotV) .* exp(colPPM(q) * t);     % Beer-Lambert in ppm*m
    sc = matched_filter(Ri(bm,:), t(bm), cfg.mf.nClusters, cfg.mf.reflFloor);
    d  = mean(sc(hotV), 'omitnan') - mean(sc(~hotV), 'omitnan');
    if q == 1, base0 = d; end
    fprintf('%10d %18.0f %18.0f\n', colPPM(q), d, d - base0);
end

%% Real scene: matched filter in ppm*m against the NASA methane map
s = reshape(matched_filter(Rv(bm,:), t(bm), cfg.mf.nClusters, cfg.mf.reflFloor), ni, nj);
fprintf('\nmatched filter, plume mean %.0f ppm*m; controls not computed here\n', mean(s(hot), 'omitnan'));
fprintf('NASA methane, plume mean %.0f ppm*m; plume pixels %d\n', mean(nasa(hot), 'omitnan'), nnz(hot));