%% plot_before_after.m: CO2 absorption in radiance (before) vs reflectance (after), plume 2704
clear; clc; close all;
root = 'C:\Users\User\Downloads\co2-plume-detection-emit';
addpath(fullfile(root, 'src'));
cfg = config();
rfl = cfg.scene.rfl;
rad = cfg.scene.rad;

wl   = double(ncread(rfl, '/sensor_band_parameters/wavelengths'));
good = logical(ncread(rfl, '/sensor_band_parameters/good_wavelengths'));
lat  = double(ncread(rfl, '/location/lat'));
lon  = double(ncread(rfl, '/location/lon'));
nb   = numel(wl);
A  = find(wl >= 2000 & wl <= 2080 & good);
Lp = find(wl < 2000 & good);  Lp = Lp(end-1:end);
Hp = find(wl > 2080 & good);  Hp = Hp(1:2);

% Same crop as main.m
[rows, cols] = find(abs(lat - cfg.plume.lat) < cfg.crop.halfWidthDeg & ...
                    abs(lon - cfg.plume.lon) < cfg.crop.halfWidthDeg);
i0 = min(rows); ni = max(rows) - i0 + 1;
j0 = min(cols); nj = max(cols) - j0 + 1;
latS = lat(i0:i0+ni-1, j0:j0+nj-1);
lonS = lon(i0:i0+ni-1, j0:j0+nj-1);

% Plume mask from NASA CO2 product
[pl, Rp] = readgeoraster(cfg.scene.tif);
pl = double(pl);  pl(pl == -9999) = NaN;
[pc, pr] = meshgrid(1:size(pl,2), 1:size(pl,1));
pLon = Rp.LongitudeLimits(1) + (pc - 0.5) * Rp.CellExtentInLongitude;
pLat = Rp.LatitudeLimits(2) - (pr - 0.5) * Rp.CellExtentInLatitude;
okP  = ~isnan(pl);
F    = scatteredInterpolant(double(pLon(okP)), double(pLat(okP)), double(pl(okP)), 'nearest', 'none');
hot  = F(lonS, latS) > cfg.mask.frac * max(pl(:), [], 'omitnan');
hot(isnan(hot)) = false;
hotV = hot(:)';

% Radiance (before) and reflectance (after), same pixels
Rd = double(ncread(rad, 'radiance', [1 i0 j0], [nb ni nj]));
Rd(Rd <= 0) = NaN;
Rrad = reshape(Rd, nb, []);
Rf = double(ncread(rfl, 'reflectance', [1 i0 j0], [nb ni nj]));
Rf(Rf <= -9000) = NaN;
Rref = reshape(Rf, nb, []);

% Band depth spectra over the plume: each band divided by its continuum-free level
%   depth(lambda) = 1 - R(lambda) / continuum(lambda), continuum from shoulders
depthSpec = @(X) band_depth_spectrum(X, wl, A, Lp, Hp);
dRad = depthSpec(mean(Rrad(:, hotV), 2, 'omitnan'));
dRef = depthSpec(mean(Rref(:, hotV), 2, 'omitnan'));

% Summary numbers
fprintf('band depth, 2000-2080 nm, plume mean:\n');
fprintf('  radiance (before):    %+.4f\n', mean(dRad(A)));
fprintf('  reflectance (after):  %+.4f\n', mean(dRef(A)));
fprintf('  ratio after/before:   %.3f\n', mean(dRef(A)) / mean(dRad(A)));

% Plot the two spectra over the absorption window
sel = wl >= 1900 & wl <= 2200;
fig = figure('Position', [100 100 900 520], 'Color', 'w');
plot(wl(sel), dRad(sel), 'k-', 'LineWidth', 1.8); hold on;
plot(wl(sel), dRef(sel), 'r-', 'LineWidth', 1.8);
xline(2000, ':'); xline(2080, ':');
yline(0, '-', 'Color', [0.6 0.6 0.6]);
xlabel('Wavelength (nm)'); ylabel('Band depth (plume mean)');
legend('Radiance (before retrieval)', 'Reflectance (after retrieval)', 'Location', 'northeast');
title('CO_2 absorption before and after EMIT processing, plume 2704');
grid on;

outDir = fullfile(root, 'results', 'figures');
if ~exist(outDir, 'dir'), mkdir(outDir); end
exportgraphics(fig, fullfile(outDir, 'before_after_co2.png'), 'Resolution', 200);
fprintf('saved %s\n', fullfile(outDir, 'before_after_co2.png'));

function d = band_depth_spectrum(X, wl, A, Lp, Hp)
% Per-band depth with a straight continuum between the shoulder means.
% Returns depth at every band (NaN where undefined), so it can be plotted.
wL = mean(wl(Lp)); wH = mean(wl(Hp));
cL = mean(X(Lp));  cH = mean(X(Hp));
cont = cL + (wl - wL) ./ (wH - wL) .* (cH - cL);
d = 1 - X ./ cont;
d(~isfinite(d)) = NaN;
end