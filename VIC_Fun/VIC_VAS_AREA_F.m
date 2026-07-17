function VIC_VAS_AREA_F( ...
        PATH, DDF, gcmname, Scenes, VAS_Para, start_dynamic_year)
%VIC_VAS_AREA_F Couple dynamic VAS glacier evolution to VIC runoff.
%   PATH is the VIC working directory. DDF contains one degree-day factor
%   per grid point. GCMNAME and SCENES identify the model scenario, and
%   VAS_PARA contains one [c, p] parameter pair per grid point.
%
%   START_DYNAMIC_YEAR is optional and defaults to 2000. The function
%   updates PATH/Result/fluxes_* and writes VAS_Area_Process.mat and
%   R_ALL.mat beneath PATH. Public argument names are retained for
%   compatibility with the archived workflow.

    if nargin < 5 || nargin > 6
        error('VIC_VAS_AREA_F:InvalidInputCount', ...
            ['Usage: VIC_VAS_AREA_F(PATH, DDF, gcmname, Scenes, ', ...
             'VAS_Para, [start_dynamic_year])']);
    end
    if nargin == 5
        start_dynamic_year = 2000;
    end

    cfg = paths();
    data_root = require_configured_path(cfg.data_root, 'data_root');
    load(fullfile(cfg.static_data_dir, 'Grid.mat'), 'G');

    % Select the initial glacier fraction for the requested scenario.
    if strcmpi(Scenes, 'historical')
        area_file = require_configured_path(cfg.rgi_area_file, 'rgi_area_file');
        load(area_file, 'AREA');
    elseif contains(lower(Scenes), 'ssp')
        area_file = fullfile(data_root, gcmname, 'VIC', 'historical', ...
            'VAS', 'VAS_Area_Process.mat');
        load(area_file, 'VAS_Result');
        AREA = VAS_Result;
    else
        error('VIC_VAS_AREA_F:InvalidScenario', ...
            'Expected historical or SSP scenario, but received "%s".', ...
            Scenes);
    end
    frac_init = cellfun( ...
        @(X) X(end), {AREA.Glacier_Ratio}', 'UniformOutput', false);

    lon = [AREA.lon]';
    lat = [AREA.lat]';
    if ~isequal(G, [lat lon])
        error('VIC_VAS_AREA_F:GridOrderMismatch', ...
            'The glacier-area grid does not match Grid.mat.');
    end

    % Convert absolute grid area from m2 to km2.
    grid_area_file = fullfile(PATH, 'Grid_area.txt');
    Full_Grid_Area = readmatrix(grid_area_file, 'Range', 'C:C') ./ 1e6;

    Ngrids = length(G);
    R_ALL = cell(Ngrids, 1);
    VAS_frac_cells = cell(Ngrids, 1);
    VAS_years_cells = cell(Ngrids, 1);

    % Backups provide immutable inputs during parallel flux-file updates.
    backup_dir = fullfile(PATH, 'Result', 'Save');
    if ~exist(backup_dir, 'dir')
        mkdir(backup_dir);
    end

    parfor point_id = 1:Ngrids
        lat_str = num2str(lat(point_id, 1), '%.2f');
        lon_str = num2str(lon(point_id, 1), '%.2f');
        flux_name = strcat('fluxes_', lat_str, '_', lon_str);
        backup_file = fullfile(backup_dir, flux_name);
        source_file = fullfile(PATH, 'Result', flux_name);

        if ~exist(backup_file, 'file') && any(frac_init{point_id})
            copyfile(source_file, backup_dir);
        end

        if exist(backup_file, 'file')
            produce_flow = readmatrix(backup_file, 'FileType', 'text');
        else
            produce_flow = readmatrix(source_file, 'FileType', 'text');
        end

        vic_date = datetime(produce_flow(:, 1:3));
        unique_years = unique(year(vic_date));
        first_year = unique_years(1);
        year_idx_for_timesteps = year(vic_date) - first_year + 1;

        runoff = produce_flow(:, 6);
        baseflow = produce_flow(:, 7);
        rainfall = produce_flow(:, 13);
        surfaceT = produce_flow(:, end);
        R_vic = runoff + baseflow;

        % Grids without glaciers retain their original VIC runoff.
        if ~any(frac_init{point_id})
            R_ALL{point_id} = [ ...
                zeros(size(R_vic)), zeros(size(R_vic)), R_vic]; %#ok<PFOUS>
            VAS_frac_cells{point_id} = zeros(length(unique_years), 1);
            VAS_years_cells{point_id} = unique_years;
            continue;
        end

        % Compute potential ice melt at every time step.
        ddf_val = DDF(point_id);
        meltflow = zeros(length(surfaceT), 1);
        positive_temperature = surfaceT > 0;
        meltflow(positive_temperature) = ...
            ddf_val .* surfaceT(positive_temperature);
        G_flow = rainfall + meltflow;

        c_para = VAS_Para(point_id, 1);
        p_para = VAS_Para(point_id, 2); %#ok<PFBNS>
        f_init = frac_init{point_id}(1);

        grid_area_km2 = Full_Grid_Area(point_id);
        Gla = struct('area', 0, 'volume', 0);
        Gla.area = f_init * grid_area_km2;
        Gla.volume = c_para * (Gla.area ^ p_para);

        NumYears = length(unique_years);
        f_history = zeros(NumYears, 1);
        final_runoff = zeros(size(runoff));

        for y_idx = 1:NumYears
            current_year = unique_years(y_idx);
            current_steps = year(vic_date) == current_year;

            if current_year < start_dynamic_year
                f_current = f_init;
            else
                f_current = Gla.area / grid_area_km2;
            end
            f_current = min(max(f_current, 0), 1);
            f_history(y_idx) = f_current;

            % Blend glacier and non-glacier runoff using the annual fraction.
            G_flow_year = G_flow(current_steps);
            R_vic_year = R_vic(current_steps);
            baseflow_year = baseflow(current_steps);
            R_all_year = f_current .* G_flow_year ...
                + (1 - f_current) .* R_vic_year;
            runoff_year = R_all_year - baseflow_year;
            runoff_year(runoff_year < 0) = 0;
            final_runoff(current_steps) = runoff_year;

            % Update glacier state after each dynamic simulation year.
            if current_year >= start_dynamic_year
                snow_year_sum = sum(produce_flow(current_steps, 14));
                melt_year_sum = sum(meltflow(current_steps));
                VASparams_local = struct( ...
                    'c', c_para, 'p', p_para, 'mm2km3', 1e-6);
                [~, Gla] = update_GlacierVAS_Internal( ...
                    Gla, snow_year_sum, melt_year_sum, VASparams_local);
            end
        end

        % Map annual glacier fractions back to daily time steps.
        year_idx_for_timesteps(year_idx_for_timesteps < 1) = 1;
        year_idx_for_timesteps(year_idx_for_timesteps > NumYears) = NumYears;
        f_day = f_history(year_idx_for_timesteps);
        R_ALL{point_id} = [ ...
            f_day .* rainfall, f_day .* meltflow, (1 - f_day) .* R_vic];

        produce_flow(:, 6) = final_runoff;
        if any(isnan(produce_flow), 'all')
            error('VIC_VAS_AREA_F:NaNFlux', ...
                'Modified fluxes contain NaN values at grid [%s].', ...
                num2str(G(point_id, :)));
        end

        file_id = fopen(source_file, 'w');
        file_format = [ ...
            '%s\t %s %s %.4f %.4f %.4f %.4f %.4f %.4f %.4f ', ...
            '%.4f %.4f %.4f %.4f %.4f\r\n'];
        for row = 1:size(produce_flow, 1)
            fprintf(file_id, file_format, ...
                num2str(produce_flow(row, 1), '%4d'), ...
                num2str(produce_flow(row, 2), '%02d'), ...
                num2str(produce_flow(row, 3), '%02d'), ...
                produce_flow(row, 4:end));
        end
        fclose(file_id);

        VAS_frac_cells{point_id} = f_history;
        VAS_years_cells{point_id} = unique_years;
    end

    % Preserve the archived Ngrids-by-1 structure and field names.
    valid_idx = find(~cellfun(@isempty, VAS_years_cells), 1);
    Year_List = VAS_years_cells{valid_idx};
    start_year = Year_List(1);
    VAS_Result = struct( ...
        'lat', cell(Ngrids, 1), ...
        'lon', cell(Ngrids, 1), ...
        'time', cell(Ngrids, 1), ...
        'Glacier_Ratio', cell(Ngrids, 1));

    for k = 1:Ngrids
        VAS_Result(k).lat = lat(k);
        VAS_Result(k).lon = lon(k);
        VAS_Result(k).time = start_year;
        if ~isempty(VAS_frac_cells{k})
            fraction_history = VAS_frac_cells{k}(:);
            if all(fraction_history == 0)
                VAS_Result(k).Glacier_Ratio = 0;
            else
                VAS_Result(k).Glacier_Ratio = fraction_history;
            end
        else
            VAS_Result(k).Glacier_Ratio = 0;
        end
    end

    save(fullfile(PATH, 'VAS_Area_Process.mat'), 'VAS_Result');
    save(fullfile(PATH, 'R_ALL.mat'), 'R_ALL');
end

function [Melt_out, G] = update_GlacierVAS_Internal( ...
        G, Snowfall, Melt, VASparams)
%UPDATE_GLACIERVAS_INTERNAL Update glacier volume and area for one year.
%   Volume change follows annual snowfall minus melt, converted from
%   millimeters over glacier area to cubic kilometers. The VAS power-law
%   relation then maps positive volume back to area.

    dV = (Snowfall - Melt) * G.area * VASparams.mm2km3;
    if G.volume + dV > 0
        G.volume = G.volume + dV;
    else
        G.volume = 0;
    end

    if G.volume > 0
        S_new = (G.volume / VASparams.c)^(1 / VASparams.p);
    else
        S_new = 0;
    end
    G.area = max(0, S_new);
    Melt_out = Melt;
end
