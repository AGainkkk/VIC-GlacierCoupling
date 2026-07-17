function VIC_OGGM_AREA_F(PATH, DDF, gcmname, Scenes)
%VIC_OGGM_AREA_F Couple prescribed OGGM glacier area to VIC runoff.
%   PATH is the VIC working directory. DDF contains one degree-day factor
%   per grid point. GCMNAME and SCENES identify the configured OGGM area
%   product. Public argument names are retained for compatibility.

    cfg = paths();
    data_root = require_configured_path(cfg.data_root, 'data_root');
    area_file = fullfile(data_root, gcmname, 'OGGM', ...
        strcat('GRID_AREA_', Scenes, '.mat'));
    load(area_file, 'AREA');
    load(fullfile(cfg.static_data_dir, 'Grid.mat'), 'G');

    lon = [AREA.lon]';
    lat = [AREA.lat]';
    if ~isequal(G, [lat lon])
        error('VIC_OGGM_AREA_F:GridOrderMismatch', ...
            'The OGGM area grid does not match Grid.mat.');
    end

    glacier_yr = double(AREA(1).time(1));
    frac = {AREA.Glacier_Ratio}';
    R_ALL = cell(length(G), 1);

    backup_dir = fullfile(PATH, 'Result', 'Save');
    if ~exist(backup_dir, 'dir')
        mkdir(backup_dir);
    end

    parfor point_id = 1:length(G)
        flux_name = strcat('fluxes_', ...
            num2str(lat(point_id, 1), '%.2f'), '_', ...
            num2str(lon(point_id, 1), '%.2f'));
        backup_file = fullfile(backup_dir, flux_name);
        source_file = fullfile(PATH, 'Result', flux_name);
        if ~exist(backup_file, 'file')
            filename = source_file;
            if any(frac{point_id})
                copyfile(source_file, backup_dir);
            end
        else
            filename = backup_file;
        end

        produce_flow = readmatrix(filename, 'FileType', 'text');
        vic_date = datetime(produce_flow(:, 1:3));
        vic_yr = max(year(vic_date) - glacier_yr + 1, 1);

        runoff = produce_flow(:, 6);
        baseflow = produce_flow(:, 7);
        rainfall = produce_flow(:, 13);
        surfaceT = produce_flow(:, end);
        R_vic = runoff + baseflow;

        % Grids without glaciers retain their original VIC runoff.
        if ~any(frac{point_id})
            R_ALL{point_id} = [ ...
                zeros(size(R_vic)), zeros(size(R_vic)), R_vic]; %#ok<PFOUS>
            continue;
        end

        meltflow = zeros(length(surfaceT), 1);
        meltflow(surfaceT > 0) = ...
            DDF(point_id) .* surfaceT(surfaceT > 0);
        G_flow = rainfall + meltflow;
        f = frac{point_id}(vic_yr(:));
        R_ALL{point_id} = [ ...
            f .* rainfall, f .* meltflow, (1 - f) .* R_vic];
        R_all = f .* G_flow + (1 - f) .* R_vic;

        % Replace surface runoff while retaining the VIC baseflow column.
        runoff = R_all - baseflow;
        runoff(runoff < 0) = 0;
        produce_flow(:, 6) = runoff;
        if any(isnan(produce_flow), 'all')
            error('VIC_OGGM_AREA_F:NaNFlux', ...
                'Modified fluxes contain NaN values at grid [%s].', ...
                num2str(G(point_id, :)));
        end

        file_id = fopen(source_file, 'w');
        file_format = [ ...
            '%s\t %s %s %.4f %.4f %.4f %.4f %.4f %.4f %.4f ', ...
            '%.4f %.4f %.4f %.4f %.4f\r\n'];
        for row = 1:length(runoff)
            fprintf(file_id, file_format, ...
                num2str(produce_flow(row, 1), '%4d'), ...
                num2str(produce_flow(row, 2), '%02d'), ...
                num2str(produce_flow(row, 3), '%02d'), ...
                produce_flow(row, 4:end));
        end
        fclose(file_id);
    end

    save(fullfile(PATH, 'R_ALL.mat'), 'R_ALL');
end
