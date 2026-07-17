% Initialize project paths and machine-specific configuration.
cfg = setup_project();

clearvars -except cfg;
clc;
close all;

if isempty(gcp('nocreate'))
    parpool('Processes', 4);
end

% Optionally restrict each main task to selected processing stages.
customFun = {'VIC_VAS'}; % For example, run only the VIC-VAS stage.

% Initialize the shared task pool. Configure this path in config/paths.m or
% with CMIP6_TASK_STATUS_FILE (legacy: CMIP6_TASKS_FILE).
status_file = require_configured_path( ...
    cfg.task_status_file, 'task_status_file');
task('init', customFun, status_file);

% Reset tasks that failed during an earlier run.
task('fail2pending', customFun, status_file);

ME = true;
while ME
    ME = run_task(status_file);
end
