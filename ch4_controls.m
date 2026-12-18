%% ch4_controls.m: methane matched filter, plume vs eight shifted controls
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

% NASA methane enhancement, interpolated onto the reflectance grid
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

% Methane target and matched filter (ppm*m)
A = find(wl >= 2250 & wl <= 2350 & good);
t = ch4_target(wl, A);
s = reshape(matched_filter(Rv(bm,:), t(bm), cfg.mf.nClusters, cfg.mf.reflFloor), ni, nj);

% Eight shifted controls, excluding plume pixels
offs = cfg.control.shiftDeg * [1 0; -1 0; 0 1; 0 -1; 1 1; -1 -1; 1 -1; -1 1];
nC = size(offs, 1);
mC = nan(nC, 1);
for q = 1:nC
    c = (F(lonS - offs(q,1), latS - offs(q,2)) > cfg.mask.frac * pmax) & ~hot;
    mC(q) = mean(s(c), 'omitnan');
    fprintf('control %d (dlon %+.2f, dlat %+.2f): %+8.0f ppm*m (%d px)\n', ...
        q, offs(q,1), offs(q,2), mC(q), nnz(c));
end

mIn = mean(s(hot), 'omitnan');
fprintf('\nplume: %+.0f ppm*m (%d px)\n', mIn, nnz(hot));
fprintf('controls: mean %+.0f, sd %.0f ppm*m\n', mean(mC, 'omitnan'), std(mC, 'omitnan'));
fprintf('plume above %d of %d controls\n', sum(mIn > mC, 'omitnan'), nC);
fprintf('plume pixels above 3 sd of scene: %d\n', nnz(s(hot) > 3*std(s(:), 'omitnan')));