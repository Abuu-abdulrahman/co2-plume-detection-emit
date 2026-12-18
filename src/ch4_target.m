function t = ch4_target(wl, A)
%CH4_TARGET Physical CH4 log-transmittance target, per 1 ppm*m.
%   Built by make_ch4_target.py: 1000 ppb*m, i.e. 1 ppm*m.
%   A matched-filter score s is then in ppm*m directly.
here = fileparts(mfilename('fullpath'));
T    = readtable(fullfile(here, 'ch4_target_physical.csv'));
cen  = T{:, 1};
logT = T{:, 3};
ok   = isfinite(logT);
t = zeros(numel(wl), 1);
t(A) = interp1(cen(ok), logT(ok), wl(A), 'linear', 0);
t(setdiff(1:numel(wl), A)) = 0;
end