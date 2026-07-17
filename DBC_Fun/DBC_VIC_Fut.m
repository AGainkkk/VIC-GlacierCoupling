function DBC_VIC_Fut(VDir)
%DBC_VIC_FUT Apply daily bias correction to a future GCM scenario.
%   VDIR must follow <DATA_ROOT>/<GCM_NAME>/VIC/<SCENARIO>. The historical GCM
%   preprocessing cache is used as the calibration-period model reference.

    cfg = paths();
    cmfd_file = require_configured_path(cfg.cmfd_vic_file, 'cmfd_vic_file');
    grid_file = fullfile(cfg.static_data_dir, 'Grid.mat');
    [data_root, gcm_name, scenario] = parse_vic_directory(VDir);
    if ~contains(lower(scenario), 'ssp')
        error('DBC_VIC_Fut:InvalidScenario', ...
            'Expected an SSP scenario, but received "%s".', scenario);
    end

    if ~exist(VDir, 'dir')
        mkdir(VDir);
    end

    fprintf('%s: Processing %s_DBC_%s\n', ...
        char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')), ...
        gcm_name, scenario);

    GCM_fut = gcm_fut_pre(gcm_name, scenario, data_root, grid_file);
    GCM_fut_dbc = gcm_fut_dbc( ...
        fullfile(data_root, gcm_name), GCM_fut, cmfd_file);

    save(fullfile(VDir, 'DBC.mat'), 'GCM_fut_dbc', '-v7.3');
    mat2forcing(VDir, GCM_fut_dbc, grid_file);
end

function GCM_fut = gcm_fut_pre(gcm_name, scenario, data_root, grid_file)
%GCM_FUT_PRE Read future variables and extract the target VIC grid.
    Variable_All = ["pr" "sfcWind" "tasmax" "tasmin"];
    Path_var = cell(length(Variable_All), 1);
    for j = 1:length(Variable_All)
        Path_var{j} = fullfile( ...
            data_root, gcm_name, 'Data', Variable_All(j), scenario);
    end

    % Derive the source start year and retain the 2015-2100 projection period.
    A = dir(fullfile(Path_var{1}, '*.mat'));
    D0 = datetime(str2double(A(1).name(4:7)), 1, 1):datetime(2100, 12, 31);
    D_ref = datetime(2015, 1, 1):datetime(2100, 12, 31);

    LAT_RANGE = 27.95:0.1:31.25; % Latitude centers for the source subset.
    LON_RANGE = 81.95:0.1:97.05; % Longitude centers for the source subset.
    load(grid_file, 'G');

    V = cell(4, 1);
    for j = 1:length(Path_var)
        pp = Path_var{j};
        Namelist = dir(fullfile(pp, '*.mat'));
        V{j} = [];
        for k = 1:length(Namelist)
            load(fullfile(pp, Namelist(k).name), 'Var_interp');
            V_temp = [];
            for ii = 1:length(G)
                % Use a tolerance to avoid floating-point coordinate mismatch.
                lat_idx = ismembertol(LAT_RANGE, G(ii, 1), 1e-5);
                lon_idx = ismembertol(LON_RANGE, G(ii, 2), 1e-5);
                V_temp = cat(2, V_temp, ...
                    squeeze(Var_interp(lon_idx, lat_idx, :)));
            end
            V{j} = cat(1, V{j}, V_temp);
        end
    end
    clearvars Var_interp;

    % Align calendars when the source data omit leap days.
    if size(V{1}, 1) ~= length(D0)
        D_ref(month(D_ref) == 2 & day(D_ref) == 29) = [];
        D0(month(D0) == 2 & day(D0) == 29) = [];
    end
    [~, i0, ~] = intersect(D0, D_ref);
    for j = 1:length(V)
        V{j} = V{j}(i0, :);
    end

    GCM_fut.dates = datevec(D_ref);
    GCM_fut.pre = V{1} .* 24 * 3600;
    GCM_fut.win = V{2};
    GCM_fut.tmax = V{3} - 273.15;
    GCM_fut.tmin = V{4} - 273.15;
end

function GCM_fut_dbc = gcm_fut_dbc(PATH_gcm, GCM_fut, cmfd_file)
%GCM_FUT_DBC Correct future GCM variables using historical calibration.
    load(cmfd_file, 'CMFD');

    historical_cache = fullfile(PATH_gcm, 'GCM_VIC_dbc_pre.mat');
    if exist(historical_cache, 'file')
        load(historical_cache, 'GCM_his');
    else
        error('DBC_VIC_Fut:MissingHistoricalCache', ...
            'Historical GCM preprocessing output is missing: %s', ...
            historical_cache);
    end

    % Add leap days when the GCM and reference calendars differ.
    if ~isequal(CMFD.dates, GCM_his.dates)
        dates_noleap = datetime(GCM_his.dates);
        GCM_his.pre = adjust_leap_year_data(dates_noleap, GCM_his.pre);
        GCM_his.win = adjust_leap_year_data(dates_noleap, GCM_his.win);
        GCM_his.tmax = adjust_leap_year_data(dates_noleap, GCM_his.tmax);
        GCM_his.tmin = adjust_leap_year_data(dates_noleap, GCM_his.tmin);

        dates_noleap = datetime(GCM_fut.dates);
        GCM_fut.pre = adjust_leap_year_data(dates_noleap, GCM_fut.pre);
        GCM_fut.win = adjust_leap_year_data(dates_noleap, GCM_fut.win);
        GCM_fut.tmax = adjust_leap_year_data(dates_noleap, GCM_fut.tmax);
        GCM_fut.tmin = adjust_leap_year_data(dates_noleap, GCM_fut.tmin);
    end

    dates = CMFD.dates;
    CMFD = rmfield(CMFD, 'dates');
    GCM_his = rmfield(GCM_his, 'dates');
    dates_fut = datevec(datetime(2015, 1, 1):datetime(2100, 12, 31));
    GCM_fut = rmfield(GCM_fut, 'dates');

    [pre, win, tmax, tmin] = deal(zeros(size(GCM_fut.pre)));
    for ii = 1:size(CMFD.pre, 2)
        CMFD0 = structfun(@(X) X(:, ii), CMFD, 'UniformOutput', false);
        CMFD0.dates = dates;

        GCM_his0 = structfun( ...
            @(X) X(:, ii), GCM_his, 'UniformOutput', false);
        GCM_his0.dates = dates;

        GCM_fut0 = structfun( ...
            @(X) X(:, ii), GCM_fut, 'UniformOutput', false);
        GCM_fut0.dates = dates_fut;

        [~, cor_fut] = test_DBC( ...
            CMFD0, GCM_his0, GCM_fut0, 0.1, 'fut');
        pre(:, ii) = cor_fut.pre;
        win(:, ii) = cor_fut.win;
        tmax(:, ii) = cor_fut.tmax;
        tmin(:, ii) = cor_fut.tmin;
    end

    GCM_fut_dbc.pre = pre;
    GCM_fut_dbc.win = win;
    GCM_fut_dbc.tmax = tmax;
    GCM_fut_dbc.tmin = tmin;
end

function mat2forcing(VDir, GCM_fut_dbc, grid_file)
%MAT2FORCING Write future VIC forcing files for every grid cell.
    load(grid_file, 'G');

    % Preserve the original relative scratch-directory behavior.
    LocalPath = fullfile('..', 'Forcing');
    if ~exist(LocalPath, 'dir')
        mkdir(LocalPath);
    end

    for ii = 1:length(G)
        % Prepend one non-leap-year spin-up period.
        pre = [GCM_fut_dbc.pre(1:365, ii); GCM_fut_dbc.pre(:, ii)];
        win = [GCM_fut_dbc.win(1:365, ii); GCM_fut_dbc.win(:, ii)];
        tmax = [GCM_fut_dbc.tmax(1:365, ii); GCM_fut_dbc.tmax(:, ii)];
        tmin = [GCM_fut_dbc.tmin(1:365, ii); GCM_fut_dbc.tmin(:, ii)];

        filename = strcat( ...
            'data_', num2str(G(ii, 1)), '_', num2str(G(ii, 2)));
        fid = fopen(fullfile(LocalPath, filename), 'w');
        for j = 1:size(pre, 1)
            fprintf(fid, '%.4f %.4f %.4f %.4f\r\n', ...
                pre(j), win(j), tmax(j), tmin(j));
        end
        fclose(fid);
    end

    OutPath = fullfile(VDir, 'Forcing');
    copyfile(LocalPath, OutPath);
end

function adjusted_data = adjust_leap_year_data(dates, data_matrix)
%ADJUST_LEAP_YEAR_DATA Insert missing leap days by linear interpolation.
%   Existing rows are mapped to the complete daily calendar. Each missing
%   February 29 is filled with the mean of February 28 and March 1.

    if numel(dates) ~= size(data_matrix, 1)
        error('DBC_VIC_Fut:CalendarLengthMismatch', ...
            'The date count must match the number of data rows.');
    end

    start_date = min(dates);
    end_date = max(dates);
    full_dates = (start_date:end_date)';
    missing_dates = setdiff(full_dates, dates);
    leap_days = missing_dates( ...
        month(missing_dates) == 2 & day(missing_dates) == 29);

    adjusted_data = NaN(length(full_dates), size(data_matrix, 2));
    num_vars = size(data_matrix, 2);
    [~, loc] = ismember(dates, full_dates);
    adjusted_data(loc, :) = data_matrix;

    for i = 1:length(leap_days)
        leap_date = leap_days(i);
        idx = full_dates == leap_date;
        prev_idx = full_dates == leap_date - days(1);
        next_idx = full_dates == leap_date + days(1);

        for j = 1:num_vars
            prev_val = adjusted_data(prev_idx, j);
            next_val = adjusted_data(next_idx, j);
            adjusted_data(idx, j) = (prev_val + next_val) / 2;
        end
    end
end
