%% 1. Analyze historical bias-correction results
%% 1.1 Bias-corrected GCM results
clc; clear; close all;
% Locate the shared project configuration independently of the current folder.
script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(script_dir);
addpath(project_root);
cfg = setup_project();
data_root = require_configured_path(cfg.data_root, 'data_root');
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
cmfd_vic_file = require_configured_path(cfg.cmfd_vic_file, 'cmfd_vic_file');
gcmname = {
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
Scenes = "historical";
dates = datetime(1985, 1, 1):datetime(2014, 12, 31);


% Compute CMFD statistics.
load(cmfd_vic_file, 'CMFD');
CMFD = rmfield(CMFD, "dates");
Smean = structfun(@mean, CMFD, 'UniformOutput', false);
fields = fieldnames(Smean);
CMFD_mean = cell2mat(cellfun(@(f) Smean.(f), fields, 'UniformOutput', false));
CMFD_season_mean = SeasonalMean(CMFD, dates);
CMFD_season_10th = SeasonalQuantile(CMFD, dates, 0.1);
CMFD_season_90th = SeasonalQuantile(CMFD, dates, 0.9);
save(fullfile(plot_data_dir, 'CMFD_season.mat'), ...
    'CMFD_season_mean', 'CMFD_season_10th', 'CMFD_season_90th');


% save(fullfile(plot_data_dir, 'CMFD_mean.mat'), 'CMFD_mean');



% Start a parallel pool when parallel processing is desired.
% if isempty(gcp('nocreate'))
% parpool("Processes", 4);
% end


Season_Mean = cell(numel(gcmname), 1);
Season_10th = cell(numel(gcmname), 1);
Season_90th = cell(numel(gcmname), 1);
for ii = 1:numel(gcmname)
    % Read MAT files that may contain differently named structures.
    disp(strcat(char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')), ...
        ': Processing ', gcmname{ii}, '_', Scenes));

    temp = load(fullfile(data_root, gcmname{ii}, 'VIC', Scenes, 'DBC.mat'));
    fd = fieldnames(temp);
    s = temp.(fd{1});

    % Optional calculation of the overall mean.
    % Smean = structfun(@mean, s, 'UniformOutput', false);
    % fields = fieldnames(Smean);
    % gcm_mean{ii} = cell2mat(cellfun( ...
    %     @(f) Smean.(f), fields, 'UniformOutput', false));
    % Compute seasonal statistics.
    Season_Mean{ii} = SeasonalMean(s, dates);
    Season_10th{ii} = SeasonalQuantile(s, dates, 0.1);
    Season_90th{ii} = SeasonalQuantile(s, dates, 0.9);
end
save(fullfile(plot_data_dir, 'GCM_dbc_season.mat'), ...
    'Season_Mean', 'Season_10th', 'Season_90th');


%% 1.2 Raw GCM output
clc; clear; close all;
script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(script_dir);
addpath(project_root);
cfg = setup_project();
data_root = require_configured_path(cfg.data_root, 'data_root');
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
gcmname = {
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
Scenes = "historical";
dates = datetime(1985, 1, 1):datetime(2014, 12, 31);


% Compute seasonal statistics for each raw GCM output.
Season_Mean = cell(numel(gcmname), 1);
Season_10th = cell(numel(gcmname), 1);
Season_90th = cell(numel(gcmname), 1);
for ii = 1:numel(gcmname)
    % Read MAT files that may contain differently named structures.
    disp(strcat(char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')), ...
        ': Processing ', gcmname{ii}, '_', Scenes));

    temp = load(fullfile(data_root, gcmname{ii}, 'GCM_VIC_dbc_pre.mat'), 'GCM_his');
    fd = fieldnames(temp);
    s = temp.(fd{1});
    s = rmfield(s, "dates");

    % % Compute mean
    % Smean = structfun(@mean, s, 'UniformOutput', false);
    % fields = fieldnames(Smean);
    % gcm_mean{ii} = cell2mat(cellfun( ...
    %     @(f) Smean.(f), fields, 'UniformOutput', false));
    Season_Mean{ii} = SeasonalMean(s, dates);
    Season_10th{ii} = SeasonalQuantile(s, dates, 0.1);
    Season_90th{ii} = SeasonalQuantile(s, dates, 0.9);

end
% gcm_mean = reshape(gcm_mean, 12, 4);
% gcm_mean0 = table('Size', [12 4], 'VariableTypes', repmat({'cell'}, 1, 4), ...
% 'VariableNames', {'historical'; 'ssp126'; 'ssp245'; 'ssp585'}, ...
% 'RowNames', { ...
%     'ACCESS-ESM1-5', 'BCC-CSM2-MR', 'CMCC-CM2-SR5', 'CanESM5', ...
%     'MRI-ESM2-0', 'EC-Earth3', 'FGOALS-g3', 'MIROC6', 'ACCESS-CM2', ...
%     'GFDL-ESM4', 'MPI-ESM1-2-HR', 'NorESM2-MM'});
% gcm_mean0.Variables = gcm_mean;
% gcm_mean = gcm_mean0;
save(fullfile(plot_data_dir, 'GCM_dbc0_season.mat'), ...
    'Season_Mean', 'Season_10th', 'Season_90th');
% save(fullfile(plot_data_dir, 'GCM_dbc0_mean.mat'), 'gcm_mean');

function Smean = SeasonalMean(data, dates)
    %SEASONALMEAN Calculate seasonal means for fields in a structure.

    if length(dates) ~= size(data, 1)
        dates(month(dates) == 2 & day(dates) == 29) = [];
    end
    months = month(dates);
    % Season order: spring, summer, autumn, and winter.
    seasonMonths = {[3 4 5], [6 7 8], [9 10 11], [12 1 2]};

    vars = fieldnames(data);
    Smean = struct();

    for v = 1:numel(vars)
        varname = vars{v};
        X = data.(varname); % Time steps by grid points.
        ng = size(X, 2); % Number of grid points.

        % Store four seasonal means for every grid point.
        seasonMat = nan(4, ng);
        for si = 1:4
            mask = ismember(months, seasonMonths{si});
            seasonMat(si, :) = mean(X(mask, :), 1, 'omitnan');
        end

        % Store the results in the output structure.
        Smean.(varname) = seasonMat;
    end
end



function Squantile = SeasonalQuantile(data, dates, p)
    %SEASONALQUANTILE Calculate seasonal quantiles for fields in a structure.
    %
    % Inputs:
    % data  - Structure containing time-by-grid meteorological variables.
    % dates - Datetime vector corresponding to the time dimension.
    % p     - Quantile in the closed interval [0, 1], for example 0.95.
    %
    % Output:
    % Squantile - Structure whose fields are 4-by-grid matrices ordered as
    %             spring, summer, autumn, and winter.

    % --- 1. Input validation ---
    if ~isscalar(p) || p < 0 || p > 1
        error('Input parameter p must be a scalar value between 0 and 1 (quantile).');
    end

    vars = fieldnames(data);
    if isempty(vars)
        Squantile = struct();
        warning('Input data structure is empty.');
        return;
    end

    % --- 2. Date-length check and leap-day handling ---
    data_time_dim = size(data.(vars{1}), 1);
    if length(dates) ~= data_time_dim
        % Attempt to reconcile the dimensions by removing February 29.
        leap_day_mask = (month(dates) == 2 & day(dates) == 29);
        dates(leap_day_mask) = [];

        % The corresponding data rows must already have been removed upstream.
        if any(leap_day_mask) && length(dates) == data_time_dim
            warning(['February 29 was removed from the dates only. ', ...
                'Confirm that the input data were preprocessed in the same way.']);
        elseif length(dates) ~= data_time_dim
            warning(['Removing February 29 did not reconcile the date and data ', ...
                'dimensions. Check the input data.']);
        end
    end

    months = month(dates);

    % Season order: spring, summer, autumn, and winter.
    seasonMonths = {[3 4 5], [6 7 8], [9 10 11], [12 1 2]};

    Squantile = struct();

    for v = 1:numel(vars)
        varname = vars{v};
        X = data.(varname); % Time by grid point.
        % ng = size(X, 2); % Number of grid points.

        % Seasonal quantile result matrix (four seasons by grid point).
        seasonMat = nan(4, size(X, 2));

        % --- 3. Vectorized quantile calculation ---
        for si = 1:4
            % Select data for the current season.
            month_mask = ismember(months, seasonMonths{si});
            X_season = X(month_mask, :); % Seasonal samples by grid point.

            % Compute all grid-point quantiles along the time dimension.
            seasonMat(si, :) = prctile(X_season, p * 100, 1);
        end

        % Store the results in the output structure.
        Squantile.(varname) = seasonMat;
    end
end

% gcm_mean = reshape(gcm_mean, 12, 4);
% gcm_mean0 = table('Size', [12 4], 'VariableTypes', repmat({'cell'}, 1, 4), ...
% 'VariableNames', {'historical'; 'ssp126'; 'ssp245'; 'ssp585'}, ...
% 'RowNames', { ...
%     'ACCESS-ESM1-5', 'BCC-CSM2-MR', 'CMCC-CM2-SR5', 'CanESM5', ...
%     'MRI-ESM2-0', 'EC-Earth3', 'FGOALS-g3', 'MIROC6', 'ACCESS-CM2', ...
%     'GFDL-ESM4', 'MPI-ESM1-2-HR', 'NorESM2-MM'});
% gcm_mean0.Variables = gcm_mean;
% gcm_mean = gcm_mean0;
% save(fullfile(plot_data_dir, 'GCM_dbc_mean.mat'), 'gcm_mean');


%% 2.1 Annual meteorological time series for each sub-basin
clc; clear; close all;
script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(script_dir);
addpath(project_root);
cfg = setup_project();
data_root = require_configured_path(cfg.data_root, 'data_root');
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
static_data_dir = require_configured_path(cfg.static_data_dir, 'static_data_dir');
gcmname = {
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
Scenes = ["historical", "ssp126", "ssp245", "ssp585"];

load(fullfile(static_data_dir, 'G_7_new.mat'), 'G_7');
load(fullfile(static_data_dir, 'Grid.mat'), 'G');
[~, G_7_id] = cellfun(@(X) ismembertol(X, G, 'ByRows', true), G_7, 'UniformOutput', false);


% % Optional CMFD reference-data calculation.
% load(cfg.cmfd_vic_file, 'CMFD');
% dates = datetime(1985, 1, 1):datetime(2014, 12, 31);
% CMFD = rmfield(CMFD, "dates");
% % CMFD_meteo_AnnualMean = struct2cell(structfun( ...
% %     @(field) AnnualMean(field, dates), CMFD, 'UniformOutput', false));
% for st = 1:length(G_7_id)
% CMFD_temp.pre = CMFD.pre(:, G_7_id{st});
% CMFD_temp.tmax = CMFD.tmax(:, G_7_id{st});
% CMFD_temp.tmin = CMFD.tmin(:, G_7_id{st});
% CMFD_temp.win = CMFD.win(:, G_7_id{st});
% CMFD_meteo_AnnualMean0(:, st) = struct2cell(structfun( ...
%     @(field) AnnualMean(field, dates), CMFD_temp, ...
%     'UniformOutput', false));
% end
% % Store the CMFD results in a table.
% CMFD_meteo_AnnualMean = table('Size', [4 7], 'VariableTypes', repmat({'cell'}, 1, 7), ...
% 'VariableNames', {'ALL'; 'S2'; 'S3'; 'S4'; 'S5'; 'S6'; 'S7'}, ...
% 'RowNames', {'Pre', 'Tmax', 'Tmin', 'Wind'});
% CMFD_meteo_AnnualMean.Variables = CMFD_meteo_AnnualMean0;
% save(fullfile(plot_data_dir, 'CMFD_meteo_AnnualMean.mat'), ...
%     'CMFD_meteo_AnnualMean', '-mat');


GCM_meteo_AnnualMean0 = repmat( ...
    {cell(4, numel(gcmname))}, numel(Scenes), numel(G_7_id));

for g = 1:numel(gcmname)
    gcm = gcmname{g};
    for s = 1:numel(Scenes)
        Sce = Scenes(s);
        if contains(Sce, 'historical')
            dates = datetime(1985, 1, 1):datetime(2014, 12, 31);
        elseif contains(Sce, 'ssp')
            dates = datetime(2015, 1, 1):datetime(2100, 12, 31);
        end
        file_path = fullfile(data_root, gcm, 'VIC', Sce, 'DBC.mat');
        % Report progress.
        disp(strcat('Processing: ', file_path));

        GCM = loadStructVar(file_path);
        for st = 1:numel(G_7_id)
            GCM_temp.pre = GCM.pre(:, G_7_id{st});
            GCM_temp.tmax = GCM.tmax(:, G_7_id{st});
            GCM_temp.tmin = GCM.tmin(:, G_7_id{st});
            GCM_temp.win = GCM.win(:, G_7_id{st});
            GCM_meteo_AnnualMean0{s, st}(:, g) = struct2cell(structfun( ...
                @(field) AnnualMean(field, dates), GCM_temp, ...
                'UniformOutput', false));
            clear GCM_temp;
        end
    end
end
% Store the results in a table.
GCM_meteo_AnnualMean = table('Size', [4 7], 'VariableTypes', repmat({'cell'}, 1, 7), ...
    'VariableNames', {'ALL'; 'S2'; 'S3'; 'S4'; 'S5'; 'S6'; 'S7'}, ...
    'RowNames', Scenes);
GCM_meteo_AnnualMean.Variables = GCM_meteo_AnnualMean0;

save(fullfile(plot_data_dir, 'GCM_meteo_AnnualMean.mat'), ...
    'GCM_meteo_AnnualMean', '-mat');


function structVar = loadStructVar(file_path)
    % Extract the first variable stored in a MAT file.
    vars = whos('-file', char(file_path));
    varName = vars(1).name;
    % Load and extract the selected variable.
    data = load(file_path, varName);
    structVar = data.(varName);
end


function yearlyRegionMean = AnnualMean(meteoField, time)
    %ANNUALMEAN Calculate a regional annual mean from gridded daily data.

    % Identify the available years.
    years = year(time);
    uniqueYears = unique(years);

    % Initialize the output array.
    numYears = length(uniqueYears);
    numCols = size(meteoField, 2); % Number of grid points.
    annualMeanPerGrid = zeros(numYears, numCols);

    % Compute the annual mean for every grid point.
    for i = 1:numYears
        thisYear = uniqueYears(i);
        idx = years == thisYear; % Select all days in the current year.
        annualMeanPerGrid(i, :) = mean(meteoField(idx, :), 1); % Mean for each grid point.
    end

    % Average over all grid points to obtain the regional annual mean.
    yearlyRegionMean = mean(annualMeanPerGrid, 2);

end


%% 2.2 Changes during two future periods
clc; clear; close all;
script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(script_dir);
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
load(fullfile(plot_data_dir, 'GCM_meteo_AnnualMean.mat'), ...
    'GCM_meteo_AnnualMean');
% Periods: 2021-2050 and 2071-2100.
t = {17:46, 57:86};
Cp = zeros(6, 7);
Cp2 = zeros(6, 7);
% Evaluate every station, scenario, and meteorological variable.
for st = 1:7
    for s = 1:3
        for var = 1:2
            if var == 1
                T = cell2mat( ...
                    GCM_meteo_AnnualMean{s + 1, st}{1}(var, :)) ...
                    - mean(cell2mat( ...
                    GCM_meteo_AnnualMean{1, st}{1}(var, :)));
            else
                T = cell2mat(GCM_meteo_AnnualMean{s + 1, st}{1}(2, :)) ...
                    - mean(cell2mat(GCM_meteo_AnnualMean{1, st}{1}(2, :))) ...
                    + cell2mat(GCM_meteo_AnnualMean{s + 1, st}{1}(3, :)) ...
                    - mean(cell2mat(GCM_meteo_AnnualMean{1, st}{1}(3, :)));
                T = T .* 0.5;
            end
            T = T(t{1}, :);
            if var == 1
                T = T .* 365;
                % T = T .* 100;
            end
            TT = mean(T, 'all');
            TT_std = std(mean(T), 0);
            output_row = 2 * s - 2 + var;
            Cp(output_row, st) = TT;
            Cp2(output_row, st) = TT_std;
        end
    end
end
[rows, cols] = size(Cp);
format_spec = '%.1f ± %.1f';
C = cell(rows, cols);
for i = 1:rows
    for j = 1:cols
        % Format each mean and standard deviation as one string.
        C{i, j} = sprintf(format_spec, Cp(i, j), Cp2(i, j));
    end
end


%% 2.3 Seasonal changes during two future periods
clear; clc; close all;
script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(script_dir);
addpath(project_root);
cfg = setup_project();
static_data_dir = require_configured_path(cfg.static_data_dir, 'static_data_dir');
data_root = require_configured_path(cfg.data_root, 'data_root');
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
seasonal_analysis_dir = fullfile(plot_data_dir, 'seasonal change analysis');
load(fullfile(static_data_dir, 'G_7_new.mat'), 'G_7');
load(fullfile(static_data_dir, 'Grid.mat'), 'G');
gcmname = { ...
    'ACCESS-ESM1-5', 'BCC-CSM2-MR', 'CMCC-CM2-SR5', 'CanESM5', ...
    'MRI-ESM2-0', 'EC-Earth3', 'FGOALS-g3', 'MIROC6', 'ACCESS-CM2', ...
    'GFDL-ESM4', 'MPI-ESM1-2-HR', 'NorESM2-MM'};
Scenes = ["historical", "ssp126", "ssp245", "ssp585"];
% Merge the original regions into upper NX, lower NX, and the full basin.
GG{1} = [G_7{2}; G_7{3}; G_7{7}];
GG{2} = [G_7{4}; G_7{5}; G_7{6}];
GG{3} = G_7{1};
[~, GG_id] = cellfun(@(X) ismembertol(X, G, 'ByRows', true), GG, 'UniformOutput', false);
% % Historical period GCM
% s = 1;
% PT_season = table('Size', [12 3], 'VariableTypes', repmat({'cell'}, 1, 3), ...
% 'VariableNames', {'NX_Lower', 'NX_Upper', 'ALL'}, ...
% 'RowNames', gcmname);
% % Process each climate model.
% for g = 1:12
% scenario_file = char(fullfile( ...
%     data_root, gcmname{g}, 'VIC', Scenes(s), 'DBC.mat'));
% disp(['Processing: ' scenario_file])
% load(scenario_file);
% GCM_his_dbc = rmfield(GCM_his_dbc, "win");
% GCM_his_dbc = struct2cell(GCM_his_dbc);
% GCM_his_dbc = arrayfun( ...
%     @(i) [GCM_his_dbc{1}(:, i), GCM_his_dbc{2}(:, i), ...
%     GCM_his_dbc{3}(:, i)], (1:size(GCM_his_dbc{1}, 2))', ...
%     'UniformOutput', false);
% % Calculate seasonal mean for each interval (above and below NX)
% for gg = 1:length(GG_id)
% tep{g, gg} = seasonal_runoff_mean(GCM_his_dbc, GG_id{gg}, datetime(1985, 1, 1), ...
% datetime(1985, 1, 1), datetime(2014, 12, 31));
% end
% end
% PT_season.Variables = tep;
% save(fullfile(seasonal_analysis_dir, ...
% strcat('PT_season_', Scenes(s), '.mat')), 'PT_season', '-mat');

t1 = [datetime(2021, 1, 1), datetime(2071, 1, 1)];
t2 = [datetime(2050, 12, 31), datetime(2100, 12, 31)];
% Future scenarios.
for t = 1:2
    for s = 2:4
        PT_season = table('Size', [12 3], 'VariableTypes', repmat({'cell'}, 1, 3), ...
            'VariableNames', {'NX_Lower', 'NX_Upper', 'ALL'}, ...
            'RowNames', gcmname);
        tep = cell(12, 3);
        % Process each climate model.
        for g = 1:12
            scenario_file = char(fullfile( ...
                data_root, gcmname{g}, 'VIC', Scenes(s), 'DBC.mat'));
            disp(['Processing: ' scenario_file]);
            load(scenario_file, 'GCM_fut_dbc');
            GCM_fut_dbc = rmfield(GCM_fut_dbc, "win");
            GCM_fut_dbc = struct2cell(GCM_fut_dbc);
            GCM_fut_dbc = arrayfun( ...
                @(i) [GCM_fut_dbc{1}(:, i), GCM_fut_dbc{2}(:, i), ...
                GCM_fut_dbc{3}(:, i)], ...
                (1:size(GCM_fut_dbc{1}, 2))', 'UniformOutput', false);

            % Calculate seasonal means for each selected region.
            for gg = 1:numel(GG_id)
                tep{g, gg} = seasonal_runoff_mean( ...
                    GCM_fut_dbc, GG_id{gg}, datetime(2015, 1, 1), ...
                    t1(t), t2(t));
            end
        end
        PT_season.Variables = tep;
        if ~isfolder(seasonal_analysis_dir)
            mkdir(seasonal_analysis_dir);
        end
        save(fullfile(seasonal_analysis_dir, ...
            strcat('PT_season_', Scenes(s), '_future', num2str(t), '.mat')), ...
            'PT_season', '-mat');
    end
end

% Compare upper NX, lower NX, and the full basin.
clc; clear;
script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(script_dir);
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
seasonal_analysis_dir = fullfile(plot_data_dir, 'seasonal change analysis');
load(fullfile(seasonal_analysis_dir, 'PT_season_historical.mat'), 'PT_season');
a = PT_season.Variables;
Scenes = ["ssp126", "ssp245", "ssp585"];
A1 = cell(6, 3);
S1 = cell(6, 3);
for tt = 1:2
    for s = 1:3
        load(fullfile(seasonal_analysis_dir, ...
            strcat('PT_season_', Scenes(s), '_future', num2str(tt), '.mat')), ...
            'PT_season');

        % Future period.
        b = PT_season.Variables;
        % Relative precipitation change and absolute temperature change.
        AA = cellfun( ...
            @(X, Y) [(Y(:, 1) ./ X(:, 1) - 1) .* 100, ...
            mean(Y(:, [2 3]) - X(:, [2 3]), 2)], ...
            a, b, 'UniformOutput', false);
        % Multi-model ensemble mean and standard deviation.
        for st = 1:3
            output_row = 3 * tt - 3 + s;
            ensemble_data = cell2mat(reshape(AA(:, st), 1, 1, []));
            A1{output_row, st} = mean(ensemble_data, 3)';
            S1{output_row, st} = std(ensemble_data, 0, 3)';
        end
    end
end

A = cell2mat(reshape(cellfun(@(X) X(2, :), A1, 'UniformOutput', false), [], 1));
S = cell2mat(reshape(cellfun(@(X) X(2, :), S1, 'UniformOutput', false), [], 1));


[rows, cols] = size(A);
format_spec = '%.2f ± %.2f';
C = cell(rows, cols);
for i = 1:rows
    for j = 1:cols
        % Format each mean and standard deviation as one string.
        C{i, j} = sprintf(format_spec, A(i, j), S(i, j));
    end
end

function seasonMean = seasonal_runoff_mean(Rcell, idx_sub, t_start, t1, t2)
    % Rcell  : Grid-cell-by-1 cell array; each cell is time-by-3.
    % idx_sub: Grid-point indices for the selected sub-basin.
    % t_start: Start date of the unfiltered data.
    % t1, t2 : Start and end dates of the analysis period.
    %
    % Output:
    % seasonMean(season, component)

    % --- 1. Generate the time series ---
    N = size(Rcell{1}, 1); % All grid points share this time length.
    t = t_start + (0:(N - 1))';

    % --- 2. Time filtering ---
    mask = (t >= t1) & (t <= t2);
    t_sel = t(mask);
    monthNum = month(t_sel);

    % --- 3. Extract sub-basin data and average ---
    nsub = numel(idx_sub);
    Q = zeros(sum(mask), 3, nsub);

    for k = 1:nsub
        cellData = Rcell{idx_sub(k)}; % N × 3
        Q(:, :, k) = cellData(mask, :); % Retain the requested period.
    end

    % Average across grid cells along the third dimension.
    Qmean = mean(Q, 3);
    Q1 = Qmean(:, 1);
    Q2 = Qmean(:, 2);
    Q3 = Qmean(:, 3);

    % --- 4. Compute the seasonal means ---
    seasonMean = zeros(4, 3);
    % Spring: 3–5
    id = monthNum >= 3 & monthNum <= 5;
    seasonMean(1, :) = [mean(Q1(id)), mean(Q2(id)), mean(Q3(id))];

    % Summer: 6–8
    id = monthNum >= 6 & monthNum <= 8;
    seasonMean(2, :) = [mean(Q1(id)), mean(Q2(id)), mean(Q3(id))];

    % Autumn: 9–11
    id = monthNum >= 9 & monthNum <= 11;
    seasonMean(3, :) = [mean(Q1(id)), mean(Q2(id)), mean(Q3(id))];

    % Winter: December-February
    id = (monthNum == 12) | (monthNum <= 2);
    seasonMean(4, :) = [mean(Q1(id)), mean(Q2(id)), mean(Q3(id))];

end


%% 3. Trend analysis
% Historical CMFD period.
clc; clear; close all;
script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(script_dir);
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
load(fullfile(plot_data_dir, 'CMFD_meteo_AnnualMean.mat'), ...
    'CMFD_meteo_AnnualMean');
k = zeros(3, 7);
p = zeros(3, 7);
for st = 1:7
    for var = 1:3
        T = cell2mat(CMFD_meteo_AnnualMean{var, st});
        [p_trend, ~, slope] = MK_trend(T, 0.05);
        k(var, st) = slope;
        p(var, st) = p_trend;
    end
end


% Future period.
clc; clear; close all;
script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(script_dir);
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
load(fullfile(plot_data_dir, 'GCM_meteo_AnnualMean.mat'), ...
    'GCM_meteo_AnnualMean');
% Full period and two subperiods: 2021-2060 and 2061-2100.
t = {1:86, 7:46, 47:86};
k = repmat({zeros(3, 7)}, 1, 3);
sd = repmat({zeros(3, 7)}, 1, 3);
k0 = cell(1, 7);
p0 = cell(1, 7);
% Evaluate every station, scenario, and meteorological variable.
for st = 1:7
    for s = 1:3
        for var = 1:3
            T = cell2mat(GCM_meteo_AnnualMean{s + 1, st}{1}(var, :));
            T = T(t{1}, :);
            if var == 1
                T = T .* 365;
                model_count = size(T, 2);
                k0{st} = zeros(3, model_count);
                p0{st} = zeros(3, model_count);
            end
            for kk = 1:size(T, 2)
                [p_trend, ~, slope] = MK_trend(T(:, kk), 0.05);
                k0{st}(var, kk) = slope;
                p0{st}(var, kk) = p_trend;
            end
        end
        k{s}(:, st) = mean(k0{st}(:, end), 2);
        sd{s}(:, st) = std(k0{st}, 0, 2);
    end
end
[rows, cols] = size(k{2});
format_spec = '%.2f ± %.2f';
C = repmat({cell(3, cols)}, rows, 1);
for s = 1:3
    for i = 1:rows
        for j = 1:cols
            % Format each mean and standard deviation as one string.
            C{i}{s, j} = sprintf(format_spec, k{s}(i, j), sd{s}(i, j));
        end
    end
end

%% 4. Historical mean temperature and precipitation
% Compare (Tmax + Tmin) / 2 with Tmean and summarize precipitation.
clc; clear; close all;
script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(script_dir);
addpath(project_root);
cfg = setup_project();
static_data_dir = require_configured_path(cfg.static_data_dir, 'static_data_dir');
reference_data_root = require_configured_path( ...
    cfg.reference_data_root, 'reference_data_root');
soil_file = fullfile(static_data_dir, 'soil_veg', 'soil.txt');
A = readmatrix(soil_file, 'Range', 'A2');
temp_bias = A(:, end)';
prcp_fac = A(:, 56)';

temperature_data_dir = fullfile( ...
    reference_data_root, 'CMFDv1.6', 'Data', 'tmean');
precipitation_data_dir = fullfile( ...
    reference_data_root, 'CMFDv1.6', 'Data', 'pre');
temperature_files = dir(fullfile(temperature_data_dir, '*.mat'));
precipitation_files = dir(fullfile(precipitation_data_dir, '*.mat'));
Tmean = [];
Pre = [];
% File lengths are discovered at load time, so concatenation remains dynamic.
for f = 1:numel(temperature_files)
    tmean_data = load( ...
        fullfile(temperature_data_dir, temperature_files(f).name), 'Var');
    Tmean = [Tmean; tmean_data.Var - 273.15 + temp_bias]; %#ok<AGROW>
    precipitation_data = load( ...
        fullfile(precipitation_data_dir, precipitation_files(f).name), 'Var');
    Pre = [Pre; precipitation_data.Var .* prcp_fac]; %#ok<AGROW>
end


% Map grid points to each sub-basin.
load(fullfile(static_data_dir, 'G_7_new.mat'), 'G_7');
load(fullfile(static_data_dir, 'Grid.mat'), 'G');
[~, G_7_id] = cellfun( ...
    @(X) ismembertol(X, G, 'ByRows', true), ...
    G_7, 'UniformOutput', false);

pp = zeros(1, numel(G_7_id));
tt = zeros(1, numel(G_7_id));
for g = 1:numel(G_7_id)
    pp(g) = mean(Pre(:, G_7_id{g}), 'all') .* 365 * 24;
    tt(g) = mean(Tmean(:, G_7_id{g}), 'all');
end
% Diagnostic check: the S2 mean temperature is expected to be about 8 degrees C.

% Calculate mean elevation for each sub-basin.
Elev = A(:, 22);
ee = zeros(1, numel(G_7_id));
for g = 1:numel(G_7_id)
    ee(g) = mean(Elev(G_7_id{g}));
end
