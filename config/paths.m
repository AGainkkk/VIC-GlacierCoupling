function cfg = paths()
%PATHS Return portable project paths and add source folders to the MATLAB path.
%   CFG = PATHS() reads optional environment-variable overrides and returns
%   all machine-specific locations in one structure. Replace the uppercase
%   angle-bracket tokens below, or define the corresponding environment
%   variables, before running the workflow.

    cfg.project_root = fileparts(fileparts(mfilename('fullpath')));
    cfg.static_data_dir = fullfile(cfg.project_root, 'data');

    % External model data and intermediate products.
    cfg.data_root = env_or_default('CMIP6_DATA_ROOT', '<DATA_ROOT>');
    cfg.reference_data_root = env_or_default( ...
        'CMIP6_REFERENCE_DATA_ROOT', '<REFERENCE_DATA_ROOT>');
    cfg.plot_data_dir = env_or_default( ...
        'CMIP6_PLOT_DATA_DIR', fullfile(cfg.data_root, 'PLOT-MAT'));
    cfg.cmfd_vic_file = env_or_default( ...
        'CMIP6_CMFD_VIC_FILE', fullfile(cfg.data_root, 'CMFD_VIC_dbc.mat'));

    % Runtime files and external executables.
    cfg.task_status_file = env_or_legacy( ...
        'CMIP6_TASK_STATUS_FILE', 'CMIP6_TASKS_FILE', ...
        fullfile(cfg.data_root, 'task_status.mat'));
    cfg.vic_executable = env_or_legacy( ...
        'CMIP6_VIC_EXECUTABLE', 'VIC_EXECUTABLE', '<VIC_EXECUTABLE>');
    cfg.routing_executable = env_or_legacy( ...
        'CMIP6_ROUTING_EXECUTABLE', 'ROUTING_EXECUTABLE', '<ROUTING_EXECUTABLE>');
    cfg.routing_results_root = env_or_default( ...
        'CMIP6_ROUTING_RESULTS_ROOT', '<ROUTING_RESULTS_ROOT>');

    % Reference-data files used by the analysis and plotting scripts.
    cfg.cmfd_vas_result_file = fullfile(cfg.reference_data_root, ...
        'CMFDv1.6', 'VAS', 'VAS_Area_Process.mat');
    cfg.wcgi_glacier_file = env_or_legacy( ...
        'CMIP6_WCGI_GLACIER_FILE', 'WCGI_GLACIER_FILE', '<WCGI_GLACIER_FILE>');
    cfg.rgi_area_file = fullfile(cfg.reference_data_root, 'OGGM', 'RGI_Area.mat');
    cfg.oggm_grid_area_file = fullfile( ...
        cfg.reference_data_root, 'OGGM', 'Grid_area.txt');
    cfg.streamflow_observations_file = env_or_legacy( ...
        'CMIP6_STREAMFLOW_OBSERVATIONS_FILE', 'STREAMFLOW_OBSERVATIONS_FILE', ...
        '<STREAMFLOW_OBSERVATIONS_FILE>');
    cfg.streamflow_metadata_file = env_or_legacy( ...
        'CMIP6_STREAMFLOW_METADATA_FILE', 'STREAMFLOW_METADATA_FILE', ...
        '<STREAMFLOW_METADATA_FILE>');
    cfg.oggm_routing_results_dir = fullfile( ...
        cfg.routing_results_root, 'OGGM', 'routing', 'Result');
    cfg.vas_routing_results_dir = fullfile( ...
        cfg.routing_results_root, 'VAS', 'routing', 'Result');

    % Use an explicit anonymous identifier instead of recording a hostname.
    cfg.worker_id = getenv('CMIP6_WORKER_ID');
    if isempty(cfg.worker_id)
        cfg.worker_id = 'anonymous-worker';
    end

    source_dirs = { ...
        'Task', ...
        'DBC_Fun', ...
        'VIC_Fun', ...
        'Analysis_Scripts', ...
        fullfile('Glacier_Scheme', 'OGGM'), ...
        fullfile('Plot', 'lib') ...
    };
    for idx = 1:numel(source_dirs)
        source_dir = fullfile(cfg.project_root, source_dirs{idx});
        if isfolder(source_dir)
            addpath(source_dir);
        end
    end
    if isfolder(cfg.static_data_dir)
        addpath(cfg.static_data_dir);
    end
end

function value = env_or_default(variable_name, default_value)
%ENV_OR_DEFAULT Return an environment variable or a documented default.
    value = getenv(variable_name);
    if isempty(value)
        value = default_value;
    end
end

function value = env_or_legacy(variable_name, legacy_name, default_value)
%ENV_OR_LEGACY Support the previous task-file environment variable name.
    value = getenv(variable_name);
    if isempty(value)
        value = getenv(legacy_name);
    end
    if isempty(value)
        value = default_value;
    end
end
