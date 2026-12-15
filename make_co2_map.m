%% make_co2_map.m: matched-filter CO2 column in ppm*m, beside the NASA column
% Values below the calibrated range (100,000 ppm*m) are masked, not shown.
clear; clc; close all;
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

% Matched filter in units of 1000 ppm*m, then in ppm*m
t = co2_target(wl, A);
s = reshape(matched_filter(Rv(bm,:), t(bm), cfg.mf.nClusters, cfg.mf.reflFloor), ni, nj);
colMap = s * 1000;                       % ppm*m

% Mask values below the calibrated range
calLo = 100000;
colShow = colMap;
colShow(colShow < calLo) = NaN;

% NASA column over the same crop, on the same scale
nasaMap = F(lonS, latS);
nasaMap(~hot) = NaN;

cmax = max([prctile(colShow(:), 99), prctile(nasaMap(:), 99)], [], 'omitnan');
if isnan(cmax) || cmax <= 0, cmax = 1e6; end

fig = figure('Position', [100 100 1200 520], 'Color', 'w');
tl  = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, 'CO_2 column, plume 2704 (31 May 2025)');

ax1 = geoaxes(tl);  ax1.Layout.Tile = 1;
geobasemap(ax1, 'satellite'); hold(ax1, 'on');
geoscatter(ax1, latS(:), lonS(:), 10, colShow(:), 'filled');
geolimits(ax1, [cfg.plume.centroidLat-0.06 cfg.plume.centroidLat+0.06], ...
               [cfg.plume.centroidLon-0.06 cfg.plume.centroidLon+0.06]);
colormap(ax1, 'hot'); clim(ax1, [calLo cmax]);
cb1 = colorbar(ax1); cb1.Label.String = 'CO_2 column (ppm m)';
title(ax1, 'This study: matched filter, physical target (above 100,000 ppm m)');

ax2 = geoaxes(tl);  ax2.Layout.Tile = 2;
geobasemap(ax2, 'satellite'); hold(ax2, 'on');
geoscatter(ax2, latS(:), lonS(:), 10, nasaMap(:), 'filled');
geolimits(ax2, [cfg.plume.centroidLat-0.06 cfg.plume.centroidLat+0.06], ...
               [cfg.plume.centroidLon-0.06 cfg.plume.centroidLon+0.06]);
colormap(ax2, 'hot'); clim(ax2, [calLo cmax]);
cb2 = colorbar(ax2); cb2.Label.String = 'CO_2 column (ppm m)';
title(ax2, 'Reference: NASA EMIT L2B CO_2 plume product (ppm m)');

outDir = fullfile(cfg.resultsDir, 'figures');
if ~exist(outDir, 'dir'), mkdir(outDir); end
exportgraphics(fig, fullfile(outDir, 'co2_column_plume2704.png'), 'Resolution', 200);
fprintf('pixels above calibrated range: %d of %d\n', nnz(colShow > 0 & ~isnan(colShow)), numel(colShow));
fprintf('saved %s\n', fullfile(outDir, 'co2_column_plume2704.png'));