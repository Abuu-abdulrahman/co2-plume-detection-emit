function d = radiance_ratio(Rv, wl, A, Lp, Hp, bgIdx)
%RADIANCE_RATIO Band depth of radiance divided by the median background spectrum.
%
%   d = radiance_ratio(Rv, wl, A, Lp, Hp, bgIdx)
%
%   Rv     bands x pixels radiance
%   bgIdx  column indices of background pixels (not plume pixels)
%
%   d      1 x pixels band depth of the ratio. Dividing by a shared background
%          spectrum cancels the common atmosphere and surface, but not
%          aerosol brightness or surface differences; see the report.

bgSpec = median(Rv(:, bgIdx), 2, 'omitnan');   % bands x 1
Q = Rv ./ bgSpec;                              % bands x pixels
d = cibr_depth(Q, wl, A, Lp, Hp);
end