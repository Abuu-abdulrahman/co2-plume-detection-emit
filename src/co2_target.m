function t = co2_target(wl, A)
%CO2_TARGET Physical CO2 log-transmittance target, per 1000 ppm*m.
%
%   t = co2_target(wl, A)
%
%   wl  band centres in nm (any length, any orientation)
%   A   indices of the absorption window (2000-2080 nm)
%   t   column vector, length(wl). Negative in the window, zero elsewhere.
%
%   Unit strength is a 1000 ppm*m column, so a matched-filter score s
%   corresponds to s * 1000 ppm*m. The signature comes from
%   make_co2_target.py (HITRAN line list, 1 atm, 296 K, 1000 ppm*m).

here = fileparts(mfilename('fullpath'));
T    = readtable(fullfile(here, 'co2_target_physical.csv'));
cen  = T{:, 1};
logT = T{:, 3};                 % log_transmittance column
ok   = isfinite(logT);

t = zeros(numel(wl), 1);
t(A) = interp1(cen(ok), logT(ok), wl(A), 'linear', 0);
t(setdiff(1:numel(wl), A)) = 0; % window only
end