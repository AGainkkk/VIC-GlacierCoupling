%% Historical runoff-contribution bias across GCMs (box plots)
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');

cmfd_file = fullfile(plot_data_dir, 'OGGM', 'R_year_CMFD.mat');
historical_file = fullfile(plot_data_dir, 'OGGM', 'R_year_historical.mat');
assert(isfile(cmfd_file), 'Missing CMFD annual-runoff file: %s', cmfd_file);
assert(isfile(historical_file), ...
    'Missing historical annual-runoff file: %s', historical_file);

loaded = load(cmfd_file, 'R_year');
runoff_cmfd = loaded.R_year;
loaded = load(historical_file, 'R_year');
runoff_historical = loaded.R_year;

basin_count = 7;
runoff_bias = cell(basin_count, 1);
for basin_idx = 1:basin_count
    ensemble_mean = mean(cell2mat(reshape( ...
        [runoff_cmfd{basin_idx}; runoff_historical{:, basin_idx}], ...
        1, 1, [])), 1);
    component_mean = squeeze(ensemble_mean(:, 1:3, :))';
    contribution_percent = ...
        component_mean ./ sum(component_mean, 2) .* 100;
    contribution_percent(:, [1, 3]) = ...
        contribution_percent(:, [3, 1]);
    runoff_bias{basin_idx, 1} = ...
        contribution_percent(2:end, :) - contribution_percent(1, :);
end

basin_names = {'ALL', 'I', 'II', 'III', 'IV', 'V', 'VI'};
component_names = {'Glacier', 'Snowmelt', 'Rainfall'};
row_counts = cellfun(@(values) size(values, 1), runoff_bias);
value_count = sum(row_counts) * numel(component_names);
y_values = zeros(value_count, 1);
x_labels = strings(value_count, 1);
group_labels = strings(value_count, 1);
write_idx = 1;
for basin_idx = 1:basin_count
    current_matrix = runoff_bias{basin_idx};
    row_count = size(current_matrix, 1);
    for component_idx = 1:3
        value_indices = write_idx:(write_idx + row_count - 1);
        y_values(value_indices) = current_matrix(:, component_idx);
        x_labels(value_indices) = string(basin_names{basin_idx});
        group_labels(value_indices) = string(component_names{component_idx});
        write_idx = write_idx + row_count;
    end
end

x_categories = categorical(x_labels, basin_names);
group_categories = categorical(group_labels, component_names);
boxchart(x_categories, y_values, 'GroupByColor', group_categories, ...
    'BoxWidth', 1, 'BoxFaceAlpha', 0.5);
ylabel('Runoff contribution bias (%)');
legend('Location', 'northeast');
ylim([-8, 6]);

colors = [76, 124, 188; 226, 135, 67; 155, 224, 140] ./ 255;
colororder(colors);
ax = gca;
ax.FontName = 'Times New Roman';
ax.FontSize = 12;
ax.FontWeight = 'bold';
ax.LineWidth = 1.2;
ax.Box = 'on';
ax.TickDir = 'out';
ax.TickLength = [0.003, 0.003];
set(ax, 'LooseInset', [0, 0, 0.005, 0.005]);

%% CMFD runoff contributions by season (stacked bars)
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');

cmfd_season_file = fullfile(plot_data_dir, 'OGGM', 'R_season_CMFD.mat');
assert(isfile(cmfd_season_file), ...
    'Missing CMFD seasonal-runoff file: %s', cmfd_season_file);
loaded = load(cmfd_season_file, 'R_season');
runoff_season = loaded.R_season;

basin_names = {'ALL', 'I', 'II', 'III', 'IV', 'V', 'VI'}';
season_names = {'Annual', 'Spring', 'Summer', 'Autumn', 'Winter'};
colors = [76, 124, 188; 226, 135, 67; 155, 224, 140] ./ 255;

layout = tiledlayout(2, 4);
layout.TileSpacing = 'compact';
layout.Padding = 'compact';
set(gcf, 'Units', 'centimeters', 'Position', [0, 0, 30, 15]);

Contribution = zeros(7, 15);
for basin_idx = 1:7
    seasonal_contribution = squeeze(mean(runoff_season{basin_idx}, 1));
    contribution = zeros(size(seasonal_contribution, 1) + 1, ...
        size(seasonal_contribution, 2));
    contribution(1, :) = sum(seasonal_contribution, 1);
    contribution(2:end, :) = seasonal_contribution;
    contribution = contribution ./ contribution(:, 4) .* 100;
    contribution(:, 4) = [];
    contribution = contribution([1, 3, 4, 5, 2], :);
    contribution(:, [1, 3]) = contribution(:, [3, 1]);

    nexttile;
    bars = bar(season_names, contribution, 0.75, 'stacked', ...
        'EdgeColor', 'k');
    colororder(colors);
    [bars.LineWidth] = deal(1);

    if basin_idx < 4
        xticklabels([]);
    end
    if basin_idx == 1 || basin_idx == 5
        ylabel('Runoff contribution (%)');
    else
        yticklabels([]);
    end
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

    Contribution(basin_idx, :) = reshape(contribution, 1, []);
end

lgd = legend({'Glacier runoff', 'Snowmelt runoff', 'Rainfall runoff'});
lgd.Layout.Tile = 8;
lgd.FontSize = 12;

%% Future runoff contributions by scenario and period (stacked bars)
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
assert(~isempty(plot_data_dir), ...
    'The configured plot-data directory must not be empty.');

% Publication values are intentionally omitted from the public archive.
% Supply an 18-by-7 matrix: three components for each of six
% scenario-period combinations, across seven basins.
runoff_contribution_percent = nan(18, 7);
assert(all(isfinite(runoff_contribution_percent(:))), ...
    ['Future runoff-contribution data are not configured. Replace the ', ...
    '18-by-7 NaN matrix with the publication values before plotting.']);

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
    contribution = ...
        reshape(runoff_contribution_percent(:, basin_idx), 3, [])';
    contribution(:, [1, 3]) = contribution(:, [3, 1]);
    bars = bar(contribution, 0.6, 'stacked', 'EdgeColor', 'k');
    colororder(colors);
    [bars.LineWidth] = deal(1);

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
    ylabel('Runoff contribution (%)');
    if basin_idx ~= 1
        title([' ', basin_names{basin_idx}, ...
            ' \color{red}2021-2050  2071-2100'], ...
            'FontWeight', 'bold', 'FontSize', font_size);
    else
        title([basin_names{basin_idx}, ...
            ' \color{red}2021-2050  2071-2100'], ...
            'FontWeight', 'bold', 'FontSize', font_size);
    end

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

lgd = legend({'Glacier runoff', 'Snowmelt runoff', 'Rainfall runoff'});
lgd.Layout.Tile = 8;
lgd.FontSize = font_size;

%% Seasonal runoff contributions for historical and future periods
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');

cmfd_season_file = fullfile( ...
    plot_data_dir, 'OGGM', 'Seasonal', 'R_season_CMFD.mat');
assert(isfile(cmfd_season_file), ...
    'Missing CMFD seasonal-runoff file: %s', cmfd_season_file);
loaded = load(cmfd_season_file, 'R_season');
runoff_season_cmfd = loaded.R_season;
historical_contribution = cellfun( ...
    @(values) (values ./ sum(values, 2))' .* 100, ...
    runoff_season_cmfd.Variables, 'UniformOutput', false);

panel_labels = {'a', 'b', 'c'}';
season_names = {'Spring', 'Summer', 'Autumn', 'Winter'};
scenario_names = ["ssp126", "ssp245", "ssp585"];
colors = [76, 124, 188; 226, 135, 67; 155, 224, 140] ./ 255;
future_contribution = cell(6, 3);
future_season_dir = fullfile(plot_data_dir, 'OGGM', 'Seasonal');

for panel_idx = 1:3
    for period_idx = 1:2
        for scenario_idx = 1:3
            future_file = fullfile(future_season_dir, strcat( ...
                'R_season_', scenario_names(scenario_idx), ...
                '_future', num2str(period_idx), '.mat'));
            assert(isfile(future_file), ...
                'Missing future seasonal-runoff file: %s', future_file);
            loaded = load(future_file, 'R_season');
            runoff_season = loaded.R_season.Variables;
            contribution = cellfun( ...
                @(values) values ./ sum(values, 2) .* 100, ...
                runoff_season, 'UniformOutput', false);
            future_contribution{3 * period_idx - 3 + scenario_idx, panel_idx} = ...
                mean(cell2mat(reshape( ...
                contribution(:, panel_idx), 1, 1, [])), 3)';
        end
    end
end

layout = tiledlayout(3, 2);
layout.TileSpacing = 'compact';
layout.Padding = 'compact';
set(gcf, 'Units', 'centimeters', 'Position', [0, 0, 32, 18]);

for panel_idx = 1:3
    for period_idx = 1:2
        contribution = [historical_contribution{panel_idx}, ...
            [future_contribution{3 * period_idx - 2:3 * period_idx, ...
            panel_idx}]];
        contribution = contribution(:, ...
            reshape([1:4; 5:8; 9:12; 13:16], 1, []))';
        contribution(:, [1, 3]) = contribution(:, [3, 1]);

        nexttile;
        bars = bar(contribution, 'stacked', 'EdgeColor', 'k', ...
            'BarWidth', 0.75);
        colororder(colors);
        [bars.LineWidth] = deal(1);
        hold on;
        plot([8.5, 8.5], ylim, 'k--', 'LineWidth', 1);
        plot([4.5, 4.5], ylim, 'k--', 'LineWidth', 1);
        plot([12.5, 12.5], ylim, 'k--', 'LineWidth', 1);
        hold off;

        ylim([0, 100]);
        ylabel('Runoff contribution (%)');
        xticks(1:16);
        if panel_idx > 2
            xticklabels(repmat( ...
                {'HIST', 'SSP126', 'SSP245', 'SSP585'}, 1, 4));
        else
            xticklabels([]);
        end

        if panel_idx == 1
            if period_idx == 1
                title({'\color{red}2021-2050', strjoin(season_names)}, ...
                    'FontWeight', 'bold', 'FontSize', 12);
            else
                title({'\color{red}2071-2100', strjoin(season_names)}, ...
                    'FontWeight', 'bold', 'FontSize', 12);
            end
        end
        if period_idx == 1
            text(0.005, 0.95, ['(', panel_labels{panel_idx}, ')'], ...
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

lgd = legend({'Glacier runoff', 'Snowmelt runoff', 'Rainfall runoff'});
lgd.Layout.Tile = 'south';
lgd.NumColumns = 3;
lgd.FontSize = 12;

%% Future runoff changes by scenario and period
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
assert(~isempty(plot_data_dir), ...
    'The configured plot-data directory must not be empty.');

% Publication values are intentionally omitted from the public archive.
% Supply an 18-by-7 matrix: three components for each of six
% scenario-period combinations, across seven basins.
runoff_change_mm = nan(18, 7);
assert(all(isfinite(runoff_change_mm(:))), ...
    ['Future runoff-change data are not configured. Replace the ', ...
    '18-by-7 NaN matrix with the publication values before plotting.']);

basin_names = {'ALL', 'I', 'II', 'III', 'IV', 'V', 'VI'}';
font_size = 14;
colors = [155, 224, 140; 226, 135, 67; 76, 124, 188] ./ 255;

layout = tiledlayout(2, 4);
layout.TileSpacing = 'compact';
layout.Padding = 'compact';
set(gcf, 'Units', 'centimeters', ...
    'Position', [0, 0, 21 * 1.75, 9 * 1.75]);

for basin_idx = 1:7
    nexttile;
    runoff_change = reshape(runoff_change_mm(:, basin_idx), 3, [])';
    hold on;
    bars = bar(runoff_change, 0.6, 'stacked', 'EdgeColor', 'k');
    scatter(1:6, sum(runoff_change, 2), 25, 'red', 'filled', '^', ...
        'MarkerEdgeColor', 'black');
    colororder(colors);
    [bars.LineWidth] = deal(1);
    xticks(1:6);

    if basin_idx > 3
        xticklabels( ...
            {'SSP126', 'SSP245', 'SSP585', 'SSP126', 'SSP245', 'SSP585'});
    else
        xticklabels([]);
    end
    xline(3.5, 'k--', 'LineWidth', 1);
    hold off;

    if ismember(basin_idx, [1, 5])
        ylabel('Runoff change (mm)');
    end
    if basin_idx ~= 1
        title([' ', basin_names{basin_idx}, ...
            ' \color{red}2021-2050  2071-2100'], ...
            'FontWeight', 'bold', 'FontSize', font_size);
    else
        title([basin_names{basin_idx}, ...
            ' \color{red}2021-2050  2071-2100'], ...
            'FontWeight', 'bold', 'FontSize', font_size);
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

lgd = legend( ...
    {'Rainfall runoff', 'Snowmelt runoff', 'Glacier runoff', 'Total runoff'});
lgd.Layout.Tile = 8;
lgd.FontSize = font_size;

%% Seasonal future runoff changes
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');

historical_season_file = fullfile( ...
    plot_data_dir, 'OGGM', 'Seasonal', 'R_season_historical.mat');
assert(isfile(historical_season_file), ...
    'Missing historical seasonal-runoff file: %s', historical_season_file);
loaded = load(historical_season_file, 'R_season');
runoff_season_historical = loaded.R_season.Variables;

panel_labels = {'(I + II + VI)', '(III + IV + V)', '(ALL)'}';
season_names = {'Spring', 'Summer', 'Autumn', 'Winter'};
scenario_names = ["ssp126", "ssp245", "ssp585"];
colors = [155, 224, 140; 226, 135, 67; 76, 124, 188] ./ 255;
font_size = 12;
future_change = cell(6, 3);

for period_idx = 1:2
    for scenario_idx = 1:3
        future_file = fullfile(plot_data_dir, 'OGGM', 'Seasonal', ...
            strcat('R_season_', scenario_names(scenario_idx), ...
            '_future', num2str(period_idx), '.mat'));
        assert(isfile(future_file), ...
            'Missing future seasonal-runoff file: %s', future_file);
        loaded = load(future_file, 'R_season');
        runoff_season = loaded.R_season.Variables;
        runoff_change = cellfun( ...
            @(historical, future) future - historical, ...
            runoff_season_historical, runoff_season, ...
            'UniformOutput', false);
        for panel_idx = 1:3
            future_change{3 * period_idx - 3 + scenario_idx, panel_idx} = ...
                mean(cell2mat(reshape( ...
                runoff_change(:, panel_idx), 1, 1, [])), 3)' .* ...
                [92, 92, 91, 90.25];
        end
    end
end

layout = tiledlayout(3, 2);
layout.TileSpacing = 'compact';
layout.Padding = 'compact';
set(gcf, 'Units', 'centimeters', ...
    'Position', [0, 0, 16 * 1.75, 9 * 1.75]);

for panel_idx = 1:3
    for period_idx = 1:2
        runoff_change = ...
            [future_change{3 * period_idx - 2:3 * period_idx, panel_idx}];
        runoff_change = runoff_change(:, ...
            reshape([1:4; 5:8; 9:12], 1, []))';

        nexttile;
        hold on;
        bars = bar(runoff_change, 'stacked', 'EdgeColor', 'k', ...
            'BarWidth', 0.75);
        scatter(1:12, sum(runoff_change, 2), 25, 'red', 'filled', '^', ...
            'MarkerEdgeColor', 'black');
        colororder(colors);
        [bars.LineWidth] = deal(1);
        xline(3.5:3:9.5, 'k--', 'LineWidth', 1);
        hold off;

        xticks(1:16);
        if panel_idx > 2
            xticklabels(repmat({'SSP126', 'SSP245', 'SSP585'}, 1, 4));
        else
            xticklabels([]);
        end

        if panel_idx == 1
            if period_idx == 1
                title({'\color{red}2021-2050', strjoin(season_names)}, ...
                    'FontWeight', 'bold', 'FontSize', font_size);
            else
                title({'\color{red}2071-2100', strjoin(season_names)}, ...
                    'FontWeight', 'bold', 'FontSize', font_size);
            end
        end
        if period_idx == 1
            text(0.005, 0.1, panel_labels{panel_idx}, ...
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

lgd = legend({'Rainfall runoff', 'Snowmelt runoff', ...
    'Glacier runoff', 'Total runoff'});
lgd.Layout.Tile = 'south';
lgd.NumColumns = 4;
lgd.FontSize = font_size;
ylabel(layout, 'Runoff change (mm)', 'FontWeight', 'bold', ...
    'FontSize', font_size, 'FontName', 'Times New Roman');

%% Future runoff-contribution trends (bubble matrices)
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');

trend_file = fullfile(plot_data_dir, 'OGGM', 'R_contribution_trend.mat');
assert(isfile(trend_file), ...
    'Missing runoff-contribution trend file: %s', trend_file);
loaded = load(trend_file, 'k', 'sd');
trend_values = loaded.k;
trend_uncertainty = loaded.sd;
if exist('nclCM', 'file') ~= 2
    error('Plot_Runoff:MissingColormap', ...
        ['The external nclCM colormap function is required for the ', ...
        'runoff-trend bubble plots. Add it to the MATLAB path.']);
end

basin_names = {'ALL', 'I', 'II', 'III', 'IV', 'V', 'VI'};
scenario_names = {'SSP126', 'SSP245', 'SSP585'};
period_names = {'2015-2100', '2021-2050', '2071-2100'};
component_names = {'Rainfall', 'Snowmelt', 'Glacier'};
row_labels = cell(1, 9);
for scenario_idx = 1:3
    for component_idx = 1:3
        label_idx = 3 * scenario_idx - 3 + component_idx;
        row_labels{label_idx} = [component_names{component_idx}, ' (', ...
            scenario_names{scenario_idx}, ')'];
    end
end

layout = tiledlayout(1, 3);
layout.TileSpacing = 'compact';
layout.Padding = 'compact';
set(gcf, 'Units', 'centimeters', 'Position', [0, 0, 42, 18]);

for period_idx = 1:3
    trend_matrix = cell2mat(trend_values{:, period_idx});
    uncertainty_matrix = cell2mat(trend_uncertainty{:, period_idx});
    [row_count, column_count] = size(trend_matrix);
    x_values = 1:column_count;
    y_values = 1:row_count;
    [x_grid, y_grid] = meshgrid(x_values, y_values);
    y_grid = flipud(y_grid);

    nexttile;
    hold on;
    bubblechart(x_grid(:), y_grid(:), uncertainty_matrix(:), ...
        trend_matrix(:), 'MarkerFaceAlpha', 1, ...
        'MarkerEdgeColor', [0.5, 0, 0.5]);
    yline(3.5, 'LineStyle', '--', 'Color', 'black');
    yline(6.5, 'LineStyle', '--', 'Color', 'black');
    hold off;
    title(period_names{period_idx}, 'FontWeight', 'bold');
    xticklabels(basin_names);
    if period_idx == 1
        yticklabels(fliplr(row_labels));
        ytickangle(0);
    else
        yticklabels([]);
    end

    colormap(nclCM(150, 10));
    clim([-5, 5]);
    bubblesize([20, 50]);
    bubblelim([0, 5]);

    ax = gca;
    ax.FontName = 'Times New Roman';
    ax.FontSize = 12;
    ax.FontWeight = 'bold';
    ax.LineWidth = 1;
    ax.TickDir = 'out';
    ax.Box = 'on';
    ax.TickLength = [0.005, 0.005];
    set(ax, 'LooseInset', [0, 0, 0, 0]);
    set(ax, 'Box', 'on', 'XGrid', 'on', 'YGrid', 'on', ...
        'TickDir', 'in', 'TickLength', [0, 0], ...
        'XMinorTick', 'off', 'YMinorTick', 'off', ...
        'XColor', [0.1, 0.1, 0.1], 'YColor', [0.1, 0.1, 0.1], ...
        'XTick', 1:column_count, 'XLim', [0.5, column_count + 0.5], ...
        'YTick', 1:row_count, 'YLim', [0.5, row_count + 0.5]);
end

bubble_lgd = bubblelegend('Style', 'vertical', ...
    'BubbleSizeOrder', 'descending', 'Box', 'off', ...
    'Location', 'northeastoutside', 'NumBubbles', 3, ...
    'FontName', 'Helvetica');
bubble_lgd.Layout.Tile = 'east';
cb = colorbar;
cb.Layout.Tile = 'east';
cb.Label.String = 'Runoff contribution trend (% decade^{-1})';
cb.Label.FontSize = 12;
set(gcf, 'Color', [1, 1, 1]);

%% Future runoff trends (bubble matrices)
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');

trend_file = fullfile(plot_data_dir, 'OGGM', 'R_trend.mat');
assert(isfile(trend_file), 'Missing runoff-trend file: %s', trend_file);
loaded = load(trend_file, 'k', 'sd');
trend_values = loaded.k;
trend_uncertainty = loaded.sd;
if exist('nclCM', 'file') ~= 2
    error('Plot_Runoff:MissingColormap', ...
        ['The external nclCM colormap function is required for the ', ...
        'runoff-trend bubble plots. Add it to the MATLAB path.']);
end

basin_names = {'ALL', 'I', 'II', 'III', 'IV', 'V', 'VI'};
scenario_names = {'SSP126', 'SSP245', 'SSP585'};
period_names = {'2015-2100', '2021-2050', '2071-2100'};
component_names = {'Rainfall', 'Snowmelt', 'Glacier', 'Total'};
row_labels = cell(1, 12);
for scenario_idx = 1:3
    for component_idx = 1:4
        label_idx = 4 * scenario_idx - 4 + component_idx;
        row_labels{label_idx} = [component_names{component_idx}, ' (', ...
            scenario_names{scenario_idx}, ')'];
    end
end

layout = tiledlayout(1, 3);
layout.TileSpacing = 'compact';
layout.Padding = 'compact';
set(gcf, 'Units', 'centimeters', 'Position', [0, 0, 42, 18]);

for period_idx = 1:3
    trend_matrix = cell2mat(trend_values{:, period_idx});
    uncertainty_matrix = cell2mat(trend_uncertainty{:, period_idx});
    [row_count, column_count] = size(trend_matrix);
    x_values = 1:column_count;
    y_values = 1:row_count;
    [x_grid, y_grid] = meshgrid(x_values, y_values);
    y_grid = flipud(y_grid);

    nexttile;
    hold on;
    bubblechart(x_grid(:), y_grid(:), uncertainty_matrix(:), ...
        trend_matrix(:), 'MarkerFaceAlpha', 1, ...
        'MarkerEdgeColor', [0.5, 0, 0.5]);
    yline(4.5, 'LineStyle', '--', 'Color', 'black');
    yline(8.5, 'LineStyle', '--', 'Color', 'black');
    hold off;
    title(period_names{period_idx}, 'FontWeight', 'bold');
    xticklabels(basin_names);
    if period_idx == 1
        yticklabels(fliplr(row_labels));
        ytickangle(0);
    else
        yticklabels([]);
    end

    colormap(nclCM(150, 20));
    clim([-10, 10]);
    bubblesize([20, 40]);
    bubblelim([0, 10]);

    ax = gca;
    ax.FontName = 'Times New Roman';
    ax.FontSize = 12;
    ax.FontWeight = 'bold';
    ax.LineWidth = 1;
    ax.TickDir = 'out';
    ax.Box = 'on';
    ax.TickLength = [0.005, 0.005];
    set(ax, 'LooseInset', [0, 0, 0, 0]);
    set(ax, 'Box', 'on', 'XGrid', 'on', 'YGrid', 'on', ...
        'TickDir', 'in', 'TickLength', [0, 0], ...
        'XMinorTick', 'off', 'YMinorTick', 'off', ...
        'XColor', [0.1, 0.1, 0.1], 'YColor', [0.1, 0.1, 0.1], ...
        'XTick', 1:column_count, 'XLim', [0.5, column_count + 0.5], ...
        'YTick', 1:row_count, 'YLim', [0.5, row_count + 0.5]);
end

bubble_lgd = bubblelegend('Style', 'vertical', ...
    'BubbleSizeOrder', 'descending', 'Box', 'off', ...
    'Location', 'northeastoutside', 'NumBubbles', 3, ...
    'FontName', 'Helvetica');
bubble_lgd.Layout.Tile = 'east';
cb = colorbar;
cb.Layout.Tile = 'east';
cb.Label.String = 'Runoff trend (mm yr^{-1})';
cb.Label.FontSize = 12;
set(gcf, 'Color', [1, 1, 1]);

%% Annual runoff-contribution time series
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
oggm_plot_dir = fullfile(plot_data_dir, 'OGGM');

scenario_names = ["ssp126", "ssp245", "ssp585"];
colors = [155, 224, 140; 226, 135, 67; 76, 124, 188] ./ 255;
basin_names = {'ALL', 'I', 'II', 'III', 'IV', 'V', 'VI'}';
years = datetime(2015:2100, 1, 1);

figure;
set(gcf, 'Units', 'centimeters', 'Position', [0, 0, 42, 18]);
layout = tiledlayout(3, 7);
layout.TileSpacing = 'compact';
layout.Padding = 'compact';

for scenario_idx = 1:3
    future_file = fullfile(oggm_plot_dir, ...
        strcat('R_year_', scenario_names(scenario_idx), '.mat'));
    assert(isfile(future_file), ...
        'Missing future annual-runoff file: %s', future_file);
    loaded = load(future_file, 'R_year');
    runoff_year_future = loaded.R_year.Variables;

    for basin_idx = 1:numel(basin_names)
        nexttile(basin_idx + scenario_idx * 7 - 7);
        hold on;
        for component_idx = 1:3
            contribution = cell2mat(cellfun( ...
                @(values) values(:, component_idx) ./ values(:, 4) .* 100, ...
                runoff_year_future(:, basin_idx)', 'UniformOutput', false));
            contribution_mean = mean(contribution, 2);
            plot(years, contribution_mean, ...
                'Color', colors(component_idx, :), 'LineWidth', 2);
            fill([years, fliplr(years)], ...
                [(contribution_mean + std(contribution, 0, 2))', ...
                fliplr((contribution_mean - std(contribution, 0, 2))')], ...
                colors(component_idx, :), ...
                'EdgeColor', 'none', 'FaceAlpha', 0.3);
        end
        hold off;

        if basin_idx == 1
            ylabel('Runoff contribution (%)');
            text(0.05, 0.9, upper(scenario_names(scenario_idx)), ...
                'Units', 'normalized', 'FontSize', 12, ...
                'FontWeight', 'bold', 'FontName', 'Times New Roman', ...
                'Color', colors(scenario_idx, :));
        else
            ylabel('');
        end
        ylim([0, 100]);
        xlim([years(1), years(86)]);
        xticks([years(1), years(36), years(86)]);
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

lgd = legend({'Rainfall runoff', '', 'Snowmelt runoff', '', ...
    'Glacier runoff', ''});
lgd.Layout.Tile = 'south';
lgd.NumColumns = 4;
lgd.FontSize = 10;

%% 30-year moving-mean annual runoff changes
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
oggm_plot_dir = fullfile(plot_data_dir, 'OGGM');

scenario_names = ["ssp126", "ssp245", "ssp585"];
historical_file = fullfile(oggm_plot_dir, 'R_year_historical.mat');
assert(isfile(historical_file), ...
    'Missing historical annual-runoff file: %s', historical_file);
loaded = load(historical_file, 'R_year');
runoff_year_historical = loaded.R_year;

colors = [155, 224, 140; 226, 135, 67; 76, 124, 188; ...
    119, 101, 136] ./ 255;
years = datetime(1985:2100, 1, 1);
basin_names = {'ALL', 'I', 'II', 'III', 'IV', 'V', 'VI'}';
font_size = 12;

layout = tiledlayout(3, 7);
layout.TileSpacing = 'compact';
layout.Padding = 'compact';
set(gcf, 'Units', 'centimeters', ...
    'Position', [0, 0, 21 * 1.75, 9 * 1.75]);

for scenario_idx = 1:3
    future_file = fullfile(oggm_plot_dir, ...
        strcat('R_year_', scenario_names(scenario_idx), '.mat'));
    assert(isfile(future_file), ...
        'Missing future annual-runoff file: %s', future_file);
    loaded = load(future_file, 'R_year');
    runoff_year_future = loaded.R_year;
    runoff_year_all = cellfun( ...
        @(historical, future) cat(1, historical, future), ...
        runoff_year_historical.Variables, runoff_year_future.Variables, ...
        'UniformOutput', false);

    for basin_idx = 1:7
        nexttile(basin_idx + scenario_idx * 7 - 7);
        hold on;
        for component_idx = 1:4
            runoff = cell2mat(cellfun( ...
                @(values) values(:, component_idx), ...
                runoff_year_all(:, basin_idx)', 'UniformOutput', false));
            runoff_change = movmean(runoff, 30, 1) - mean(runoff(1:30, :));
            runoff_change_mean = mean(runoff_change, 2);
            plot(years, runoff_change_mean, ...
                'Color', colors(component_idx, :), 'LineWidth', 2);
            fill([years, fliplr(years)], ...
                [(runoff_change_mean + std(runoff_change, 0, 2))', ...
                fliplr((runoff_change_mean - std(runoff_change, 0, 2))')], ...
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
        xlim([years(16), years(116)]);
        xticks(years(16:50:116));
        xticklabels('');
        if scenario_idx == 1
            title(basin_names{basin_idx}, ...
                'FontWeight', 'bold', 'FontSize', font_size);
        elseif scenario_idx == 3
            xtickformat('yyyy');
            xticks(years(16:50:116));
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

lgd = legend({'Rainfall runoff', '', 'Snowmelt runoff', '', ...
    'Glacier runoff', '', 'Total runoff', ''});
lgd.Layout.Tile = 'south';
lgd.NumColumns = 4;
lgd.FontSize = font_size;
ylabel(layout, 'Runoff change (mm yr^{-1})', ...
    'FontWeight', 'bold', 'FontSize', font_size + 1, ...
    'FontName', 'Times New Roman');

%% 30-year moving-mean seasonal runoff changes
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
oggm_plot_dir = fullfile(plot_data_dir, 'OGGM');

scenario_names = ["ssp126", "ssp245", "ssp585"];
colors = [155, 224, 140; 226, 135, 67; 76, 124, 188; ...
    119, 101, 136] ./ 255;
years = datetime(1985:2100, 1, 1);
station_names = {'ALL', 'S2', 'S3', 'S4', 'S5', 'S6', 'S7'}';
season_names = {'Annual', 'DJF', 'MAM', 'JJA', 'SON'};

historical_season_file = fullfile(oggm_plot_dir, ...
    'R_season_historical.mat');
historical_year_file = fullfile(oggm_plot_dir, 'R_year_historical.mat');
assert(isfile(historical_season_file), ...
    'Missing historical seasonal-runoff file: %s', historical_season_file);
assert(isfile(historical_year_file), ...
    'Missing historical annual-runoff file: %s', historical_year_file);
loaded = load(historical_season_file, 'R_season');
runoff_season_historical = loaded.R_season;
loaded = load(historical_year_file, 'R_year');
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
                future_file = fullfile(oggm_plot_dir, strcat( ...
                    'R_year_', scenario_names(scenario_idx), '.mat'));
                assert(isfile(future_file), ...
                    'Missing future annual-runoff file: %s', future_file);
                loaded = load(future_file, 'R_year');
                runoff_year_future = loaded.R_year;
                runoff_historical_future = cellfun( ...
                    @(historical, future) cat(1, historical, future), ...
                    runoff_year_historical.Variables, ...
                    runoff_year_future.Variables, 'UniformOutput', false);
            else
                future_file = fullfile(oggm_plot_dir, strcat( ...
                    'R_season_', scenario_names(scenario_idx), '.mat'));
                assert(isfile(future_file), ...
                    'Missing future seasonal-runoff file: %s', future_file);
                loaded = load(future_file, 'R_season');
                runoff_season_future = loaded.R_season;
                runoff_historical = cellfun( ...
                    @(values) squeeze(values(1:end - 1, season_idx - 1, :)), ...
                    table2cell(runoff_season_historical), ...
                    'UniformOutput', false);
                runoff_future = cellfun( ...
                    @(values) squeeze(values(1:end - 1, season_idx - 1, :)), ...
                    table2cell(runoff_season_future), ...
                    'UniformOutput', false);
                runoff_historical_future = cellfun( ...
                    @(historical, future) cat(1, historical, future), ...
                    runoff_historical, runoff_future, 'UniformOutput', false);
            end

            nexttile;
            hold on;
            for component_idx = 1:4
                runoff = cell2mat(cellfun( ...
                    @(values) values(:, component_idx), ...
                    runoff_historical_future(:, station_idx)', ...
                    'UniformOutput', false));
                runoff_change = ...
                    movmean(runoff, 30, 1) - mean(runoff(1:30, :));
                runoff_change_mean = mean(runoff_change, 2);
                plot(years, runoff_change_mean, ...
                    'Color', colors(component_idx, :), 'LineWidth', 2);
                fill([years, fliplr(years)], ...
                    [(runoff_change_mean + std(runoff_change, 0, 2))', ...
                    fliplr((runoff_change_mean - ...
                    std(runoff_change, 0, 2))')], ...
                    colors(component_idx, :), ...
                    'EdgeColor', 'none', 'FaceAlpha', 0.3);
            end
            hold off;

            yline(0, 'LineWidth', 1, 'LineStyle', '--', 'Color', 'black');
            if season_idx == 1
                ylabel('Runoff change (mm)');
                text(0.05, 0.9, upper(scenario_names(scenario_idx)), ...
                    'Units', 'normalized', 'FontSize', 12, ...
                    'FontWeight', 'bold', 'FontName', 'Times New Roman', ...
                    'Color', colors(scenario_idx, :));
            end
            xlim([years(16), years(116)]);
            if scenario_idx == 3
                xticks([years(1), years(16:20:116)]);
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

    lgd = legend({'Rainfall runoff', '', 'Snowmelt runoff', '', ...
        'Glacier runoff', '', 'Total runoff', ''});
    lgd.Layout.Tile = 'south';
    lgd.FontSize = 12;
    lgd.NumColumns = 4;
    lgd.Box = 'off';
end
