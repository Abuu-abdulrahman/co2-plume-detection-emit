%% make_gas_columns_map.m: NASA CO2 and CH4 columns on a world map, with our CH4 filter beside them
%   Column = mean over each plume's mask (pixels above 25% of its maximum), ppm*m.
%   Location = pixel of maximum enhancement, converted to latitude/longitude.
%   Our methane filter value is the verified standard-crop result (ch4_controls_distance).
clear; clc; close all;
root = 'C:\Users\User\Downloads\co2-plume-detection-emit';
data = 'C:\Users\User\Downloads\co2 detection data';
ourCH4_2704 = 905;     % ppm*m, matched filter over the plume (standard crop)
ourCH4_ctrl = 842;     % ppm*m, control mean (0.09 deg, eight controls)

files = {
    'Taiwan 2704 (31 May 2025)', 'CO2', fullfile(data, 'EMIT_L2B_CO2PLM_002_20250531T025218_002704.tif');
    'Taiwan 2704 (31 May 2025)', 'CH4', fullfile(data, 'EMIT_L2B_CH4ENH_002_20250531T025218_2515102_007.tif');
    'Shanxi 2513 (27 Jul 2025)', 'CO2', fullfile(data, 'plume_2513', 'EMIT_L2B_CO2PLM_002_20250727T054351_002513.tif')};
n = size(files, 1);

res = struct('name', {}, 'gas', {}, 'lat', {}, 'lon', {}, 'mean', {}, 'max', {}, 'px', {});
for k = 1:n
    [v, R] = readgeoraster(files{k, 3});
    v  = double(v);
    v(v == -9999) = NaN;
    pm = max(v(:), [], 'omitnan');
    m  = v > 0.25 * pm;
    [~, im] = max(v(:));
    [r, c]  = ind2sub(size(v), im);
    [la, lo] = intrinsicToGeographic(R, c, r);
    res(k) = struct('name', files{k, 1}, 'gas', files{k, 2}, 'lat', la, 'lon', lo, ...
                    'mean', mean(v(m), 'omitnan'), 'max', pm, 'px', nnz(m));
end

fprintf('\n%-26s %-4s %12s %12s %8s\n', 'scene', 'gas', 'NASA mean', 'NASA max', 'px');
for k = 1:n
    fprintf('%-26s %-4s %12.0f %12.0f %8d\n', res(k).name, res(k).gas, res(k).mean, res(k).max, res(k).px);
end
fprintf('\nthis study, CH4 matched filter, Taiwan 2704: %d ppm*m (controls %d ppm*m)\n', ourCH4_2704, ourCH4_ctrl);

fig = figure('Position', [100 100 1300 620], 'Color', 'w');
tl  = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, 'Gas columns from NASA EMIT plume products (ppm*m), with this study''s methane filter');

% Panel 1: CO2 columns, marker area proportional to column
ax1 = geoaxes(tl);  ax1.Layout.Tile = 1;
geobasemap(ax1, 'landcover');
geolimits(ax1, [10 50], [95 135]);
hold(ax1, 'on');
isCO2 = find(strcmp({res.gas}, 'CO2'));
mxCO2 = max([res(isCO2).mean]);
for k = isCO2
    sz = 30 + 150 * sqrt(res(k).mean / mxCO2);
    geoscatter(ax1, res(k).lat, res(k).lon, sz, [0.85 0.33 0.10], 'filled', ...
        'DisplayName', sprintf('%s: %.0f ppm*m', res(k).name, res(k).mean));
end
title(ax1, 'CO_2 column (NASA product)');
legend(ax1, 'Location', 'southwest');

% Panel 2: CH4 column from NASA, with this study's filter value as a ring
ax2 = geoaxes(tl);  ax2.Layout.Tile = 2;
geobasemap(ax2, 'landcover');
geolimits(ax2, [10 50], [95 135]);
hold(ax2, 'on');
k = find(strcmp({res.gas}, 'CH4'));
geoscatter(ax2, res(k).lat, res(k).lon, 120, [0.00 0.45 0.74], 'filled', ...
    'DisplayName', sprintf('NASA CH_4: %.0f ppm*m', res(k).mean));
geoscatter(ax2, res(k).lat, res(k).lon, 260, 'k', ...
    'DisplayName', sprintf('this study, filter: %d ppm*m', ourCH4_2704));
title(ax2, 'CH_4 column (NASA) and this study''s matched filter');
legend(ax2, 'Location', 'southwest');

outDir = fullfile(root, 'results', 'figures');
if ~exist(outDir, 'dir'), mkdir(outDir); end
exportgraphics(fig, fullfile(outDir, 'gas_columns_map.png'), 'Resolution', 200);
fprintf('saved %s\n', fullfile(outDir, 'gas_columns_map.png'));