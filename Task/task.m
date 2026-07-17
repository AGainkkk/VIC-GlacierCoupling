function task(action, customFun, status_file)
%TASK Initialize or reset the shared task pool.
%   TASK('init') creates the default DBC and VIC-OGGM stages.
%   TASK('init', {'DBC', 'VIC_VAS'}) creates a custom stage sequence.
%   TASK('fail2pending') resets failed tasks.
%   TASK('run2pending') resets interrupted tasks.

    if nargin < 3 || isempty(status_file)
        cfg = paths();
        status_file = require_configured_path( ...
            cfg.task_status_file, 'task_status_file');
    end

    if nargin == 0 || (nargin >= 1 && strcmpi(action, 'init'))
        if nargin < 2
            init_tasks([], status_file);
        else
            init_tasks(customFun, status_file);
        end
        fprintf('Initialized task pool: %s\n', status_file);
        return;
    end

    switch lower(action)
        case 'fail2pending'
            fail2pending(status_file);
        case 'run2pending'
            run2pending(status_file);
        otherwise
            error('task:UnknownAction', 'Unknown task action: %s', action);
    end
end

function init_tasks(Fun, status_file)
%INIT_TASKS Create one task for every GCM-scenario combination.
    if nargin < 1 || isempty(Fun)
        Fun = {'DBC', 'VIC_OGGM'};
    end
    if nargin < 2 || isempty(status_file)
        cfg = paths();
        status_file = require_configured_path( ...
            cfg.task_status_file, 'task_status_file');
    else
        cfg = paths();
    end

    data_root = require_configured_path(cfg.data_root, 'data_root');
    gcmname0 = { ...
        'ACCESS-ESM1-5'
        'BCC-CSM2-MR'
        'CMCC-CM2-SR5'
        'CanESM5'
        'MRI-ESM2-0'
        'EC-Earth3'
        'FGOALS-g3'
        'MIROC6'
        'ACCESS-CM2'
        'GFDL-ESM4'
        'MPI-ESM1-2-HR'
        'NorESM2-MM'
    };
    Scenes0 = [ ...
        "historical"
        "ssp126"
        "ssp245"
        "ssp585"
    ];
    gcmname = reshape(repmat(gcmname0, 1, length(Scenes0)), [], 1);
    Scenes = reshape(repmat(Scenes0, 1, length(gcmname0))', [], 1);

    tasks = struct('ID', {}, 'VDir', {}, 'sub_tasks', {}, 'status', {}, ...
        'start_time', {}, 'end_time', {}, 'machine', {});
    for ii = 1:length(gcmname)
        tasks(ii).ID = ii;
        tasks(ii).VDir = fullfile( ...
            data_root, gcmname{ii}, 'VIC', Scenes(ii));
        for s = 1:numel(Fun)
            tasks(ii).sub_tasks(s).ID = s;
            tasks(ii).sub_tasks(s).tasks = Fun{s};
            tasks(ii).sub_tasks(s).status = 'pending';
            tasks(ii).sub_tasks(s).start_time = NaT;
            tasks(ii).sub_tasks(s).end_time = NaT;
        end
        tasks(ii).status = 'pending';
        tasks(ii).start_time = NaT;
        tasks(ii).end_time = NaT;
        tasks(ii).machine = '';
    end
    save(status_file, 'tasks');
end

function fail2pending(status_file)
%FAIL2PENDING Reset tasks and stages that previously failed.
    if nargin < 1 || isempty(status_file)
        cfg = paths();
        status_file = require_configured_path( ...
            cfg.task_status_file, 'task_status_file');
    end

    file = status_file;
    load(file, 'tasks');

    for ii = 1:numel(tasks)
        if strcmp(tasks(ii).status, 'failed')
            tasks(ii).status = 'pending';
            tasks(ii).start_time = NaT;
            tasks(ii).end_time = NaT;
            tasks(ii).machine = '';
        end

        for s = 1:numel(tasks(ii).sub_tasks)
            if strcmp(tasks(ii).sub_tasks(s).status, 'failed')
                tasks(ii).sub_tasks(s).status = 'pending';
                tasks(ii).sub_tasks(s).start_time = NaT;
                tasks(ii).sub_tasks(s).end_time = NaT;
            end
        end
    end

    save(file, 'tasks');
    disp('Reset failed tasks to pending.');
end

function run2pending(status_file)
%RUN2PENDING Reset tasks and stages interrupted while running.
    if nargin < 1 || isempty(status_file)
        cfg = paths();
        status_file = require_configured_path( ...
            cfg.task_status_file, 'task_status_file');
    end

    file = status_file;
    load(file, 'tasks');

    for ii = 1:numel(tasks)
        if strcmp(tasks(ii).status, 'running')
            tasks(ii).status = 'pending';
            tasks(ii).start_time = NaT;
            tasks(ii).end_time = NaT;
            tasks(ii).machine = '';
        end

        for s = 1:numel(tasks(ii).sub_tasks)
            if strcmp(tasks(ii).sub_tasks(s).status, 'running')
                tasks(ii).sub_tasks(s).status = 'pending';
                tasks(ii).sub_tasks(s).start_time = NaT;
                tasks(ii).sub_tasks(s).end_time = NaT;
            end
        end
    end

    save(file, 'tasks');
    disp('Reset running tasks to pending.');
end
