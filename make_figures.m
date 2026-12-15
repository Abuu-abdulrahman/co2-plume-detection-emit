%% MAKE_FIGURES: all four report figures, shown on screen and saved as PNG
%   Run after main.m. Reads the data files directly, so no workspace
%   variables are needed.
clear; clc;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'src'));
cfg = config();
outDir = fullfile(cfg.resultsDir, 'figures');
if ~exist(outDir, 'dir'), mkdir(outDir); end

M = load(fullfile(cfg.resultsDir, 'maps.mat'));      % written by main.m
hot = M.hot;  latS = M.latS;  lonS = M.lonS;
[ni, nj] = size(hot);

wl  = double(ncread(cfg.scene.rfl, '/sensor_band_parameters/wavelengths'));
lat = double(ncread(cfg.scene.rfl, '/location/lat'));
lon = double(ncread(cfg.scene.rfl, '/location/lon'));
nb  = numel(wl);

% Same crop rule as main.m
[rows, cols] = find(abs(lat - cfg.plume.lat) < cfg.crop.halfWidthDeg & ...
                    abs(lon - cfg.plume.lon) < cfg.crop.halfWidthDeg);
i0 = min(rows);  j0 = min(cols);

Rd = double(ncread(cfg.scene.rad, 'radiance', [1 i0 j0], [nb ni nj]));
Rd(Rd <= 0) = NaN;
Rrad = reshape(Rd, nb, []);
hotV = hot(:)';

near   = conv2(double(hot), ones(cfg.bg.haloPixels), 'same') > 0;
bgRad  = find(~near(:)' & all(isfinite(Rrad), 1));
bgSpec = median(Rrad(:, bgRad), 2, 'omitnan');

[pl, Rp] = readgeoraster(cfg.scene.tif);
pl = double(pl);  pl(pl == -9999) = NaN;
[pc, pr] = meshgrid(1:size(pl,2), 1:size(pl,1));
pLon = Rp.LongitudeLimits(1) + (pc - 0.5) * Rp.CellExtentInLongitude;
pLat = Rp.LatitudeLimits(2) - (pr - 0.5) * Rp.CellExtentInLatitude;
okP  = ~isnan(pl);
cLat = cfg.plume.centroidLat;  cLon = cfg.plume.centroidLon;
lim  = @() [cLat-0.06 cLat+0.06];

%% Figure 1: location of both scenes
f1 = figure('Position', [100 100 900 650], 'Color', 'w');
ax1 = geoaxes(f1);
geobasemap(ax1, 'landcover');
geolimits(ax1, [10 50], [95 135]);
hold(ax1, 'on');
geoplot(ax1, cfg.plume.lat, cfg.plume.lon, 'ro', 'MarkerSize', 10, 'MarkerFaceColor', 'r');
geoplot(ax1, 35.59263, 111.25418, 'bo', 'MarkerSize', 10, 'MarkerFaceColor', 'b');  % scene 2513
title(ax1, 'EMIT CO_2 plume scenes: locations');
exportgraphics(f1, fullfile(outDir, 'world_location_map.png'), 'Resolution', 200);

%% Figure 2: true-colour radiance with NASA outline
[~, ir] = min(abs(wl - 650));
[~, ig] = min(abs(wl - 550));
[~, ib] = min(abs(wl - 450));
rgb = cat(3, reshape(Rrad(ir,:), ni, nj), reshape(Rrad(ig,:), ni, nj), reshape(Rrad(ib,:), ni, nj));
rgb = min(max(rgb ./ prctile(rgb(:), 99), 0), 1);
f2 = figure;
imshow(rgb); hold on;
bd = bwboundaries(hot, 'noholes');
for b = 1:numel(bd)
    plot(bd{b}(:,2), bd{b}(:,1), 'c-', 'LineWidth', 1.5);
end
title('True colour, plume 2704 (cyan outline = NASA plume)');
exportgraphics(f2, fullfile(outDir, 'truecolour_plume2704.png'), 'Resolution', 200);

%% Figure 3: spectral shape, plume vs background
Q0  = Rrad ./ bgSpec;
sel = wl >= 1900 & wl <= 2200;
mH  = mean(Q0(:, hotV), 2, 'omitnan');
mB  = mean(Q0(:, bgRad), 2, 'omitnan');
f3 = figure;
plot(wl(sel), mH(sel), 'r', wl(sel), mB(sel), 'k--', 'LineWidth', 1.5);
xlabel('Wavelength (nm)'); ylabel('Radiance / background'); grid on;
legend('plume pixels', 'background', 'Location', 'northeast');
title('Spectral shape: plume vs background');
exportgraphics(f3, fullfile(outDir, 'spectral_plume2704.png'), 'Resolution', 200);

%% Figure 4: radiance-ratio excess vs NASA plume product
excess = M.dRat - median(M.dRat(~hot), 'omitnan');
f4 = figure('Position', [100 100 1200 520], 'Color', 'w');
tl = tiledlayout(f4, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, 'CO_2 plume 2704 (31 May 2025, Taiwan): detection vs NASA reference');

ax4a = geoaxes(tl);  ax4a.Layout.Tile = 1;
geobasemap(ax4a, 'satellite'); hold(ax4a, 'on');
geoscatter(ax4a, latS(:), lonS(:), 10, excess(:), 'filled');
geoscatter(ax4a, latS(hot), lonS(hot), 4, 'c', 'filled');
geolimits(ax4a, lim(), [cLon-0.06 cLon+0.06]);
colormap(ax4a, 'hot');  clim(ax4a, [-0.02 0.04]);
cb1 = colorbar(ax4a);   cb1.Label.String = 'Excess band depth (relative)';
title(ax4a, 'Detection: ratio CIBR excess (cyan = NASA plume)');

ax4b = geoaxes(tl);  ax4b.Layout.Tile = 2;
geobasemap(ax4b, 'satellite'); hold(ax4b, 'on');
idx = find(okP);  idx = idx(1:2:end);
geoscatter(ax4b, pLat(idx), pLon(idx), 8, pl(idx), 'filled');
geolimits(ax4b, lim(), [cLon-0.06 cLon+0.06]);
colormap(ax4b, 'hot');  clim(ax4b, [0 prctile(pl(okP), 99)]);
cb2 = colorbar(ax4b);   cb2.Label.String = 'CO_2 enhancement (ppm m)';
title(ax4b, 'Reference: NASA EMIT L2B CO_2 plume product');
exportgraphics(f4, fullfile(outDir, 'detection_plume2704.png'), 'Resolution', 200);

fprintf('saved 4 figures to %s\n', outDir);