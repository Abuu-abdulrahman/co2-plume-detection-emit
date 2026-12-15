function T = run_main_once(root)
%RUN_MAIN_ONCE Run main.m in its own workspace and return its metrics table.
%   main.m begins with 'clear', which would otherwise erase the caller's
%   variables. Running it inside this function confines that to here.
evalc('main');
T = readtable(fullfile(root, 'results', 'metrics.csv'));
end