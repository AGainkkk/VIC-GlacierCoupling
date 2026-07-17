function VIC_VAS(VDir)
%VIC_VAS Run VIC with the VAS dynamic-glacier scheme.
%   VDIR must follow <DATA_ROOT>/<GCM_NAME>/VIC/<SCENARIO>. The current
%   directory remains the VIC scratch workspace to preserve the archived
%   workflow.

    [data_root, gcm_name, scenario] = parse_vic_directory(VDir);
    PATH = pwd;

    pool = gcp('nocreate');
    if ~isempty(pool)
        nruns = pool.NumWorkers * 5;
    else
        nruns = 1;
    end

    % Copy the scenario template and corrected forcing into the workspace.
    copyfile(fullfile( ...
        data_root, 'VIC_DIR', scenario, 'VIC_global'), ...
        fullfile(PATH, 'VIC_global'), 'f');
    copyfile(fullfile(VDir, 'Forcing'), fullfile(PATH, 'Forcing'));
    par_divide(PATH, nruns);

    fprintf('%s: Processing %s_VIC_%s\n', ...
        char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')), ...
        gcm_name, scenario);

    if nruns ~= 1
        parfor ii = 1:nruns
            run_vic_batch(PATH, ii);
        end
    else
        run_vic_batch(PATH, 1);
    end

    backup_dir = fullfile(PATH, 'Result', 'Save');
    if exist(backup_dir, 'dir')
        rmdir(backup_dir, 's');
    end

    divide_runoff(PATH);

    if strcmpi(scenario, 'historical')
        start_dynamic_year = 2000;
    elseif contains(lower(scenario), 'ssp')
        start_dynamic_year = 2015;
    else
        error('VIC_VAS:InvalidScenario', ...
            'Expected historical or SSP scenario, but received "%s".', ...
            scenario);
    end

    soil = readmatrix( ...
        fullfile(PATH, 'soil_veg', 'soil.txt'), 'Range', 'A2');
    DDF = soil(:, 55);
    load(fullfile(PATH, 'VAS_Para.mat'), 'VAS_Para');
    VIC_VAS_AREA_F( ...
        PATH, DDF, gcm_name, scenario, VAS_Para, start_dynamic_year);

    load(fullfile(PATH, 'R_ALL.mat'), 'R_ALL');
    load(fullfile(PATH, 'R_VIC.mat'), 'R_VIC');
    R = cell(length(R_ALL), 1);
    for point_id = 1:length(R_ALL)
        R_VIC{point_id} = round(R_VIC{point_id}, 4);
        R_VIC{point_id}(R_VIC{point_id} == 0) = eps;
        R_VIC{point_id} = R_VIC{point_id} ...
            ./ sum(R_VIC{point_id}, 2) .* R_ALL{point_id}(:, 3);
        R{point_id} = [ ...
            R_VIC{point_id}(:, 2) + R_ALL{point_id}(:, 1), ...
            R_VIC{point_id}(:, 1), R_ALL{point_id}(:, 2)];
        assert(~any(isnan(R{point_id}), 'all'), ...
            'VIC_VAS:NaNRunoff', ...
            'Merged runoff contains NaN values at grid %d.', point_id);
    end
    clearvars R_VIC R_ALL;
    save(fullfile(PATH, 'R.mat'), 'R');

    par_divide(PATH, 0);

    % Keep VAS products separate from other scenario outputs.
    vas_output_dir = fullfile(VDir, 'VAS');
    if ~exist(vas_output_dir, 'dir')
        mkdir(vas_output_dir);
    end
    copyfile(fullfile(PATH, 'Result'), fullfile(vas_output_dir, 'Result'));
    copyfile(fullfile(PATH, 'R_ALL.mat'), vas_output_dir);
    copyfile(fullfile(PATH, 'R_VIC.mat'), vas_output_dir);
    copyfile(fullfile(PATH, 'R.mat'), vas_output_dir);
    copyfile(fullfile(PATH, 'VAS_Area_Process.mat'), vas_output_dir);

    fprintf('%s: Completed %s_VIC_%s\n', ...
        char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')), ...
        gcm_name, scenario);
end

function run_vic_batch(work_dir, run_id)
%RUN_VIC_BATCH Execute one generated VIC batch file.
    batch_file = fullfile(work_dir, 'bat', sprintf('VIC_p%d.bat', run_id));
    [status, command_output] = system(sprintf('"%s"', batch_file));
    if status ~= 0
        error('VIC_VAS:ExecutionFailed', ...
            'VIC batch %d failed: %s', run_id, command_output);
    end
end
