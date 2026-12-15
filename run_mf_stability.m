%% Matched-filter stability: five k-means seeds, plus the global filter
clear; clc;
root    = 'C:\Users\User\Downloads\co2-plume-detection-emit';
cfgFile = fullfile(root, 'config.m');
orig    = fileread(cfgFile);
addpath(root);

% Restore config.m even if a run fails part-way
restore = onCleanup(@() writeText(cfgFile, orig));

settings = [1 4; 2 4; 3 4; 4 4; 5 4; 1 1];     % [seed, nClusters]
nRun     = size(settings, 1);

labels  = strings(nRun, 1);
inside  = nan(nRun, 1);
ctlMean = nan(nRun, 1);
above   = nan(nRun, 1);
scene3  = nan(nRun, 1);

for r = 1:nRun
    seedVal = settings(r, 1);
    kVal    = settings(r, 2);
    labels(r) = sprintf('seed %d, k=%d', seedVal, kVal);

    txt = regexprep(orig, 'cfg\.rngSeed\s*=\s*\d+;', sprintf('cfg.rngSeed = %d;', seedVal));
    txt = regexprep(txt,  'cfg\.mf\.nClusters\s*=\s*\d+;', sprintf('cfg.mf.nClusters = %d;', kVal));
    writeText(cfgFile, txt);

    M = run_main_once(root);
    get = @(name) M.value(strcmp(M.metric, name));

    inside(r)  = get('mf_inside');
    ctlMean(r) = get('mf_controls_mean');
    above(r)   = get('mf_inside_above_controls');
    scene3(r)  = get('mf_scene_pixels_above_3sd');
    fprintf('%-14s inside %+.3f, controls %+.3f, above %d of 8, scene >3sd %d\n', ...
        labels(r), inside(r), ctlMean(r), above(r), scene3(r));
end

clear restore            % triggers the config restore
out = table(labels, inside, ctlMean, above, scene3, ...
    'VariableNames', {'setting','mf_inside','mf_controls_mean', ...
                      'mf_inside_above_controls','mf_scene_pixels_above_3sd'});
writetable(out, fullfile(root, 'results', 'mf_stability.csv'));
disp(out);
fprintf('saved results\\mf_stability.csv\n');

function writeText(path, txt)
fid = fopen(path, 'w'); fwrite(fid, txt); fclose(fid);
end