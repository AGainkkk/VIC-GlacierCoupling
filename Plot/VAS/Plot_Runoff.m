%% Compare historical runoff-contribution fractions between GCMs and CMFD
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
vas_data_dir = fullfile(plot_data_dir, 'VAS');

cmfd_file = fullfile(vas_data_dir, 'R_year_CMFD.mat');
historical_file = fullfile(vas_data_dir, 'R_year_historical.mat');
assert(isfile(cmfd_file), 'Missing CMFD annual-runoff file: %s', cmfd_file);
assert(isfile(historical_file), ...
    'Missing historical annual-runoff file: %s', historical_file);
loaded = load(cmfd_file, 'R_year');
runoff_year_cmfd = loaded.R_year;
loaded = load(historical_file, 'R_year');
runoff_year_historical = loaded.R_year;

basin_count = 7;
contribution_bias = cell(basin_count, 1);
for basin_idx = 1:basin_count
    ensemble_mean = mean(cell2mat(reshape( ...
        [runoff_year_cmfd{basin_idx}; ...
        runoff_year_historical{:, basin_idx}], 1, 1, [])), 1);
    runoff_components = squeeze(ensemble_mean(:, 1:3, :))';
    contribution_fraction = ...
        runoff_components ./ sum(runoff_components, 2) .* 100;
    contribution_fraction(:, [1, 3]) = ...
        contribution_fraction(:, [3, 1]);
    contribution_bias{basin_idx} = ...
        contribution_fraction(2:end, :) - contribution_fraction(1, :);
end

basin_names = {'ALL', 'I', 'II', 'III', 'IV', 'V', 'VI'};
component_names = {'Glacier', 'Snowmelt', 'Rainfall'};
all_values = [];
basin_labels = strings(0, 1);
component_labels = strings(0, 1);
for basin_idx = 1:basin_count
    current_values = contribution_bias{basin_idx};
    sample_count = size(current_values, 1);
    for component_idx = 1:3
        all_values = [all_values; current_values(:, component_idx)]; %#ok<AGROW>
        basin_labels = [basin_labels; ...
            repmat(string(basin_names{basin_idx}), sample_count, 1)]; %#ok<AGROW>
        component_labels = [component_labels; ...
            repmat(string(component_names{component_idx}), ...
            sample_count, 1)]; %#ok<AGROW>
    end
end

basin_categories = categorical(basin_labels, basin_names);
component_categories = categorical(component_labels, component_names);
boxchart(basin_categories, all_values, ...
    'GroupByColor', component_categories, ...
    'BoxWidth', 1, 'BoxFaceAlpha', 0.5);
ylabel('Runoff contribution bias (%)');
legend('Location', 'northeast');
colororder([76, 124, 188; 226, 135, 67; 155, 224, 140] ./ 255);

ax = gca;
ax.FontName = 'Times New Roman';
ax.FontSize = 12;
ax.FontWeight = 'bold';
ax.LineWidth = 1.2;
ax.Box = 'on';
ax.TickDir = 'out';
ax.TickLength = [0.003, 0.003];
set(ax, 'LooseInset', [0, 0, 0.005, 0.005]);

%% Plot CMFD runoff-contribution fractions by season
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
vas_data_dir = fullfile(plot_data_dir, 'VAS');

cmfd_seasonal_file = fullfile(vas_data_dir, 'R_season_CMFD.mat');
assert(isfile(cmfd_seasonal_file), ...
    'Missing CMFD seasonal-runoff file: %s', cmfd_seasonal_file);
loaded = load(cmfd_seasonal_file, 'R_season');
runoff_season_cmfd = loaded.R_season;

basin_names = {'ALL', 'I', 'II', 'III', 'IV', 'V', 'VI'}';
season_names = {'Annual', 'Spring', 'Summer', 'Autumn', 'Winter'};
colors = [76, 124, 188; 226, 135, 67; 155, 224, 140] ./ 255;
contribution = zeros(7, 15);

figure;
layout = tiledlayout(2, 4);
layout.TileSpacing = 'compact';
layout.Padding = 'compact';
set(gcf, 'Units', 'centimeters', 'Position', [0, 0, 30, 15]);

for basin_idx = 1:7
    seasonal_values = squeeze(mean(runoff_season_cmfd{basin_idx}, 1));
    seasonal_runoff = zeros(size(seasonal_values, 1) + 1, ...
        size(seasonal_values, 2));
    seasonal_runoff(1, :) = sum(seasonal_values, 1);
    seasonal_runoff(2:end, :) = seasonal_values;
    seasonal_runoff = seasonal_runoff ./ seasonal_runoff(:, 4) .* 100;
    seasonal_runoff(:, 4) = [];
    seasonal_runoff = seasonal_runoff([1, 3, 4, 5, 2], :);
    seasonal_runoff(:, [1, 3]) = seasonal_runoff(:, [3, 1]);

    nexttile;
    bar_handles = bar(season_names, seasonal_runoff, 0.75, ...
        'stacked', 'EdgeColor', 'k');
    colororder(colors);
    [bar_handles.LineWidth] = deal(1);
    ylabel('Contribution (%)');
    yticks(0:20:100);
    ylim([0, 100]);
    title(basin_names{basin_idx}, 'FontWeight', 'bold', 'FontSize', 12);

    ax = gca;
    ax.FontName = 'Times New Roman';
    ax.FontSize = 12;
    ax.FontWeight = 'bold';
    ax.LineWidth = 1.1;
    ax.TickDir = 'out';
    ax.Box = 'on';
    ax.TickLength = [0.005, 0.005];
    ax.YGrid = 'on';
    set(ax, 'LooseInset', [0, 0, 0, 0]);
    contribution(basin_idx, :) = reshape(seasonal_runoff, 1, []);
end

lgd = legend({'Glacier', 'Snowmelt', 'Rainfall'});
lgd.Layout.Tile = 8;
lgd.FontSize = 12;

%% Plot future runoff-contribution fractions
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
vas_data_dir = fullfile(plot_data_dir, 'VAS');

scenario_names = ["ssp126", "ssp245", "ssp585"];
period_indices = {[7, 36], [57, 86]}; % 2021-2050 and 2071-2100.
future_contribution = zeros(18, 7);

for scenario_idx = 1:3
    input_file = fullfile(vas_data_dir, ...
        strcat('R_year_', scenario_names(scenario_idx), '.mat'));
    assert(isfile(input_file), ...
        'Missing future annual-runoff file: %s', input_file);
    loaded = load(input_file, 'R_year');
    runoff_year_future = loaded.R_year.Variables;

    for period_idx = 1:2
        year_range = period_indices{period_idx};
        for basin_idx = 1:7
            ensemble_runoff = cat(3, runoff_year_future{:, basin_idx});
            ensemble_mean = mean(ensemble_runoff, 3);
            period_mean = mean( ...
                ensemble_mean(year_range(1):year_range(2), :), 1);
            contribution_percent = ...
                period_mean(1:3) ./ period_mean(4) .* 100;
            row_offset = (scenario_idx - 1) * 6 + ...
                (period_idx - 1) * 3;
            future_contribution(row_offset + 1, basin_idx) = ...
                contribution_percent(1);
            future_contribution(row_offset + 2, basin_idx) = ...
                contribution_percent(2);
            future_contribution(row_offset + 3, basin_idx) = ...
                contribution_percent(3);
        end
    end
end

basin_names = {'ALL', 'I', 'II', 'III', 'IV', 'V', 'VI'}';
font_size = 14;
colors = [76, 124, 188; 226, 135, 67; 155, 224, 140] ./ 255;
layout = tiledlayout(2, 4);
layout.TileSpacing = 'compact';
layout.Padding = 'compact';
set(gcf, 'Units', 'centimeters', ...
    'Position', [0, 0, 21 * 1.75, 9 * 1.75]);

for basin_idx = 1:7
    nexttile;
    plot_values = reshape(future_contribution(:, basin_idx), 3, [])';
    % List all scenarios for 2021-2050, followed by all for 2071-2100.
    plot_values = plot_values([1, 3, 5, 2, 4, 6], :);
    plot_values(:, [1, 3]) = plot_values(:, [3, 1]);
    bar_handles = bar(plot_values, 0.6, 'stacked', 'EdgeColor', 'k');
    colororder(colors);
    [bar_handles.LineWidth] = deal(1);

    if basin_idx > 3
        xticklabels( ...
            {'SSP126', 'SSP245', 'SSP585', 'SSP126', 'SSP245', 'SSP585'});
    else
        xticklabels([]);
    end
    hold on;
    plot([3.5, 3.5], ylim, 'k--', 'LineWidth', 1);
    hold off;

    ylim([0, 100]);
    if ismember(basin_idx, [1, 5])
        ylabel('Contribution (%)');
    else
        ylabel('');
    end
    title([basin_names{basin_idx}, ...
        ' \color{red}2021-2050  2071-2100'], ...
        'FontWeight', 'bold', 'FontSize', font_size);

    ax = gca;
    ax.FontName = 'Times New Roman';
    ax.FontSize = font_size;
    ax.FontWeight = 'bold';
    ax.LineWidth = 1.1;
    ax.TickDir = 'out';
    ax.Box = 'on';
    ax.TickLength = [0.005, 0.005];
    ax.YGrid = 'on';
    set(ax, 'LooseInset', [0, 0, 0, 0]);
end

lgd = legend({'Glacier', 'Snowmelt', 'Rainfall'});
lgd.Layout.Tile = 8;
lgd.FontSize = font_size;

%% Plot seasonal runoff-contribution fractions
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
seasonal_data_dir = fullfile(plot_data_dir, 'VAS', 'Seasonal');

cmfd_seasonal_file = fullfile(seasonal_data_dir, 'R_season_CMFD.mat');
assert(isfile(cmfd_seasonal_file), ...
    'Missing CMFD seasonal-runoff file: %s', cmfd_seasonal_file);
loaded = load(cmfd_seasonal_file, 'R_season');
runoff_season_cmfd = loaded.R_season;
historical_contribution = cellfun( ...
    @(values) (values ./ sum(values, 2))' .* 100, ...
    runoff_season_cmfd.Variables, 'UniformOutput', false);

panel_labels = {'a', 'b', 'c'}';
scenario_names = ["ssp126", "ssp245", "ssp585"];
colors = [76, 124, 188; 226, 135, 67; 155, 224, 140] ./ 255;
future_contribution = cell(6, 3);

for station_idx = 1:3
    for period_idx = 1:2
        for scenario_idx = 1:3
            input_file = fullfile(seasonal_data_dir, strcat( ...
                'R_season_', scenario_names(scenario_idx), ...
                '_future', num2str(period_idx), '.mat'));
            assert(isfile(input_file), ...
                'Missing future seasonal-runoff file: %s', input_file);
            loaded = load(input_file, 'R_season');
            runoff_season_future = loaded.R_season.Variables;
            contribution_percent = cellfun( ...
                @(values) values ./ sum(values, 2) .* 100, ...
                runoff_season_future, 'UniformOutput', false);
            future_contribution{3 * period_idx - 3 + scenario_idx, ...
                station_idx} = mean(cell2mat(reshape( ...
                contribution_percent(:, station_idx), 1, 1, [])), 3)';
        end
    end
end

layout = tiledlayout(3, 2);
layout.TileSpacing = 'compact';
layout.Padding = 'compact';
set(gcf, 'Units', 'centimeters', 'Position', [0, 0, 32, 18]);

for station_idx = 1:3
    for period_idx = 1:2
        plot_values = [historical_contribution{station_idx}, ...
            [future_contribution{3 * period_idx - 2: ...
            3 * period_idx, station_idx}]];
        plot_values = plot_values(:, ...
            reshape([1:4; 5:8; 9:12; 13:16], 1, []))';
        plot_values(:, [1, 3]) = plot_values(:, [3, 1]);

        nexttile;
        bar_handles = bar(plot_values, 'stacked', ...
            'EdgeColor', 'k', 'BarWidth', 0.75);
        colororder(colors);
        [bar_handles.LineWidth] = deal(1);
        hold on;
        plot([4.5, 4.5], ylim, 'k--', 'LineWidth', 1);
        plot([8.5, 8.5], ylim, 'k--', 'LineWidth', 1);
        plot([12.5, 12.5], ylim, 'k--', 'LineWidth', 1);
        hold off;

        ylim([0, 100]);
        if period_idx == 1
            ylabel('Contribution (%)');
        else
            ylabel('');
        end
        xticks(1:16);
        if station_idx > 2
            xticklabels(repmat( ...
                {'Historical', 'SSP126', 'SSP245', 'SSP585'}, 1, 4));
        else
            xticklabels([]);
        end

        if station_idx == 1
            if period_idx == 1
                period_title = '\color{red}2021-2050';
            else
                period_title = '\color{red}2071-2100';
            end
            title({period_title, ...
                'Spring  Summer  Autumn  Winter'}, ...
                'FontWeight', 'bold', 'FontSize', 12);
        end
        if period_idx == 1
            text(0.005, 0.95, ['(', panel_labels{station_idx}, ')'], ...
                'Units', 'normalized', 'FontSize', 12, ...
                'FontWeight', 'bold', 'FontName', 'Times New Roman');
        end

        ax = gca;
        ax.FontName = 'Times New Roman';
        ax.FontSize = 12;
        ax.FontWeight = 'bold';
        ax.LineWidth = 1.1;
        ax.TickDir = 'out';
        ax.Box = 'on';
        ax.TickLength = [0.005, 0.005];
        ax.YGrid = 'on';
        set(ax, 'LooseInset', [0, 0, 0, 0]);
    end
end

lgd = legend({'Glacier', 'Snowmelt', 'Rainfall'});
lgd.Layout.Tile = 'south';
lgd.NumColumns = 3;
lgd.FontSize = 12;

%% Plot future changes in annual runoff
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
change_file = fullfile(plot_data_dir, 'VAS', 'R_change.mat');
assert(isfile(change_file), 'Missing runoff-change file: %s', change_file);
loaded = load(change_file, 'Change');
runoff_change = loaded.Change;

station_ids = ["ALL", "S2", "S3", "S4", "S5", "S6", "S7"];
change_values = zeros(18, numel(station_ids));
for station_idx = 1:numel(station_ids)
    subset = runoff_change( ...
        runoff_change.Station == station_ids(station_idx) & ...
        runoff_change.Variable ~= "Total", :);
    [~, sort_idx] = sortrows(subset, 2, 'ascend');
    change_values(:, station_idx) = str2double(subset{sort_idx, 5});
end

basin_names = {'ALL', 'I', 'II', 'III', 'IV', 'V', 'VI'}';
font_size = 14;
colors = [155, 224, 140; 226, 135, 67; 76, 124, 188] ./ 255;
layout = tiledlayout(2, 4);
layout.TileSpacing = 'compact';
layout.Padding = 'compact';
set(gcf, 'Units', 'centimeters', ...
    'Position', [0, 0, 21 * 1.75, 9 * 1.75]);

for station_idx = 1:7
    nexttile;
    plot_values = reshape(change_values(:, station_idx), 3, [])';
    hold on;
    bar_handles = bar(plot_values, 0.6, 'stacked', 'EdgeColor', 'k');
    scatter(1:6, sum(plot_values, 2), 25, 'red', 'filled', '^', ...
        'MarkerEdgeColor', 'black');
    colororder(colors);
    [bar_handles.LineWidth] = deal(1);
    xticks(1:6);
    if station_idx > 3
        xticklabels( ...
            {'SSP126', 'SSP245', 'SSP585', 'SSP126', 'SSP245', 'SSP585'});
    else
        xticklabels([]);
    end
    xline(3.5, 'k--', 'LineWidth', 1);
    hold off;

    if ismember(station_idx, [1, 5])
        ylabel('Runoff change (mm)');
    end
    title([basin_names{station_idx}, ...
        ' \color{red}2021-2050  2071-2100'], ...
        'FontWeight', 'bold', 'FontSize', font_size);

    ax = gca;
    ax.FontName = 'Times New Roman';
    ax.FontSize = font_size;
    ax.FontWeight = 'bold';
    ax.LineWidth = 1.1;
    ax.TickDir = 'out';
    ax.Box = 'on';
    ax.TickLength = [0.005, 0.005];
    set(ax, 'LooseInset', [0, 0, 0, 0]);
end

lgd = legend({'Rainfall', 'Snowmelt', 'Glacier', 'Total'});
lgd.Layout.Tile = 8;
lgd.FontSize = font_size;

%% Plot future changes in seasonal mean runoff
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
seasonal_data_dir = fullfile(plot_data_dir, 'VAS', 'Seasonal');

historical_file = fullfile(seasonal_data_dir, ...
    'R_season_historical.mat');
assert(isfile(historical_file), ...
    'Missing historical seasonal-runoff file: %s', historical_file);
loaded = load(historical_file, 'R_season');
runoff_season_historical = loaded.R_season.Variables;

station_names = {'( I + II + VI )', '( III + IV + V )', '( ALL )'}';
scenario_names = ["ssp126", "ssp245", "ssp585"];
colors = [155, 224, 140; 226, 135, 67; 76, 124, 188] ./ 255;
font_size = 12;
seasonal_change = cell(6, 3);

for period_idx = 1:2
    for scenario_idx = 1:3
        input_file = fullfile(seasonal_data_dir, strcat( ...
            'R_season_', scenario_names(scenario_idx), ...
            '_future', num2str(period_idx), '.mat'));
        assert(isfile(input_file), ...
            'Missing future seasonal-runoff file: %s', input_file);
        loaded = load(input_file, 'R_season');
        runoff_season_future = loaded.R_season.Variables;
        ensemble_change = cellfun( ...
            @(historical, future) future - historical, ...
            runoff_season_historical, runoff_season_future, ...
            'UniformOutput', false);

        for station_idx = 1:3
            seasonal_change{3 * period_idx - 3 + scenario_idx, ...
                station_idx} = mean(cell2mat(reshape( ...
                ensemble_change(:, station_idx), 1, 1, [])), 3)' .* ...
                [92, 92, 91, 90.25];
        end
    end
end

layout = tiledlayout(3, 2);
layout.TileSpacing = 'compact';
layout.Padding = 'compact';
set(gcf, 'Units', 'centimeters', ...
    'Position', [0, 0, 16 * 1.75, 9 * 1.75]);

for station_idx = 1:3
    for period_idx = 1:2
        plot_values = [seasonal_change{3 * period_idx - 2: ...
            3 * period_idx, station_idx}];
        plot_values = plot_values(:, ...
            reshape([1:4; 5:8; 9:12], 1, []))';

        nexttile;
        hold on;
        bar_handles = bar(plot_values, 'stacked', ...
            'EdgeColor', 'k', 'BarWidth', 0.75);
        scatter(1:12, sum(plot_values, 2), 25, 'red', 'filled', '^', ...
            'MarkerEdgeColor', 'black');
        colororder(colors);
        [bar_handles.LineWidth] = deal(1);
        xline(3.5:3:9.5, 'k--', 'LineWidth', 1);
        hold off;
        xticks(1:12);

        if station_idx > 2
            xticklabels(repmat({'SSP126', 'SSP245', 'SSP585'}, 1, 4));
        else
            xticklabels([]);
        end
        if station_idx == 1
            if period_idx == 1
                period_title = '\color{red}2021-2050';
            else
                period_title = '\color{red}2071-2100';
            end
            title({period_title, ...
                'Spring  Summer  Autumn  Winter'}, ...
                'FontWeight', 'bold', 'FontSize', font_size);
        end
        if period_idx == 1
            text(0.005, 0.1, station_names{station_idx}, ...
                'Units', 'normalized', 'FontSize', font_size, ...
                'FontWeight', 'bold', 'FontName', 'Times New Roman');
        end

        ax = gca;
        ax.FontName = 'Times New Roman';
        ax.FontSize = font_size;
        ax.FontWeight = 'bold';
        ax.LineWidth = 1.1;
        ax.TickDir = 'out';
        ax.Box = 'on';
        ax.TickLength = [0.005, 0.005];
        set(ax, 'LooseInset', [0, 0, 0, 0]);
    end
end

lgd = legend({'Rainfall', 'Snowmelt', 'Glacier', 'Total'});
lgd.Layout.Tile = 'south';
lgd.NumColumns = 4;
lgd.FontSize = font_size;
ylabel(layout, 'Runoff change (mm)', ...
    'FontWeight', 'bold', 'FontSize', font_size, ...
    'FontName', 'Times New Roman');

%% Plot time series of future runoff-contribution fractions
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
vas_data_dir = fullfile(plot_data_dir, 'VAS');

scenario_names = ["ssp126", "ssp245", "ssp585"];
colors = [155, 224, 140; 226, 135, 67; 76, 124, 188] ./ 255;
basin_names = {'ALL', 'I', 'II', 'III', 'IV', 'V', 'VI'}';
future_years = datetime(2015:2100, 1, 1);

figure;
set(gcf, 'Units', 'centimeters', 'Position', [0, 0, 42, 18]);
layout = tiledlayout(3, 7);
layout.TileSpacing = 'compact';
layout.Padding = 'compact';

for scenario_idx = 1:3
    input_file = fullfile(vas_data_dir, ...
        strcat('R_year_', scenario_names(scenario_idx), '.mat'));
    assert(isfile(input_file), ...
        'Missing future annual-runoff file: %s', input_file);
    loaded = load(input_file, 'R_year');
    runoff_year_future = loaded.R_year.Variables;

    for basin_idx = 1:numel(basin_names)
        nexttile(basin_idx + scenario_idx * 7 - 7);
        hold on;
        for component_idx = 1:3
            contribution = cell2mat(cellfun( ...
                @(values) values(:, component_idx) ./ values(:, 4) .* 100, ...
                runoff_year_future(:, basin_idx)', ...
                'UniformOutput', false));
            ensemble_mean = mean(contribution, 2);
            ensemble_std = std(contribution, 0, 2);
            plot(future_years, ensemble_mean, ...
                'Color', colors(component_idx, :), 'LineWidth', 2);
            fill([future_years, fliplr(future_years)], ...
                [(ensemble_mean + ensemble_std)', ...
                fliplr((ensemble_mean - ensemble_std)')], ...
                colors(component_idx, :), ...
                'EdgeColor', 'none', 'FaceAlpha', 0.3);
        end
        hold off;

        if basin_idx == 1
            ylabel('Contribution (%)');
            text(0.05, 0.9, upper(scenario_names(scenario_idx)), ...
                'Units', 'normalized', 'FontSize', 12, ...
                'FontWeight', 'bold', 'FontName', 'Times New Roman', ...
                'Color', colors(scenario_idx, :));
        else
            ylabel('');
        end
        ylim([0, 100]);
        xlim([future_years(1), future_years(86)]);
        xticks([future_years(1), future_years(36), future_years(86)]);
        xtickformat('yyyy');
        if scenario_idx == 1
            title(basin_names{basin_idx}, ...
                'FontWeight', 'bold', 'FontSize', 10);
        end

        ax = gca;
        ax.FontName = 'Times New Roman';
        ax.FontSize = 10;
        ax.FontWeight = 'bold';
        ax.LineWidth = 1.1;
        ax.TickDir = 'out';
        ax.Box = 'on';
        ax.TickLength = [0.005, 0.005];
        set(ax, 'LooseInset', [0, 0, 0, 0]);
    end
end

lgd = legend({'Rainfall', '', 'Snowmelt', '', 'Glacier', ''});
lgd.Layout.Tile = 'south';
lgd.NumColumns = 4;
lgd.FontSize = 10;

%% Plot 30-year moving changes in annual mean runoff
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
vas_data_dir = fullfile(plot_data_dir, 'VAS');

scenario_names = ["ssp126", "ssp245", "ssp585"];
historical_file = fullfile(vas_data_dir, 'R_year_historical.mat');
assert(isfile(historical_file), ...
    'Missing historical annual-runoff file: %s', historical_file);
loaded = load(historical_file, 'R_year');
runoff_year_historical = loaded.R_year;

colors = [155, 224, 140; 226, 135, 67; ...
    76, 124, 188; 119, 101, 136] ./ 255;
all_years = datetime(1985:2100, 1, 1);
basin_names = {'ALL', 'I', 'II', 'III', 'IV', 'V', 'VI'}';
font_size = 12;

layout = tiledlayout(3, 7);
layout.TileSpacing = 'compact';
layout.Padding = 'compact';
set(gcf, 'Units', 'centimeters', ...
    'Position', [0, 0, 21 * 1.75, 9 * 1.75]);

for scenario_idx = 1:3
    input_file = fullfile(vas_data_dir, ...
        strcat('R_year_', scenario_names(scenario_idx), '.mat'));
    assert(isfile(input_file), ...
        'Missing future annual-runoff file: %s', input_file);
    loaded = load(input_file, 'R_year');
    runoff_year_future = loaded.R_year;
    runoff_year_all = cellfun( ...
        @(historical, future) cat(1, historical, future), ...
        runoff_year_historical.Variables, runoff_year_future.Variables, ...
        'UniformOutput', false);

    for basin_idx = 1:7
        nexttile(basin_idx + scenario_idx * 7 - 7);
        hold on;
        for component_idx = 1:4
            ensemble_runoff = cell2mat(cellfun( ...
                @(values) values(:, component_idx), ...
                runoff_year_all(:, basin_idx)', 'UniformOutput', false));
            moving_change = movmean(ensemble_runoff, 30, 1) - ...
                mean(ensemble_runoff(1:30, :));
            ensemble_mean = mean(moving_change, 2);
            ensemble_std = std(moving_change, 0, 2);
            plot(all_years, ensemble_mean, ...
                'Color', colors(component_idx, :), 'LineWidth', 2);
            fill([all_years, fliplr(all_years)], ...
                [(ensemble_mean + ensemble_std)', ...
                fliplr((ensemble_mean - ensemble_std)')], ...
                colors(component_idx, :), ...
                'EdgeColor', 'none', 'FaceAlpha', 0.3);
        end
        hold off;

        yline(0, 'LineWidth', 1, 'LineStyle', '--', 'Color', 'black');
        if basin_idx == 1
            text(0.05, 0.9, upper(scenario_names(scenario_idx)), ...
                'Units', 'normalized', 'FontSize', font_size, ...
                'FontWeight', 'bold', 'FontName', 'Times New Roman', ...
                'Color', colors(scenario_idx, :));
        end
        ylabel('');
        xlim([all_years(16), all_years(116)]);
        xticks(all_years(16:50:116));
        xticklabels('');
        if scenario_idx == 1
            title(basin_names{basin_idx}, ...
                'FontWeight', 'bold', 'FontSize', font_size);
        elseif scenario_idx == 3
            xticks(all_years(16:50:116));
            xtickformat('yyyy');
        end

        ax = gca;
        ax.FontName = 'Times New Roman';
        ax.FontSize = font_size;
        ax.FontWeight = 'bold';
        ax.LineWidth = 1.1;
        ax.TickDir = 'out';
        ax.Box = 'on';
        ax.TickLength = [0.005, 0.005];
        set(ax, 'LooseInset', [0, 0, 0, 0]);
    end
end

lgd = legend( ...
    {'Rainfall', '', 'Snowmelt', '', 'Glacier', '', 'Total', ''});
lgd.Layout.Tile = 'south';
lgd.NumColumns = 4;
lgd.FontSize = font_size;
ylabel(layout, 'Runoff change (mm yr^{-1})', ...
    'FontWeight', 'bold', 'FontSize', font_size + 1, ...
    'FontName', 'Times New Roman');

%% Plot 30-year moving changes in seasonal mean runoff
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
vas_data_dir = fullfile(plot_data_dir, 'VAS');

scenario_names = ["ssp126", "ssp245", "ssp585"];
colors = [155, 224, 140; 226, 135, 67; ...
    76, 124, 188; 119, 101, 136] ./ 255;
all_years = datetime(1985:2100, 1, 1);
station_names = {'ALL', 'S2', 'S3', 'S4', 'S5', 'S6', 'S7'}';
season_names = {'Annual', 'DJF', 'MAM', 'JJA', 'SON'};

historical_seasonal_file = fullfile( ...
    vas_data_dir, 'R_season_historical.mat');
historical_annual_file = fullfile( ...
    vas_data_dir, 'R_year_historical.mat');
assert(isfile(historical_seasonal_file), ...
    'Missing historical seasonal-runoff file: %s', ...
    historical_seasonal_file);
assert(isfile(historical_annual_file), ...
    'Missing historical annual-runoff file: %s', historical_annual_file);
loaded = load(historical_seasonal_file, 'R_season');
runoff_season_historical = loaded.R_season;
loaded = load(historical_annual_file, 'R_year');
runoff_year_historical = loaded.R_year;

for station_idx = 1:7
    layout = tiledlayout(3, 5);
    layout.TileSpacing = 'compact';
    layout.Padding = 'compact';
    set(gcf, 'Units', 'centimeters', ...
        'Position', [0, 0, 21 * 2.5, 9 * 2.5]);

    for scenario_idx = 1:3
        for season_idx = 1:5
            if season_idx == 1
                input_file = fullfile(vas_data_dir, strcat( ...
                    'R_year_', scenario_names(scenario_idx), '.mat'));
                assert(isfile(input_file), ...
                    'Missing future annual-runoff file: %s', input_file);
                loaded = load(input_file, 'R_year');
                runoff_year_future = loaded.R_year;
                runoff_historical_future = cellfun( ...
                    @(historical, future) cat(1, historical, future), ...
                    runoff_year_historical.Variables, ...
                    runoff_year_future.Variables, ...
                    'UniformOutput', false);
            else
                input_file = fullfile(vas_data_dir, strcat( ...
                    'R_season_', scenario_names(scenario_idx), '.mat'));
                assert(isfile(input_file), ...
                    'Missing future seasonal-runoff file: %s', input_file);
                loaded = load(input_file, 'R_season');
                runoff_season_future = loaded.R_season;
                historical_values = cellfun( ...
                    @(values) squeeze(values(1:end - 1, ...
                    season_idx - 1, :)), ...
                    table2cell(runoff_season_historical), ...
                    'UniformOutput', false);
                future_values = cellfun( ...
                    @(values) squeeze(values(1:end - 1, ...
                    season_idx - 1, :)), ...
                    table2cell(runoff_season_future), ...
                    'UniformOutput', false);
                runoff_historical_future = cellfun( ...
                    @(historical, future) cat(1, historical, future), ...
                    historical_values, future_values, ...
                    'UniformOutput', false);
            end

            nexttile;
            hold on;
            for component_idx = 1:4
                ensemble_runoff = cell2mat(cellfun( ...
                    @(values) values(:, component_idx), ...
                    runoff_historical_future(:, station_idx)', ...
                    'UniformOutput', false));
                moving_change = movmean(ensemble_runoff, 30, 1) - ...
                    mean(ensemble_runoff(1:30, :));
                ensemble_mean = mean(moving_change, 2);
                ensemble_std = std(moving_change, 0, 2);
                plot(all_years, ensemble_mean, ...
                    'Color', colors(component_idx, :), 'LineWidth', 2);
                fill([all_years, fliplr(all_years)], ...
                    [(ensemble_mean + ensemble_std)', ...
                    fliplr((ensemble_mean - ensemble_std)')], ...
                    colors(component_idx, :), ...
                    'EdgeColor', 'none', 'FaceAlpha', 0.3);
            end
            hold off;

            yline(0, 'LineWidth', 1, ...
                'LineStyle', '--', 'Color', 'black');
            if season_idx == 1
                ylabel('Runoff change (mm)');
                text(0.05, 0.9, upper(scenario_names(scenario_idx)), ...
                    'Units', 'normalized', 'FontSize', 12, ...
                    'FontWeight', 'bold', ...
                    'FontName', 'Times New Roman', ...
                    'Color', colors(scenario_idx, :));
            end
            xlim([all_years(16), all_years(116)]);
            if scenario_idx == 3
                xticks([all_years(1), all_years(16:20:116)]);
                xtickformat('yyyy');
            else
                xticklabels('');
            end
            if scenario_idx == 1
                title(season_names{season_idx}, ...
                    'FontWeight', 'bold', 'FontSize', 12);
            end

            ax = gca;
            ax.FontName = 'Times New Roman';
            ax.FontSize = 12;
            ax.FontWeight = 'bold';
            ax.LineWidth = 1.1;
            ax.TickDir = 'out';
            ax.Box = 'on';
            ax.TickLength = [0.005, 0.005];
            set(ax, 'LooseInset', [0, 0, 0, 0]);
        end
    end

    lgd = legend( ...
        {'Rainfall', '', 'Snowmelt', '', 'Glacier', '', 'Total', ''});
    lgd.Layout.Tile = 'south';
    lgd.FontSize = 12;
    lgd.NumColumns = 4;
    lgd.Box = 'off';
end
