function par_divide(PATH, nruns)
%PAR_DIVIDE Prepare or remove parallel VIC input and batch files.
%   PAR_DIVIDE(PATH, NRUNS) divides the soil parameter file into NRUNS
%   groups and creates matching VIC global and Windows batch files. Passing
%   zero removes previously generated parallel files.

    PATH = char(PATH);
    cfg = paths();

    % Remove previously generated batch files.
    D = dir(fullfile(PATH, 'bat', 'VIC_p*.bat'));
    for de = 1:length(D)
        delete(fullfile(D(de).folder, D(de).name));
    end

    if nruns ~= 0
        vic_executable = require_configured_path( ...
            cfg.vic_executable, 'vic_executable');
        vic_global_dir = fullfile(PATH, 'VIC_global');
        for ii = 1:nruns
            batch_file = fullfile( ...
                PATH, 'bat', sprintf('VIC_p%d.bat', ii));
            file_id = fopen(batch_file, 'wt');
            if file_id == -1
                error('par_divide:BatchFileOpenFailed', ...
                    'Could not create VIC batch file: %s', batch_file);
            end
            global_file = sprintf('VIC_global_p%d.txt', ii);
            fprintf(file_id, '@echo off\r\n');
            fprintf(file_id, 'cd /d "%s"\r\n', vic_global_dir);
            fprintf(file_id, '"%s" -g "%s"\r\n', ...
                vic_executable, global_file);
            fclose(file_id);
        end
    end

    load(fullfile(cfg.static_data_dir, 'Grid.mat'), 'G');

    % Remove previously generated soil files.
    D = dir(fullfile(PATH, 'soil_veg', 'soil_p*.txt'));
    for de = 1:length(D)
        delete(fullfile(D(de).folder, D(de).name));
    end

    if nruns ~= 0
        grid_ids = (1:length(G))';
        group_edges = floor(linspace(0, length(G), nruns + 1));
        groups = mat2cell(grid_ids, diff(group_edges), 1);

        parfor ii = 1:nruns
            soil = readmatrix( ...
                fullfile(PATH, 'soil_veg', 'soil.txt'), 'Range', 'A2');
            soil_p = soil(groups{ii}, :);
            soil_file = fullfile( ...
                PATH, 'soil_veg', sprintf('soil_p%d.txt', ii));
            file_id = fopen(soil_file, 'wt');
            for row = 1:size(soil_p, 1)
                for column = 1:size(soil_p, 2)
                    fprintf(file_id, '%g\t', soil_p(row, column));
                end
                fprintf(file_id, '\n');
            end
            fclose(file_id);
        end
    end

    % Remove previously generated VIC global files.
    D = dir(fullfile(PATH, 'VIC_global', 'VIC_global_p*.txt'));
    for de = 1:length(D)
        delete(fullfile(D(de).folder, D(de).name));
    end

    if nruns ~= 0
        source_global_file = fullfile( ...
            PATH, 'VIC_global', 'VIC_global.txt');
        for ii = 1:nruns
            file_id = fopen(source_global_file);
            line_idx = 1;
            new_lines = cell(0, 1);
            while ~feof(file_id)
                new_lines{line_idx, 1} = fgetl(file_id);
                line_idx = line_idx + 1;
            end
            fclose(file_id);

            % Line 162 is the soil-file setting in the archived VIC template.
            new_lines{162} = sprintf( ...
                'SOIL ../soil_veg/soil_p%d.txt \t# Soil parameter file', ii);

            target_global_file = fullfile( ...
                PATH, 'VIC_global', sprintf('VIC_global_p%d.txt', ii));
            output_id = fopen(target_global_file, 'w+');
            for row = 1:(line_idx - 1)
                fprintf(output_id, '%s\n', new_lines{row});
            end
            fclose(output_id);
        end
    end
end
