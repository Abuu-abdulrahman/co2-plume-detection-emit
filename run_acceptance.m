function run_acceptance()
%RUN_ACCEPTANCE Stage 3 of the development methodology.
%   Checks each requirement in REQUIREMENTS.md against the unit tests and the
%   verified results. Prints PASS, FAIL, or MANUAL, and writes
%   results/acceptance.csv. Paths are found from this file's location.

root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'src'));
rows = {};   % columns: id, requirement, result (logical, or 'MANUAL')

% R1, R2: unit-level synthetic tests
rows(end+1,:) = {'R1', 'CIBR recovers injected depth exactly', runTest(root, 'test_cibr')};
rows(end+1,:) = {'R2', 'Matched filter: separation, brightness-only null, window-confined target', ...
                  runTest(root, 'test_matched_filter')};

% R3-R6: regression and linearity of the verified real-data results
M   = readtable(fullfile(root, 'results', 'metrics.csv'));
get = @(name) M.value(strcmp(M.metric, name));
rows(end+1,:) = {'R3', 'Radiance-ratio contrast regression (0.0685 +/- 0.0005)', ...
                  abs(get('ratio_contrast') - 0.0685) < 0.0005};
rows(end+1,:) = {'R4', 'Radiance-ratio plume above all 8 controls', ...
                  get('ratio_inside_above_controls') == 8};
rows(end+1,:) = {'R5', 'Injection slope, radiance ratio in [0.90, 1.10]', ...
                  inRange(get('inj_ratio_slope'), 0.90, 1.10)};
rows(end+1,:) = {'R6', 'Injection slope, reflectance in [0.90, 1.10]', ...
                  inRange(get('inj_refl_slope'), 0.90, 1.10)};

% R7: physical CO2 target, maximum band depth in the 2000-2080 nm window
T   = readmatrix(fullfile(root, 'src', 'co2_target_physical.csv'));
cen = T(:,1);  dep = T(:,4);
w   = cen >= 2000 & cen <= 2080 & isfinite(dep);
rows(end+1,:) = {'R7', 'CO2 target: max window band depth in [1.6e-3, 1.8e-3]', ...
                  inRange(max(dep(w)), 1.6e-3, 1.8e-3)};

% R8: matched-filter stability across seeds, k = 4 runs (units of 1000 ppm*m)
S    = readtable(fullfile(root, 'results', 'mf_stability.csv'));
k4   = contains(string(S.setting), 'k=4');
range8 = max(S.mf_inside(k4)) - min(S.mf_inside(k4));
rows(end+1,:) = {'R8', 'Matched filter stable across k-means seeds (range < 0.01)', range8 < 0.01};

% R9, R10: calibration checks, confirmed by running the calibration scripts
rows(end+1,:) = {'R9',  'CO2 calibration recovers columns above 100,000 ppm*m within 10%', 'MANUAL'};
rows(end+1,:) = {'R10', 'CH4 calibration recovers 1,000-10,000 ppm*m within 10%', 'MANUAL'};

% Convert results to text, then report
n   = size(rows, 1);
res = strings(n, 1);
for i = 1:n
    v = rows{i,3};
    if ischar(v) || isstring(v)
        res(i) = string(v);
    elseif v
        res(i) = "PASS";
    else
        res(i) = "FAIL";
    end
end

fprintf('\n%-4s %-72s %s\n', 'ID', 'Requirement', 'Result');
for i = 1:n
    fprintf('%-4s %-72s %s\n', rows{i,1}, rows{i,2}, res(i));
end
fprintf('\n%d passed, %d failed, %d manual (run calibrate_mf and calibrate_ch4)\n', ...
    sum(res == "PASS"), sum(res == "FAIL"), sum(res == "MANUAL"));

out = table(string(rows(:,1)), string(rows(:,2)), res, ...
            'VariableNames', {'id', 'requirement', 'result'});
writetable(out, fullfile(root, 'results', 'acceptance.csv'));
end

function r = runTest(root, name)
%RUNTEST Run a test script. True if it completes with no assertion failure.
r = false;
try
    run(fullfile(root, 'tests', [name '.m']));
    r = true;
catch err
    fprintf('  %s: %s\n', name, err.message);
end
end

function tf = inRange(x, lo, hi)
tf = x >= lo && x <= hi;
end