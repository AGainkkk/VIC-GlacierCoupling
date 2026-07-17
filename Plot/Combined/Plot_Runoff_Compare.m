%% Compare projected runoff changes from OGGM and VAS
% Each panel contains six SSP-period groups. OGGM bars are opaque and VAS
% bars are semi-transparent.
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');

%% Prepare repository-local output folders
data_dir = fullfile(script_dir, 'data');
figure_dir = fullfile(script_dir, 'fig');
if ~isfolder(data_dir)
    mkdir(data_dir);
end
if ~isfolder(figure_dir)
    mkdir(figure_dir);
end

%% Load and calculate runoff changes
vas_data_dir = fullfile(plot_data_dir, 'VAS');
oggm_data_dir = fullfile(plot_data_dir, 'OGGM');
vas_change = compute_change_from_annual_runoff(vas_data_dir);
oggm_change = compute_change_from_annual_runoff(oggm_data_dir);
difference = vas_change - oggm_change;

%% Draw side-by-side stacked bars
basin_names = {'ALL', 'I', 'II', 'III', 'IV', 'V', 'VI'}';
font_size = 14;
colors = [76, 124, 188; 226, 135, 67; 155, 224, 140] ./ 255;

% Each SSP-period group occupies one x position, with OGGM on the left and VAS
% on the right.
x_oggm = (1:6) - 0.22;
x_vas = (1:6) + 0.22;
bar_width = 0.38;

figure;
layout = tiledlayout(4, 2);
layout.TileSpacing = 'compact';
layout.Padding = 'compact';
set(gcf, 'Units', 'centimeters', 'Position', [0, 0, 21 * 1.05, 9 * 3.6]);

for basin_idx = 1:7
    nexttile;
    hold on;

    % Reshape to six groups by three components and reorder columns from
    % [rainfall, snowmelt, glacier] to [glacier, snowmelt, rainfall].
    oggm_panel = reshape(oggm_change(:, basin_idx), 3, [])';
    vas_panel = reshape(vas_change(:, basin_idx), 3, [])';
    oggm_panel(:, [1, 3]) = oggm_panel(:, [3, 1]);
    vas_panel(:, [1, 3]) = vas_panel(:, [3, 1]);

    oggm_bars = bar(x_oggm, oggm_panel, bar_width, ...
        'stacked', 'EdgeColor', 'k');
    vas_bars = bar(x_vas, vas_panel, bar_width, ...
        'stacked', 'EdgeColor', 'k');
    [oggm_bars.LineWidth] = deal(1);
    [vas_bars.LineWidth] = deal(1);
    for component_idx = 1:3
        oggm_bars(component_idx).FaceColor = colors(component_idx, :);
        oggm_bars(component_idx).FaceAlpha = 1.00;
        vas_bars(component_idx).FaceColor = colors(component_idx, :);
        vas_bars(component_idx).FaceAlpha = 0.50;
    end

    oggm_total = scatter(x_oggm, sum(oggm_panel, 2), 20, ...
        'red', 'filled', '^', 'MarkerEdgeColor', 'black');
    vas_total = scatter(x_vas, sum(vas_panel, 2), 20, ...
        'blue', 'filled', '^', 'MarkerEdgeColor', 'black');

    yline(0, 'k-', 'LineWidth', 0.8);
    xline(3.5, 'k--', 'LineWidth', 1);
    hold off;

    xlim([0.4, 6.6]);
    xticks(1:6);
    if basin_idx == 6 || basin_idx == 7
        xticklabels({'SSP126', 'SSP245', 'SSP585', ...
            'SSP126', 'SSP245', 'SSP585'});
    else
        xticklabels([]);
    end
    ylabel([]);

    if basin_idx == 1 || basin_idx == 2
        title_handle = title( ...
            [basin_names{basin_idx}, ' \color{red}2021-2050 2071-2100 '], ...
            'FontWeight', 'bold', 'FontSize', font_size);
    else
        title_handle = title(basin_names{basin_idx}, ...
            'FontWeight', 'bold', 'FontSize', font_size);
    end
    set(title_handle, 'HorizontalAlignment', 'left', 'Units', 'normalized');
    title_handle.Position(1) = 0;

    ax = gca;
    ax.FontName = 'Times New Roman';
    ax.FontSize = font_size;
    ax.FontWeight = 'bold';
    ax.LineWidth = 1.1;
    ax.TickDir = 'out';
    ax.Box = 'on';
    ax.TickLength = [0.005, 0.005];
    ax.YGrid = 'on';
    ax.GridAlpha = 0.15;
    set(ax, 'LooseInset', [0, 0, 0, 0]);
end

lgd = legend( ...
    [oggm_bars(1), oggm_bars(2), oggm_bars(3), oggm_total, ...
    vas_bars(1), vas_bars(2), vas_bars(3), vas_total], ...
    {'OGGM-Glacier', 'OGGM-Snowmelt', 'OGGM-Rainfall', 'OGGM-Total', ...
    'VAS-Glacier', 'VAS-Snowmelt', 'VAS-Rainfall', 'VAS-Total'}, ...
    'NumColumns', 1, 'Box', 'on', 'FontName', 'Times New Roman', ...
    'FontSize', font_size, 'FontWeight', 'bold', ...
    'EdgeColor', 'k', 'LineWidth', 1);
lgd.Layout.Tile = 8;

ylabel(layout, 'Runoff change (mm yr^{-1})', ...
    'FontName', 'Times New Roman', 'FontSize', font_size + 1, ...
    'FontWeight', 'bold');
set(gcf, 'Color', [1, 1, 1]);

exportgraphics(gcf, fullfile(figure_dir, 'Runoff_Compare_OGGM_VAS.png'), ...
    'Resolution', 600);

%% Print difference statistics
component_names = {'Rainfall', 'Snowmelt', 'Glacier'};
scenario_period_names = {'SSP126-Near', 'SSP245-Near', 'SSP585-Near', ...
    'SSP126-Far', 'SSP245-Far', 'SSP585-Far'};

fprintf('\n====== VAS - OGGM runoff-change differences ======\n\n');
for component_idx = 1:3
    rows = component_idx:3:18;
    mean_absolute_difference = mean(abs(difference(rows, :)), 'all');
    fprintf('%-10s mean absolute difference: %.2f mm\n', ...
        component_names{component_idx}, mean_absolute_difference);
end

total_difference = zeros(6, 7);
for basin_idx = 1:7
    panel_difference = reshape(difference(:, basin_idx), 3, [])';
    total_difference(:, basin_idx) = sum(panel_difference, 2);
end
fprintf('%-10s mean absolute difference: %.2f mm\n', ...
    'Total', mean(abs(total_difference), 'all'));

[maximum_difference, maximum_idx] = max(abs(difference(:)));
[maximum_row, maximum_column] = ind2sub(size(difference), maximum_idx);
component_idx = mod(maximum_row - 1, 3) + 1;
scenario_period_idx = ceil(maximum_row / 3);
fprintf('\nMaximum difference: %.2f mm (signed value: %.2f mm)\n', ...
    maximum_difference, difference(maximum_row, maximum_column));
fprintf('  Basin: %s\n', basin_names{maximum_column});
fprintf('  Component: %s\n', component_names{component_idx});
fprintf('  Scenario and period: %s\n', scenario_period_names{scenario_period_idx});
fprintf('\n===================================================\n');

%% Export runoff-change data
data_rows = {};
period_names = {'2021-2050', '2071-2100'};
ssp_names = {'SSP126', 'SSP245', 'SSP585'};
for basin_idx = 1:7
    for period_idx = 1:2
        for scenario_idx = 1:3
            for component_idx = 1:3
                row_idx = (period_idx - 1) * 9 + ...
                    (scenario_idx - 1) * 3 + component_idx;
                data_rows{end + 1, 1} = basin_names{basin_idx}; %#ok<SAGROW>
                data_rows{end, 2} = period_names{period_idx};
                data_rows{end, 3} = ssp_names{scenario_idx};
                data_rows{end, 4} = component_names{component_idx};
                data_rows{end, 5} = oggm_change(row_idx, basin_idx);
                data_rows{end, 6} = vas_change(row_idx, basin_idx);
                data_rows{end, 7} = difference(row_idx, basin_idx);
            end
        end
    end
end

output_table = cell2table(data_rows, 'VariableNames', ...
    {'Basin', 'Period', 'SSP', 'Component', ...
    'OGGM_mm_yr', 'VAS_mm_yr', 'Diff_mm_yr'});
output_file = fullfile(data_dir, 'Runoff_Compare_OGGM_VAS.csv');
writetable(output_table, output_file);
fprintf('Runoff-change data saved to: %s\n', output_file);

%% Calculate annual runoff changes from R_year_*.mat files
% Rows 1-9 contain 2021-2050 changes for SSP126, SSP245, and SSP585.
% Rows 10-18 contain 2071-2100 changes in the same component order:
% rainfall, snowmelt, and glacier runoff.
function change = compute_change_from_annual_runoff(input_dir)
    scenario_names = ["ssp126", "ssp245", "ssp585"];
    period_indices = {7:36, 57:86};

    historical_file = fullfile(input_dir, 'R_year_historical.mat');
    assert(isfile(historical_file), ...
        'Missing historical annual-runoff file: %s', historical_file);
    loaded = load(historical_file, 'R_year');
    historical_runoff = loaded.R_year;

    change = zeros(18, 7);
    for scenario_idx = 1:3
        future_file = fullfile( ...
            input_dir, strcat('R_year_', scenario_names(scenario_idx), '.mat'));
        assert(isfile(future_file), ...
            'Missing future annual-runoff file: %s', future_file);
        loaded = load(future_file, 'R_year');
        future_runoff = loaded.R_year;

        for period_idx = 1:2
            for basin_idx = 1:7
                future_mean = zeros(numel(period_indices{period_idx}), 3);
                historical_mean = zeros( ...
                    size(historical_runoff{1, basin_idx}{1}, 1), 3);
                for component_idx = 1:3
                    future_values = cell2mat(cellfun( ...
                        @(values) values(period_indices{period_idx}, component_idx), ...
                        future_runoff{:, basin_idx}', 'UniformOutput', false));
                    historical_values = cell2mat(cellfun( ...
                        @(values) values(:, component_idx), ...
                        historical_runoff{:, basin_idx}', 'UniformOutput', false));
                    future_mean(:, component_idx) = mean(future_values, 2);
                    historical_mean(:, component_idx) = mean(historical_values, 2);
                end

                row_base = (period_idx - 1) * 9 + (scenario_idx - 1) * 3;
                for component_idx = 1:3
                    change(row_base + component_idx, basin_idx) = ...
                        mean(future_mean(:, component_idx)) - ...
                        mean(historical_mean(:, component_idx));
                end
            end
        end
    end
end
