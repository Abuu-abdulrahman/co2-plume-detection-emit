%TEST_MATCHED_FILTER Synthetic checks for matched_filter.m.
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
rng(1);

wl = (1900:10:2200)';
A  = find(wl >= 2000 & wl <= 2080);
nb = numel(wl);
nP = 400;

bgLine = 0.30 + 0.0002 * (wl - 1900);
R = repmat(bgLine, 1, nP) .* (1 + 0.03 * randn(nb, nP));

plant = false(1, nP);
plant(1:40) = true;
R(A, plant) = R(A, plant) * 0.95;

t = zeros(nb, 1);
t(A) = log(0.95);

s = matched_filter(R, t, 4, 0.01);
mIn  = mean(s(plant),  'omitnan');
mOut = mean(s(~plant), 'omitnan');

% Test 1: planted absorption scores clearly above background
assert(mIn > mOut + 0.5, ...
    'Test 1 failed: planted mean %.3f not above background %.3f', mIn, mOut);

% Test 2: background scores centre near 0
assert(abs(mOut) < 0.3, ...
    'Test 2 failed: background mean %.3f not near 0', mOut);

% Test 3: no planted signal gives no separation
R0 = repmat(bgLine, 1, nP) .* (1 + 0.03 * randn(nb, nP));
s0 = matched_filter(R0, t, 4, 0.01);
assert(abs(mean(s0(plant), 'omitnan') - mean(s0(~plant), 'omitnan')) < 0.5, ...
    'Test 3 failed: separation without any planted signal');

% Test 4: co2_target is confined to the absorption window
tt = co2_target(wl, A);
assert(all(tt(setdiff(1:nb, A)) == 0) && all(tt(A) <= 0) && any(tt(A) < 0), ...
    'Test 4 failed: target not confined to the absorption window');

% Test 5: a brightness change alone must not create a signal
Rb = repmat(bgLine, 1, nP) .* (1 + 0.03 * randn(nb, nP));
Rb(:, plant) = Rb(:, plant) * 1.7;              % brightened, no absorption
sb = matched_filter(Rb, t, 4, 0.01);
assert(abs(mean(sb(plant), 'omitnan')) < 0.5, ...
    'Test 5 failed: brightness alone gives score %.3f', mean(sb(plant), 'omitnan'));

fprintf('test_matched_filter: all 5 tests passed\n');