function Routing(VDir)
%ROUTING Run the routing model for one GCM scenario.
%   VDIR must follow <DATA_ROOT>/<GCM_NAME>/VIC/<SCENARIO>. The routing
%   template is copied from <DATA_ROOT>/Routing_DIR/<SCENARIO> before
%   execution.

    cfg = paths();
    routing_executable = require_configured_path( ...
        cfg.routing_executable, 'routing_executable');
    [data_root, gcm_name, scenario] = parse_vic_directory(VDir);

    routing_dir = fullfile(data_root, gcm_name, 'VIC', scenario, 'Routing');
    if isfolder(routing_dir)
        rmdir(routing_dir, 's');
    end
    copyfile(fullfile(data_root, 'Routing_DIR', scenario), routing_dir);
    fprintf('Processing routing directory: %s\n', routing_dir);

    batch_file = fullfile(routing_dir, 'rout.bat');
    file_id = fopen(batch_file, 'wt');
    if file_id == -1
        error('Routing:BatchFileOpenFailed', ...
            'Could not create routing batch file: %s', batch_file);
    end
    fprintf(file_id, '@echo off\r\n');
    fprintf(file_id, 'cd /d "%s"\r\n', routing_dir);
    fprintf(file_id, '"%s" "%s"\r\n', routing_executable, 'rout.inp');
    fclose(file_id);

    [status, command_output] = system(sprintf('"%s"', batch_file));
    if status ~= 0
        error('Routing:ExecutionFailed', ...
            'Routing failed for %s: %s', routing_dir, command_output);
    end
end
