%TEST_CIBR Checks cibr_depth against synthetic spectra with known answers.
%   Run from anywhere: the script finds the src folder itself.

here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));

% Synthetic instrument: 10 nm bands, 1900 to 2200 nm
wl = (1900:10:2200)';
A  = find(wl >= 2000 & wl <= 2080);      % absorption bands
Lp = find(wl >= 1960 & wl <= 1990);      % left shoulder
Hp = find(wl >= 2090 & wl <= 2120);      % right shoulder

% Background: a straight reflectance line, identical in every pixel
line  = 0.30 + 0.0003 * (wl - 1900);
dTrue = [0 0.01 0.02 0.05 0.10];         % injected depth per pixel
N     = numel(dTrue);
R     = repmat(line, 1, N);
R(A, :) = R(A, :) .* (1 - dTrue);        % absorption applied to A only

% Test 1: exact recovery of the injected depth
d = cibr_depth(R, wl, A, Lp, Hp);
assert(max(abs(d - dTrue)) < 1e-10, ...
    'Test 1 failed: injected depth not recovered');

% Test 2: depth is unchanged by overall brightness (ratio property)
d2 = cibr_depth(2.7 * R, wl, A, Lp, Hp);
assert(max(abs(d2 - dTrue)) < 1e-10, ...
    'Test 2 failed: depth changed with overall brightness');

% Test 3: one shoulder band per side gives the same result on a straight line
d1 = cibr_depth(R, wl, A, Lp(end), Hp(1));
assert(max(abs(d1 - dTrue)) < 1e-10, ...
    'Test 3 failed: one-band continuum wrong on a straight line');

% Test 4: no absorption gives zero depth everywhere
R0 = repmat(line, 1, N);
d0 = cibr_depth(R0, wl, A, Lp, Hp);
assert(max(abs(d0)) < 1e-10, ...
    'Test 4 failed: nonzero depth without absorption');

fprintf('test_cibr: all 4 tests passed\n');