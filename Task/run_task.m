function ME = run_task(status_file)
%RUN_TASK Claim and execute one task from the shared task pool.
%   The function returns false when no pending task remains.

    cfg = paths();
    if nargin < 1 || isempty(status_file)
        status_file = require_configured_path( ...
            cfg.task_status_file, 'task_status_file');
    end
    lock_file = [status_file, '.lock'];
    worker_id = cfg.worker_id;

    ME = true;

    % Claim the next pending task while holding the file lock.
    acquire_lock(lock_file);
    load(status_file, 'tasks');
    idx = find(strcmp({tasks.status}, 'pending'), 1);
    if isempty(idx)
        release_lock(lock_file);
        ME = false;
        return;
    end

    tasks(idx).status = 'running';
    tasks(idx).start_time = datetime('now');
    tasks(idx).machine = worker_id;
    save(status_file, 'tasks');
    release_lock(lock_file);

    % Resolve the configured processing stages in their requested order.
    nSub = numel(tasks(idx).sub_tasks);
    stages = cell(1, nSub);
    for k = 1:nSub
        task_name = tasks(idx).sub_tasks(k).tasks;
        switch task_name
            case 'DBC'
                if contains(tasks(idx).VDir, 'historical')
                    stages{k} = @DBC_VIC_His;
                elseif contains(tasks(idx).VDir, 'ssp')
                    stages{k} = @DBC_VIC_Fut;
                else
                    error('run_task:UnknownScenario', ...
                        'Cannot infer the DBC period from: %s', ...
                        tasks(idx).VDir);
                end
            case 'VIC_OGGM'
                stages{k} = @VIC_OGGM;
            case 'VIC_VAS'
                stages{k} = @VIC_VAS;
            case 'Routing'
                stages{k} = @Routing;
            otherwise
                error('run_task:UnknownStage', ...
                    'Unknown processing stage: %s', task_name);
        end
    end

    for k = 1:nSub
        try
            acquire_lock(lock_file);
            load(status_file, 'tasks');
            if strcmp(tasks(idx).sub_tasks(k).status, 'done')
                release_lock(lock_file);
                continue;
            end

            tasks(idx).sub_tasks(k).status = 'running';
            tasks(idx).sub_tasks(k).start_time = datetime('now');
            save(status_file, 'tasks');
            release_lock(lock_file);

            stages{k}(tasks(idx).VDir);

            acquire_lock(lock_file);
            load(status_file, 'tasks');
            tasks(idx).sub_tasks(k).status = 'done';
            tasks(idx).sub_tasks(k).end_time = datetime('now');
            save(status_file, 'tasks');
            release_lock(lock_file);
        catch err
            warning('run_task:StageFailed', ...
                'Task %d, stage %d failed: %s', idx, k, err.message);

            acquire_lock(lock_file);
            load(status_file, 'tasks');
            tasks(idx).sub_tasks(k).status = 'failed';
            tasks(idx).sub_tasks(k).end_time = datetime('now');
            tasks(idx).status = 'failed';
            tasks(idx).end_time = datetime('now');
            save(status_file, 'tasks');
            release_lock(lock_file);
            return;
        end
    end

    acquire_lock(lock_file);
    load(status_file, 'tasks');
    tasks(idx).status = 'done';
    tasks(idx).end_time = datetime('now');
    save(status_file, 'tasks');
    release_lock(lock_file);
end

function acquire_lock(lock_file)
%ACQUIRE_LOCK Wait until the task-pool lock can be created.
    while exist(lock_file, 'file')
        pause(0.5 + rand());
    end
    file_id = fopen(lock_file, 'w');
    if file_id == -1
        error('run_task:LockCreationFailed', ...
            'Could not create task lock: %s', lock_file);
    end
    fclose(file_id);
end

function release_lock(lock_file)
%RELEASE_LOCK Delete the task-pool lock when it exists.
    if exist(lock_file, 'file')
        delete(lock_file);
    end
end
