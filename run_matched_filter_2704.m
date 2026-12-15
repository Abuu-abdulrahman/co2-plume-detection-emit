%% Real-data matched filter, plume 2704
% Settings match test_matched_filter and were fixed before this run.
clear; clc; close all;
base = 'C:\Users\User\Downloads\co2-plume-detection-emit';
addpath(fullfile(base, 'src'));
data = 'C:\Users\User\Downloads\co2 detection data';
fRfl    = fullfile(data, 'EMIT_L2A_RFL_002_20250531T025218.nc');
tifPath = fullfile(data, 'EMIT_L2B_CO2PLM_002_20250531T025218_002704.tif');

plat = 23.79907; plon = 120.19451; box = 0.1;
nClusters = 4; reflFloor = 0.01;

%% Metadata, absorption window, and the bands the filter uses
wl   = double(ncread(fRfl, '/sensor_band_parameters/wavelengths'));
good = logical(ncread(fRfl, '/sensor_band_parameters/good_wavelengths'));
lat  = double(ncread(fRfl, '/location/lat'));
lon  = double(ncread(fRfl, '/location/lon'));
nb   = numel(wl);
A  = find(wl >= 2000 & wl <= 2080 & good);
Lp = find(wl < 2000 & good);  Lp = Lp(end-1:end);
Hp = find(wl > 2080 & good);  Hp = Hp(1:2);
bm = find(good & wl >= 1950 & wl <= 2150);

%% Crop around the plume maximum
[rows, cols] = find(abs(lat - plat) < box & abs(lon - plon) < box);
i0 = min(rows); ni = max(rows) - i0 + 1;
j0 = min(cols); nj = max(cols) - j0 + 1;
latS = lat(i0:i0+ni-1, j0:j0+nj-1);
lonS = lon(i0:i0+ni-1, j0:j0+nj-1);
R = double(ncread(fRfl, 'reflectance', [1 i0 j0], [nb ni nj]));
R(R <= -9000) = NaN;
Rv = reshape(R, nb, []);

%% NASA plume mask on the same grid
[pl, Rp] = readgeoraster(tifPath);
pl = double(pl);
pl(pl == -9999) = NaN;
[pc, pr] = meshgrid(1:size(pl,2), 1:size(pl,1));
pLon = Rp.LongitudeLimits(1) + (pc - 0.5) * Rp.CellExtentInLongitude;
pLat = Rp.LatitudeLimits(2) - (pr - 0.5) * Rp.CellExtentInLatitude;
okP  = ~isnan(pl);
F    = scatteredInterpolant(double(pLon(okP)), double(pLat(okP)), double(pl(okP)), 'nearest', 'none');
pmax = max(pl(:), [], 'omitnan');
hot  = F(lonS, latS) > 0.25 * pmax;
hot(isnan(hot)) = false;

%% Background spectrum (pixels more than about 0.9 km from the plume) and target
near   = conv2(double(hot), ones(31), 'same') > 0;
valid  = all(isfinite(Rv), 1);
bgIdx  = find(~near(:)' & valid);
bgSpec = median(Rv(:, bgIdx), 2, 'omitnan');
fprintf('background pixels: %d\n', numel(bgIdx));
t = co2_target(bgSpec, wl, A, Lp, Hp);

%% Matched filter
s  = reshape(matched_filter(Rv(bm,:), t(bm), nClusters, reflFloor), ni, nj);
sd = std(s(:), 'omitnan');
fprintf('MF sd %.3f; pixels above 3 sd: %d\n', sd, nnz(s > 3*sd));
[mx, k] = max(s(:));
[r, c] = ind2sub(size(s), k);
fprintf('MF peak %.2f at %.5f N, %.5f E\n', mx, latS(r,c), lonS(r,c));

mIn = mean(s(hot), 'omitnan');
fprintf('MF inside plume mean %+.3f; plume pixels above 3 sd: %d of %d\n', ...
    mIn, nnz(s(hot) > 3*sd), nnz(hot));

%% Controls: same shifts as the CIBR comparison
offs = [0.09 0; -0.09 0; 0 0.09; 0 -0.09; 0.09 0.09; -0.09 -0.09; 0.09 -0.09; -0.09 0.09];
cm = nan(size(offs,1), 1);
for q = 1:size(offs,1)
    c2 = (F(lonS - offs(q,1), latS - offs(q,2)) > 0.25*pmax) & ~hot;
    cm(q) = mean(s(c2), 'omitnan');
    fprintf('control %d (dlon %+.2f, dlat %+.2f): MF %+.3f (%d px)\n', ...
        q, offs(q,1), offs(q,2), cm(q), nnz(c2));
end
fprintf('MF: inside %+.3f, controls %+.3f (sd %.3f), inside higher than %d of %d\n', ...
    mIn, mean(cm,'omitnan'), std(cm,'omitnan'), sum(mIn > cm,'omitnan'), numel(cm));

%% Save results for the report
resDir = fullfile(base, 'results');
if ~exist(resDir, 'dir'), mkdir(resDir); end
save(fullfile(resDir, 'matched_filter_2704.mat'), 's', 'latS', 'lonS', 'hot', 'nClusters', 'reflFloor');
fprintf('saved results\\matched_filter_2704.mat\n');