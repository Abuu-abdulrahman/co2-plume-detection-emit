%% MAIN: full CO2 plume analysis for one EMIT scene
%   Runs every method in src/, prints a summary, and writes:
%     results/metrics.csv  every number quoted in the report
%     results/maps.mat     the maps used for figures
%   Settings live in config.m only.

clear; clc; close all;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'src'));
cfg = config();
rng(cfg.rngSeed);
if ~exist(cfg.resultsDir, 'dir'), mkdir(cfg.resultsDir); end

names = strings(0, 1);
vals  = zeros(0, 1);

%% 1. Metadata and band selection
wl   = double(ncread(cfg.scene.rfl, '/sensor_band_parameters/wavelengths'));
good = logical(ncread(cfg.scene.rfl, '/sensor_band_parameters/good_wavelengths'));
wlR  = double(ncread(cfg.scene.rad, '/sensor_band_parameters/wavelengths'));
assert(max(abs(wlR - wl)) < 1e-6, 'Radiance and reflectance wavelengths differ');
lat  = double(ncread(cfg.scene.rfl, '/location/lat'));
lon  = double(ncread(cfg.scene.rfl, '/location/lon'));
nb   = numel(wl);

A  = find(wl >= cfg.band.absLo & wl <= cfg.band.absHi & good);
Lp = find(wl < cfg.band.leftHi & good);   Lp = Lp(end-1:end);
Hp = find(wl > cfg.band.rightLo & good);  Hp = Hp(1:2);
bm = find(good & wl >= cfg.band.mfLo & wl <= cfg.band.mfHi);
iV = find(wl >= cfg.band.visNm(1) & wl <= cfg.band.visNm(2), 1);

%% 2. Crop around the plume maximum
halfW = cfg.crop.halfWidthDeg;
[rows, cols] = find(abs(lat - cfg.plume.lat) < halfW & abs(lon - cfg.plume.lon) < halfW);
i0 = min(rows); ni = max(rows) - i0 + 1;
j0 = min(cols); nj = max(cols) - j0 + 1;
latS = lat(i0:i0+ni-1, j0:j0+nj-1);
lonS = lon(i0:i0+ni-1, j0:j0+nj-1);

Rf = double(ncread(cfg.scene.rfl, 'reflectance', [1 i0 j0], [nb ni nj]));
Rf(Rf <= -9000) = NaN;
Rrfl = reshape(Rf, nb, []);
clear Rf

Rd = double(ncread(cfg.scene.rad, 'radiance', [1 i0 j0], [nb ni nj]));
Rd(Rd <= 0) = NaN;
Rrad = reshape(Rd, nb, []);
clear Rd

%% 3. NASA plume mask on the same grid
[pl, Rp] = readgeoraster(cfg.scene.tif);
pl = double(pl);
pl(pl == -9999) = NaN;
[pc, pr] = meshgrid(1:size(pl,2), 1:size(pl,1));
pLon = Rp.LongitudeLimits(1) + (pc - 0.5) * Rp.CellExtentInLongitude;
pLat = Rp.LatitudeLimits(2) - (pr - 0.5) * Rp.CellExtentInLatitude;
okP  = ~isnan(pl);
F    = scatteredInterpolant(double(pLon(okP)), double(pLat(okP)), double(pl(okP)), 'nearest', 'none');
pmax = max(pl(:), [], 'omitnan');
frac = cfg.mask.frac;
hot  = F(lonS, latS) > frac * pmax;
hot(isnan(hot)) = false;
hotV = hot(:)';
nHot = nnz(hot);

%% 4. Background pixels, one set per data product
near  = conv2(double(hot), ones(cfg.bg.haloPixels), 'same') > 0;
bgRad = find(~near(:)' & all(isfinite(Rrad), 1));
bgRfl = find(~near(:)' & all(isfinite(Rrfl), 1));
fprintf('background pixels: radiance %d, reflectance %d\n', numel(bgRad), numel(bgRfl));

%% 5. Controls: shifted copies of the plume mask
offs = cfg.control.shiftDeg * [1 0; -1 0; 0 1; 0 -1; 1 1; -1 -1; 1 -1; -1 1];
nC   = size(offs, 1);
cMask = false(ni, nj, nC);
for q = 1:nC
    cMask(:,:,q) = (F(lonS - offs(q,1), latS - offs(q,2)) > frac * pmax) & ~hot;
end

% Mean of a map inside the plume and within each control
summarize = @(M) struct( ...
    'in', mean(M(hot), 'omitnan'), ...
    'ctl', arrayfun(@(q) mean(M(cMask(:,:,q)), 'omitnan'), 1:nC));

%% 6. Methods
dCibr = reshape(cibr_depth(Rrfl, wl, A, Lp, Hp), ni, nj);
dRat  = reshape(radiance_ratio(Rrad, wl, A, Lp, Hp, bgRad), ni, nj);

bgSpec = median(Rrfl(:, bgRfl), 2, 'omitnan');
t = co2_target(wl, A);
s = reshape(matched_filter(Rrfl(bm,:), t(bm), cfg.mf.nClusters, cfg.mf.reflFloor), ni, nj);
sdMF = std(s(:), 'omitnan');

sC = summarize(dCibr);
sR = summarize(dRat);
sM = summarize(s);

%% 7. Spectral checks on mean spectra
% Brightness at the visible band, plume over background
vis = mean(Rrad(iV, hotV), 'omitnan') / median(Rrad(iV, bgRad), 'omitnan');

% Two-band band depth of the mean plume spectrum minus the control spectra
mP  = mean(Rrad(:, hotV), 2, 'omitnan');
dP  = cibr_depth(mP, wl, A, Lp, Hp);
dCt = nan(nC, 1);
for q = 1:nC
    cv = cMask(:,:,q);
    dCt(q) = cibr_depth(mean(Rrad(:, cv(:)'), 2, 'omitnan'), wl, A, Lp, Hp);
end
excess = dP - mean(dCt, 'omitnan');

%% 8. Injection tests
levels = cfg.inject.levels;
[slR, inR] = injection_test(Rrad, wl, A, Lp, Hp, hot, levels, ...
    @(X,w,a,l,h) radiance_ratio(X, w, a, l, h, bgRad));
[slF, inF] = injection_test(Rrfl, wl, A, Lp, Hp, hot, levels, ...
    @(X,w,a,l,h) cibr_depth(X, w, a, l, h));

%% 9. Metrics for the report

names(end+1,1) = "plume_pixels";              vals(end+1,1) = nHot;
names(end+1,1) = "background_pixels_rad";     vals(end+1,1) = numel(bgRad);
names(end+1,1) = "background_pixels_refl";    vals(end+1,1) = numel(bgRfl);

names(end+1,1) = "cibr_inside";               vals(end+1,1) = sC.in;
names(end+1,1) = "cibr_controls_mean";        vals(end+1,1) = mean(sC.ctl, 'omitnan');
names(end+1,1) = "cibr_controls_sd";          vals(end+1,1) = std(sC.ctl, 'omitnan');
names(end+1,1) = "cibr_inside_above_controls"; vals(end+1,1) = sum(sC.in > sC.ctl);

names(end+1,1) = "ratio_inside";              vals(end+1,1) = sR.in;
names(end+1,1) = "ratio_controls_mean";       vals(end+1,1) = mean(sR.ctl, 'omitnan');
names(end+1,1) = "ratio_controls_sd";         vals(end+1,1) = std(sR.ctl, 'omitnan');
names(end+1,1) = "ratio_inside_above_controls"; vals(end+1,1) = sum(sR.in > sR.ctl);
names(end+1,1) = "ratio_contrast";            vals(end+1,1) = sR.in - mean(sR.ctl, 'omitnan');
names(end+1,1) = "ratio_visible_brightness";  vals(end+1,1) = vis;
names(end+1,1) = "ratio_spectral_excess";     vals(end+1,1) = excess;

names(end+1,1) = "mf_sd";                     vals(end+1,1) = sdMF;
names(end+1,1) = "mf_inside";                 vals(end+1,1) = sM.in;
names(end+1,1) = "mf_controls_mean";          vals(end+1,1) = mean(sM.ctl, 'omitnan');
names(end+1,1) = "mf_controls_sd";            vals(end+1,1) = std(sM.ctl, 'omitnan');
names(end+1,1) = "mf_inside_above_controls";  vals(end+1,1) = sum(sM.in > sM.ctl);
names(end+1,1) = "mf_plume_pixels_above_3sd"; vals(end+1,1) = nnz(s(hot) > cfg.detect.sigmaMult * sdMF);
names(end+1,1) = "mf_scene_pixels_above_3sd"; vals(end+1,1) = nnz(s > cfg.detect.sigmaMult * sdMF);

names(end+1,1) = "inj_ratio_slope";           vals(end+1,1) = slR;
names(end+1,1) = "inj_ratio_intercept";       vals(end+1,1) = inR;
names(end+1,1) = "inj_refl_slope";            vals(end+1,1) = slF;
names(end+1,1) = "inj_refl_intercept";        vals(end+1,1) = inF;

T = table(names, vals, 'VariableNames', {'metric', 'value'});
writetable(T, fullfile(cfg.resultsDir, 'metrics.csv'));
save(fullfile(cfg.resultsDir, 'maps.mat'), 'dCibr', 'dRat', 's', 'latS', 'lonS', 'hot', 'cMask');

%% 10. Summary on screen
disp(T);
fprintf('metrics written to %s\n', fullfile(cfg.resultsDir, 'metrics.csv'));