function d = cibr_depth(R, wl, A, Lp, Hp)
%CIBR_DEPTH Continuum-interpolated band-depth (CIBR) for a CO2 absorption window.
%
%   d = cibr_depth(R, wl, A, Lp, Hp)
%
%   R   bands x pixels reflectance or radiance (or a ratio of either)
%   wl  band centres in nm, length = bands (column vector)
%   A   indices of absorption bands
%   Lp  indices of left shoulder bands (one or more)
%   Hp  indices of right shoulder bands (one or more)
%
%   d   1 x pixels band depth. 0 = no absorption, positive = absorption.

wL = mean(wl(Lp));
wH = mean(wl(Hp));

RL = mean(R(Lp, :), 1);                  % 1 x pixels
RH = mean(R(Hp, :), 1);                  % 1 x pixels

t = (wl(A) - wL) ./ (wH - wL);           % fractional position of each band
t = t(:);                                % column, so it expands over pixels

cont = RL + t .* (RH - RL);              % nA x pixels continuum values
d = 1 - mean(R(A, :), 1) ./ mean(cont, 1);
end