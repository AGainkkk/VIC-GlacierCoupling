%% 1. Statistics for partitioned runoff components
clear; clc; close all;
% Locate the shared project configuration independently of the current folder.
script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(script_dir);
addpath(project_root);
cfg = setup_project();
data_root = require_configured_path(cfg.data_root, 'data_root');
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
static_data_dir = require_configured_path(cfg.static_data_dir, 'static_data_dir');
gcmname = {'ACCESS-ESM1-5', 'BCC-CSM2-MR', 'CMCC-CM2-SR5', 'CanESM5', ...
    'MRI-ESM2-0', 'EC-Earth3', 'FGOALS-g3', 'MIROC6', 'ACCESS-CM2', ...
    'GFDL-ESM4', 'MPI-ESM1-2-HR', 'NorESM2-MM'};
Scenes = ["historical", "ssp126", "ssp245", "ssp585"];
scenario_dirs = cell(length(gcmname) * length(Scenes), 1);
ii = 1;
for p = 1:length(gcmname)
    for s = 1:length(Scenes)
        % Select the VAS output path. Replace 'VAS' with 'OGGM' when needed.
        scenario_dirs{ii} = char(fullfile(data_root, gcmname{p}, 'VIC', Scenes(s), 'VAS'));
        ii = ii + 1;
    end
end
% % Example VAS input:
% load(fullfile(data_root, 'ACCESS-ESM1-5', 'VIC', 'ssp126', 'VAS', ...
%     'VAS_Area_Process.mat'), 'VAS_Result');
% % Example OGGM input:
% load(fullfile(data_root, 'ACCESS-ESM1-5', 'OGGM', ...
%     'GRID_AREA_ssp126.mat'), 'AREA');
% % Compare Glacier_Ratio for the same grid point.
% a = cellfun(@(X, Y) X - Y, {AREA.Glacier_Ratio}', ...
%     {VAS_Result.Glacier_Ratio}', 'UniformOutput', false);
% a = a(G_7_id{4});
% mean(cell2mat(a(cellfun(@any, a))'), 2)
%
% load(fullfile(plot_data_dir, 'OGGM', 'R_year_ssp245.mat'));
% total_o = cell2mat(cellfun(@(X) X(:, 3), R_year{:, "NX"}', 'UniformOutput', false));
% load(fullfile(plot_data_dir, 'VAS', 'R_year_ssp245.mat'));
% total_v = cell2mat(cellfun(@(X) X(:, 3), R_year{:, "NX"}', 'UniformOutput', false));
%
% mean(total_v - total_o, 2)
%
% isequal(total_v, total_o)


%% 1.1 Merge R_VIC and R_ALL
for p = 1:48
    if ~exist(fullfile(scenario_dirs{p}, 'R_VIC.mat'), 'file')
        continue;
    end
    disp(strcat('Processing: ', scenario_dirs{p}));
    load(fullfile(scenario_dirs{p}, 'R_ALL.mat'), 'R_ALL');
    load(fullfile(scenario_dirs{p}, 'R_VIC.mat'), 'R_VIC');
    R = cell(length(R_ALL), 1);
    for pt = 1:length(R_ALL)
        % Partition VIC runoff into snowmelt and rainfall components.
        R_VIC{pt} = round(R_VIC{pt}, 4);
        R_VIC{pt}(R_VIC{pt} == 0) = eps;
        R_VIC{pt} = R_VIC{pt} ./ sum(R_VIC{pt}, 2) .* R_ALL{pt}(:, 3);
        % Assemble total runoff by component.
        % Column order: rainfall, snowmelt, and glacier runoff.
        R{pt} = [R_VIC{pt}(:, 2) + R_ALL{pt}(:, 1), ...
            R_VIC{pt}(:, 1), R_ALL{pt}(:, 2)];
        assert(~any(isnan(R{pt}), 'all'), ...
            'Merged runoff contains NaN values.');
    end
    clearvars R_VIC R_ALL;
    save(fullfile(scenario_dirs{p}, 'R.mat'), 'R');
end

% 1.2 Calculate annual and seasonal runoff summaries.
% Import the grid definitions.
load(fullfile(static_data_dir, 'G_7_new.mat'), 'G_7');
load(fullfile(static_data_dir, 'Grid.mat'), 'G');
% Create grid-index mappings for each sub-basin.
[~, G_7_id] = cellfun(@(X) ismembertol(X, G, 'ByRows', true), G_7, 'UniformOutput', false);

% Start a process-based parallel pool if one is not already running.
if isempty(gcp('nocreate'))
    parpool("Processes", 5);
end

for s = 1:length(Scenes)
    Sce = Scenes(s);

    % Define the time series.
    if contains(Sce, 'historical')
        dates = datetime(1984, 1, 1):datetime(2014, 12, 31);
    elseif contains(Sce, 'ssp')
        dates = datetime(2014, 1, 1):datetime(2100, 12, 31);
    else
        continue;
    end
    y = unique(year(dates));
    nyear = length(y) - 1; % The first year is skipped.

    % Find paths that match the current scenario.
    matched_idx = find(contains(scenario_dirs, Sce));
    nfiles = length(matched_idx);

    % Initialize the output while preserving the original table structure.
    R_year = table('Size', [12 7], 'VariableTypes', repmat({'cell'}, 1, 7), ...
        'VariableNames', {'ALL'; 'S2'; 'S3'; 'S4'; 'S5'; 'S6'; 'S7'}, ...
        'RowNames', gcmname);
    % R_season = R_year;

    resultsCell = cell(nfiles, 7);

    % Process each model in parallel.
    parfor ii = 1:nfiles
        p = matched_idx(ii);
        data = load(fullfile(scenario_dirs{p}, 'R.mat'), 'R'); %#ok<PFBNS>
        R_data = data.R;

        % Calculate annual runoff for each interval.
        for j = 1:7
            % Use the local function to calculate annual runoff.
            R_year0 = cellfun(@(X) mean_year(dates, X), R_data(G_7_id{j})', ...
                'UniformOutput', false); %#ok<PFBNS>

            % Preallocate the result matrix.
            tmp = zeros(nyear, 4);

            % Combine each component across grid cells and compute its mean.
            for v = 1:3
                % Combine the selected component across grid cells and average by year.
                tmp(:, v) = mean(cell2mat(cellfun(@(X) X(:, v), R_year0, ...
                    'UniformOutput', false)), 2);
            end
            % Store total runoff in column 4.
            tmp(:, 4) = sum(tmp(:, 1:3), 2);

            resultsCell{ii, j} = tmp;
        end
    end

    % Merge intermediate results into R_year.
    R_year.Variables = resultsCell;

    % Save the annual summaries.
    save(fullfile(plot_data_dir, 'VAS', strcat('R_year_', Sce, '.mat')), ...
        'R_year', '-mat');
end



% Extract annual runoff.
function R_year = mean_year(dates, R)
    y = unique(year(dates));
    nyear = length(y) - 1;
    nvars = size(R, 2);
    R_year = zeros(nyear, nvars);

    yr = year(dates);
    for j = 1:nyear
        idx = (yr == y(j + 1));
        R_year(j, :) = sum(R(idx, :), 1, 'omitnan');
    end
end


% Reusable helper for external seasonal time-series preprocessing.
function R_season = mean_season(dates, R) %#ok<DEFNU>
    % Output size: [number of years, four seasons, number of variables].
    % Season order: DJF, MAM, JJA, and SON. The first DJF contains only
    % January-February because the preceding December is unavailable.
    years = unique(year(dates));
    numYears = numel(years);
    numVars = size(R, 2);
    R_season = nan(numYears - 1, 4, numVars);

    m = month(dates);
    y = year(dates);

    for i = 1:numYears - 1
        thisYear = years(i + 1);

        % DJF: previous December plus the current January-February.
        if i == 1
            % First year DJF uses only Jan-Feb of the current year
            idxDJF = (y == thisYear & ismember(m, [1 2]));
        else
            idxDJF = (y == thisYear & ismember(m, [1 2])) | (y == thisYear - 1 & m == 12);
        end
        % MAM: March-May of the current year.
        idxMAM = (y == thisYear & ismember(m, [3 4 5]));
        % JJA: June-August of the current year.
        idxJJA = (y == thisYear & ismember(m, [6 7 8]));
        % SON: September-November of the current year.
        idxSON = (y == thisYear & ismember(m, [9 10 11]));

        % Vectorized calculation for all variables.
        if i == 1
            R_season(i, 1, :) = mean(R(idxDJF, :), 1, 'omitnan') .* 90;
        else
            R_season(i, 1, :) = sum(R(idxDJF, :), 1, 'omitnan');
        end
        R_season(i, 2, :) = sum(R(idxMAM, :), 1, 'omitnan');
        R_season(i, 3, :) = sum(R(idxJJA, :), 1, 'omitnan');
        R_season(i, 4, :) = sum(R(idxSON, :), 1, 'omitnan');
    end
end


%% 2.1 Runoff trend analysis
% Historical period.
clear; clc; close all;
% Locate the shared project configuration independently of the current folder.
script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(script_dir);
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
load(fullfile(plot_data_dir, 'VAS', 'R_year_CMFD.mat'), 'R_year');

k = zeros(3, 7);
p = zeros(3, 7);
for st = 1:7
    for var = 1:3
        % T = R_year{st}(:, var);
        T = R_year{st}(:, var) ./ R_year{st}(:, 4) .* 100;
        [p_trend, ~, slope] = MK_trend(T, 0.05);
        k(var, st) = slope .* 10;
        p(var, st) = p_trend;
    end
end


% Future period.
clear; clc; close all;
% Locate the shared project configuration independently of the current folder.
script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(script_dir);
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
Scenes = ["ssp126", "ssp245", "ssp585"];
% Analyze the full period and the 2021-2050 and 2071-2100 subperiods.
t = {1:86, 7:36, 57:86};
k = table('Size', [3 3], 'VariableTypes', repmat({'cell'}, 1, 3), ...
    'VariableNames', {'2015~2100'; '2021~2050'; '2071~2100'}, ...
    'RowNames', Scenes);
sd = k;

% Process each scenario.
for s = 1:3
    % Process each analysis period.
    for tt = 1:3
        load(fullfile(plot_data_dir, 'VAS', strcat('R_year_', Scenes(s), '.mat')), ...
            'R_year');
        k0 = cell(1, 7);
        p0 = cell(1, 7);
        % Process each station.
        for st = 1:7
            n_models = height(R_year);
            k0{st} = zeros(4, n_models);
            p0{st} = zeros(4, n_models);
            for var = 1:4
                % T = cell2mat(cellfun(@(X) X(t{tt}, var) ./ X(t{tt}, 4) .* 100, ...
                %     R_year{:, st}, 'UniformOutput', false)');
                T = cell2mat(cellfun(@(X) X(t{tt}, var), R_year{:, st}, ...
                    'UniformOutput', false)');
                for kk = 1:size(T, 2)
                    [p_trend, ~, slope] = MK_trend(T(:, kk), 0.05);
                    k0{st}(var, kk) = slope;
                    p0{st}(var, kk) = p_trend;
                end
            end
            k{s, tt}{1}(:, st) = mean(k0{st}, 2);
            sd{s, tt}{1}(:, st) = std(k0{st}, 0, 2);
        end
    end
    save(fullfile(plot_data_dir, 'VAS', 'R_trend.mat'), 'k', 'sd');
end


% [rows, cols] = size(k{2});
% format_spec = '%.2f ± %.2f';
% for s = 1:3
%     for i = 1:rows
%         for j = 1:cols
%             % Format each mean and standard deviation as one string.
%             C{i, 1}{s, j} = sprintf(format_spec, k{s}(i, j), sd{s}(i, j));
%         end
%     end
% end


%% 2.2 Runoff change analysis
% Compare the 2021-2050 and 2071-2100 future periods.
clear; clc; close all;
% Locate the shared project configuration independently of the current folder.
script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(script_dir);
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');

Scenes = ["ssp126", "ssp245", "ssp585"];
Periods = ["2021~2050", "2071~2100"];
Stations = ["ALL", "DX", "BM", "NX", "NGS", "LS", "YG"];
Vars = ["Rainfall", "Snowmelt", "Glacier", "Total"];

load(fullfile(plot_data_dir, 'VAS', 'R_year_historical.mat'), 'R_year');
R_year_his = R_year;

% Indices 7:36 represent 2021-2050; 57:86 represent 2071-2100.
t = {7:36, 57:86};

% Initialize output table
% Dimensions: 3 scenarios x 2 periods x 7 stations x 4 variables = 168 rows.
nScenes = length(Scenes);
nPeriods = length(Periods);
nStations = length(Stations);
nVars = length(Vars);

Change = table('Size', [nScenes * nPeriods * nStations * nVars, 5], ...
    'VariableTypes', {'string', 'string', 'string', 'string', 'double'}, ...
    'VariableNames', {'Scenario', 'Period', 'Station', 'Variable', 'Data'});

% Future year vector; index 1 corresponds to 2015.
y_future = 2015:2100;

rowIdx = 1;
for s = 1:nScenes
    load(fullfile(plot_data_dir, 'VAS', strcat('R_year_', Scenes(s), '.mat')), ...
        'R_year');

    for tt = 1:nPeriods

        for st = 1:nStations
            % Compute runoff change (future minus historical).
            T = zeros(numel(t{tt}), nVars);
            historical_cell = R_year_his{1, st};
            T_his = zeros(size(historical_cell{1}, 1), nVars);
            for var = 1:3
                T0 = cell2mat(cellfun(@(X) X(t{tt}, var), R_year{:, st}', ...
                    'UniformOutput', false));
                T_his0 = cell2mat(cellfun(@(X) X(:, var), R_year_his{:, st}', ...
                    'UniformOutput', false));
                T(:, var) = mean(T0, 2);
                T_his(:, var) = mean(T_his0, 2);
            end
            T(:, 4) = sum(T(:, 1:3), 2);
            T_his(:, 4) = sum(T_his(:, 1:3), 2);

            for var = 1:nVars
                Change{rowIdx, 'Scenario'} = Scenes(s);
                Change{rowIdx, 'Period'} = Periods(tt);
                Change{rowIdx, 'Station'} = Stations(st);
                Change{rowIdx, 'Variable'} = Vars(var);
                Change{rowIdx, 'Data'} = mean(T(:, var)) - mean(T_his(:, var));
                rowIdx = rowIdx + 1;
            end
        end
    end
end

% Display the results.
disp(Change);

% Example: select SSP2-4.5 during 2071-2100.
% subset = Change(Change.Scenario == "ssp245" & Change.Period == "2071~2100", :);

% Example: select one station.
% subset = Change(Change.Station == "NX", :);

% Save the change table.
save(fullfile(plot_data_dir, 'VAS', 'R_change.mat'), 'Change', '-mat');



%% 2.3 Peak-water verification
clear; clc; close all;
% Locate the shared project configuration independently of the current folder.
script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(script_dir);
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
Sce = {'ssp126', 'ssp245', 'ssp585'};
load(fullfile(plot_data_dir, 'OGGM', 'R_year_historical.mat'), 'R_year');
R_year_his = R_year;

wd_size = 10;
t = 1985:2100;
c = [155, 224, 140; 226, 135, 67; 76, 124, 188] ./ 255;
St_Name = {'ALL', 'I', 'II', 'III', 'IV', 'V', 'VI'}';
peak_water = zeros(numel(Sce), 13);
peak_year = zeros(numel(Sce), 13);
timing = cell(numel(St_Name), 1);
magnitude = cell(numel(St_Name), 1);

% Runoff components 1-3 are rainfall, snowmelt, and glacier runoff.
ii = 3;

tt = tiledlayout(2, 2);
tt.TileSpacing = 'compact';
tt.Padding = 'compact';
% Set the figure size.
set(gcf, 'unit', 'centimeters', 'position', [0, 0, 16 * 1.75, 9 * 1.75]);
% Selected stations.
for st = [1 2 3 7]
    for s = 1:3
        load(fullfile(plot_data_dir, 'OGGM', strcat('R_year_', Sce{s}, '.mat')), ...
            'R_year');
        % Process each model.
        for g = 1:12
            k = cell2mat([R_year_his{g, st}; R_year{g, st}]);
            k = k(:, ii);
            % Optional LOESS-based peak detector.
            % [t_peak, t0, trend, ~] = detect_trend_loess(t, k(:, ii), 0.2, 0.05, false);
            [grf, idx] = max(movmean(k, wd_size));
            peak_water(s, g) = grf;
            peak_year(s, g) = t(idx);
        end
        % Calculate the multi-model ensemble.
        k = [mean(cell2mat(reshape(R_year_his{:, st}, 1, 1, [])), 3); ...
            mean(cell2mat(reshape(R_year{:, st}, 1, 1, [])), 3)];
        k = k(:, ii);
        sd = [std(cell2mat(reshape(R_year_his{:, st}, 1, 1, [])), 0, 3); ...
            std(cell2mat(reshape(R_year{:, st}, 1, 1, [])), 0, 3)];
        sd = sd(:, ii);
        k_movm = movmean(k, wd_size);
        [grf, idx] = max(k_movm);
        peak_water(s, g + 1) = grf;
        peak_year(s, g + 1) = t(idx);

        % Plot
        if s == 1
            nexttile;
            hold on;
            plot(t(1:26), k_movm(1:26), 'Color', 'black', 'LineWidth', 2);
            fill([t(1:26), fliplr(t(1:26))], ...
                [(k_movm(1:26)+sd(1:26))', fliplr((k_movm(1:26)-sd(1:26))')], ...
                'black', 'EdgeColor', 'none', 'FaceAlpha', 0.2);
        end
        plot(t(26:end), k_movm(26:end), 'Color', c(s, :), ...
            'LineWidth', 2);
        fill([t(26:end), fliplr(t(26:end))], ...
            [(k_movm(26:end)+sd(26:end))', fliplr((k_movm(26:end)-sd(26:end))')], ...
            c(s, :), 'EdgeColor', 'none', 'FaceAlpha', 0.2);

        xline(peak_year(s, g + 1), ...
            'LineStyle', '--', ...
            'Color', c(s, :), ...
            'LineWidth', 1.5);
        xlim([1985, 2100]);
        title(St_Name{st}, "FontWeight", "bold", 'FontSize', 12);

        xticks([1985, 2000:20:2100]);
        if ismember(st, [1 2])
            xticklabels('');
        end
    end
    timing{st} = peak_year';
    magnitude{st} = peak_water';

    % Apply consistent figure styling.
    % ylim([300 700])
    ax = gca;
    ax.FontName = 'Times New Roman';
    ax.FontSize = 12;
    ax.FontWeight = "bold";
    ax.LineWidth = 1;
    ax.TickDir = 'out';
    ax.Box = "on";
    ax.TickLength = [0.005, 0.005];
    set(gca, 'looseInset', [0, 0, 0, 0]); % Remove the white border.

end
ylabel(tt, 'Glacier runoff (mm)', "FontWeight", "bold", ...
    'FontSize', 12, ...
    'FontName', 'Times New Roman');
lgd = legend({'Historical', '', 'SSP126', '', '', ...
    'SSP245', '', '', ...
    'SSP585', '', ''});
lgd.Layout.Tile = 'south';
lgd.NumColumns = 4;
lgd.FontSize = 12;
% function [t_peak, t0, trend, y_smooth] = detect_trend_loess(t, y, span, eps_ratio, plt)
% % detect_trend_loess uses LOESS smoothing to identify a rise-then-fall
% % pattern and locate its peak.
% % Input:
% % t         Time vector (row or column).
% % y         Data vector.
% % span      Local-regression window fraction in [0, 1].
% % eps_ratio Relative tolerance for returning to the initial value.
% % Output:
% % t_peak   Peak time.
% % t0       Time of return to the initial value, or NaN if not found.
% % trend    True when a rise-then-fall pattern is detected.
% % y_smooth Smoothed trend data.
%
% % --- Step 1. LOESS smoothing ---
% y_smooth = smooth(t, y, span, 'loess');
%
% % --- Step 2. derivative computation ---
% dy = gradient(y_smooth, t);
%
% % --- Step 3. Detect a positive-to-negative derivative crossing ---
% zero_cross = find(dy(1:end-1) > 0 & dy(2:end) < 0);
% if isempty(zero_cross) || max(y_smooth(zero_cross))<y_smooth(1)
% t_peak = NaN; t0 = NaN; trend = false;
% warning('No obvious peak detected');
% return;
% end
%
% % If there are multiple peaks, select the highest
% [~, idx_max] = max(y_smooth(zero_cross));
% t_peak = t(zero_cross(idx_max));
%
% % --- Step 4. Confirm a rise-then-fall pattern ---
% trend = (t_peak > t(2)) && (t_peak < t(end)-1); % Peak is not at a boundary.
% if ~trend
% t0 = NaN;
% return;
% end
%
% % --- Step 5. find the time of return to initial value ---
% y0 = y_smooth(1);
% eps = eps_ratio * abs(y0);
% after_peak = find(abs(y_smooth - y0) < eps & (t > t_peak)', 1);
% if isempty(after_peak)
% t0 = NaN;
% else
% t0 = t(after_peak);
% end
%
% % % --- Step 6. Visualization ---
% if plt
% figure; hold on;
% plot(t, y, 'k--', 'DisplayName', 'raw data');
% plot(t, y_smooth, 'r-', 'LineWidth', 1.5, 'DisplayName', 'LOESS smoothing');
% plot(t_peak, y_smooth(t == t_peak), 'ro', 'MarkerFaceColor', 'r', 'DisplayName', 'peak');
% if ~isnan(t0)
% plot(t0, y_smooth(t == t0), 'bo', 'MarkerFaceColor', 'b', ...
%     'DisplayName', 'return to initial value');
% end
% legend('Location', 'best'); grid on;
% xlabel('Time'); ylabel('value');
% end
% end


%% 3. Seasonal changes in upper NX, lower NX, and the full basin
clear; clc; close all;
% Locate the shared project configuration independently of the current folder.
script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(script_dir);
addpath(project_root);
cfg = setup_project();
static_data_dir = require_configured_path(cfg.static_data_dir, 'static_data_dir');
data_root = require_configured_path(cfg.data_root, 'data_root');
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
seasonal_output_dir = fullfile(plot_data_dir, 'VAS', 'Seasonal');
load(fullfile(static_data_dir, 'G_7_new.mat'), 'G_7');
load(fullfile(static_data_dir, 'Grid.mat'), 'G');

gcmname = {'ACCESS-ESM1-5', 'BCC-CSM2-MR', 'CMCC-CM2-SR5', 'CanESM5', 'MRI-ESM2-0', 'EC-Earth3', ...
    'FGOALS-g3', 'MIROC6', 'ACCESS-CM2', 'GFDL-ESM4', 'MPI-ESM1-2-HR', 'NorESM2-MM'};
Scenes = ["historical", "ssp126", "ssp245", "ssp585"];
% Merge the original regions into upper NX, lower NX, and the full basin.
GG = cell(3, 1);
GG{1} = [G_7{2}; G_7{3}; G_7{7}];
GG{2} = [G_7{4}; G_7{5}; G_7{6}];
GG{3} = G_7{1};
[~, GG_id] = cellfun(@(X) ismembertol(X, G, 'ByRows', true), GG, 'UniformOutput', false);

% Process the historical GCM period.
s = 1;
R_season = table('Size', [12 3], 'VariableTypes', repmat({'cell'}, 1, 3), ...
    'VariableNames', {'NX_Lower', 'NX_Upper', 'ALL'}, ...
    'RowNames', gcmname);
tep = cell(12, length(GG_id));
% Process each climate model.
for g = 1:12
    scenario_dir = char(fullfile( ...
        data_root, gcmname{g}, 'VIC', Scenes(s), 'VAS'));
    disp(['Processing: ' scenario_dir]);
    load(fullfile(scenario_dir, 'R.mat'), 'R');
    % Calculate seasonal runoff for the upper NX, lower NX, and full basin.
    for gg = 1:length(GG_id)
        tep{g, gg} = seasonal_runoff_mean(R, GG_id{gg}, datetime(1984, 1, 1), ...
            datetime(1985, 1, 1), datetime(2014, 12, 31));
    end
end
R_season.Variables = tep;
if ~isfolder(seasonal_output_dir)
    mkdir(seasonal_output_dir);
end
save(fullfile(seasonal_output_dir, ...
    strcat('R_season_', Scenes(s), '.mat')), 'R_season', '-mat');

t_s = [datetime(2021, 1, 1), datetime(2071, 1, 1)];
t_e = [datetime(2050, 12, 31), datetime(2100, 12, 31)];
% Process the future scenarios.
for t = 1:2
    for s = 2:4
        R_season = table('Size', [12 3], 'VariableTypes', repmat({'cell'}, 1, 3), ...
            'VariableNames', {'NX_Lower', 'NX_Upper', 'ALL'}, ...
            'RowNames', gcmname);
        % Process each climate model.
        for g = 1:12
            scenario_dir = char(fullfile( ...
                data_root, gcmname{g}, 'VIC', Scenes(s), 'VAS'));
            disp(['Processing: ' scenario_dir]);
            load(fullfile(scenario_dir, 'R.mat'), 'R');
            % Calculate seasonal runoff for the upper NX, lower NX, and full basin.
            for gg = 1:length(GG_id)
                tep{g, gg} = seasonal_runoff_mean(R, GG_id{gg}, datetime(2014, 1, 1), ...
                    t_s(t), t_e(t));
            end
        end
        R_season.Variables = tep;
        save(fullfile(seasonal_output_dir, ...
            strcat('R_season_', Scenes(s), '_future', num2str(t), '.mat')), 'R_season', '-mat');
    end
end

% load(fullfile(plot_data_dir, 'seasonal change analysis', ...
%     'R_season_historical.mat'), 'R_season');
% load(fullfile(plot_data_dir, 'seasonal change analysis', ...
%     'R_season_CMFD.mat'), 'R_season');
% R_season_his = R_season;
% Scenes = ["ssp126", "ssp245", "ssp585"];
% % Compare upper NX, lower NX, and the full basin.
% for st = 1:3
%     for tt = 1:2
%         for s = 1:3
%             load(fullfile(plot_data_dir, 'seasonal change analysis', ...
%                 strcat('R_season_', Scenes(s), '_future', num2str(tt), '.mat')));
%             % Historical period.
%             a = R_season_his.Variables;
%             % if size(a, 1) == 1
%             %     a = repmat(a, 12, 1);
%             % end
%             % Future period.
%             b = R_season.Variables;
%             % Relative and absolute component changes.
%             rc = cellfun(@(X, Y) (Y ./ X - 1) .* 100, a, b, ...
%                 'UniformOutput', false);
%             ac = cellfun(@(X, Y) Y - X, a, b, 'UniformOutput', false);
%             % Relative and absolute changes in total runoff.
%             rc_total = cellfun(@(X, Y) (sum(Y, 2) ./ sum(X, 2) - 1) .* 100, ...
%                 a, b, 'UniformOutput', false);
%             ac_total = cellfun(@(X, Y) sum(Y, 2) - sum(X, 2), ...
%                 a, b, 'UniformOutput', false);
%             % Calculate the ensemble mean.
%             Cp{3 * tt - 3 + s, st} = [mean(cell2mat(reshape( ...
%                 rc_total(:, st), 1, 1, [])), 3), mean(cell2mat(reshape( ...
%                 rc(:, st), 1, 1, [])), 3)]';
%             Cp_ac{3 * tt - 3 + s, st} = [mean(cell2mat(reshape( ...
%                 ac_total(:, st), 1, 1, [])), 3), mean(cell2mat(reshape( ...
%                 ac(:, st), 1, 1, [])), 3)]';
%         end
%     end
% end

function seasonMean = seasonal_runoff_mean(Rcell, idx_sub, t_start, t1, t2)
    % Rcell  : grid-cell-by-1 cell array; each cell is time-by-3.
    % idx_sub: Grid-point indices for the selected sub-basin.
    % t_start: Start date of the unfiltered data.
    % t1, t2 : Start and end dates of the analysis period.
    %
    % Output:
    % seasonMean(season, component)
    seasonMean = zeros(4, 3);

    % --- 1. Generate the time series. ---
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

    % Calculate the sub-basin mean along the third dimension.
    Qmean = mean(Q, 3);
    Q1 = Qmean(:, 1);
    Q2 = Qmean(:, 2);
    Q3 = Qmean(:, 3);

    % --- 4. Compute mean by season ---
    % Spring: March-May.
    id = monthNum >= 3 & monthNum <= 5;
    seasonMean(1, :) = [mean(Q1(id)), mean(Q2(id)), mean(Q3(id))];

    % Summer: June-August.
    id = monthNum >= 6 & monthNum <= 8;
    seasonMean(2, :) = [mean(Q1(id)), mean(Q2(id)), mean(Q3(id))];

    % Autumn: September-November.
    id = monthNum >= 9 & monthNum <= 11;
    seasonMean(3, :) = [mean(Q1(id)), mean(Q2(id)), mean(Q3(id))];

    % Winter: December-February.
    id = (monthNum == 12) | (monthNum <= 2);
    seasonMean(4, :) = [mean(Q1(id)), mean(Q2(id)), mean(Q3(id))];
end
