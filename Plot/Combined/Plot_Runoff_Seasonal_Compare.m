%% Compare seasonal runoff changes from OGGM and VAS
% Each panel shows side-by-side stacked bars for three seasons and three SSPs.
% Winter is omitted from the figure because its values are small, but it is
% retained in the exported data.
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

%% Load and calculate seasonal runoff changes
vas_seasonal_change = compute_seasonal_change(fullfile(plot_data_dir, 'VAS'));
oggm_seasonal_change = compute_seasonal_change(fullfile(plot_data_dir, 'OGGM'));
difference = cellfun( ...
    @minus, vas_seasonal_change, oggm_seasonal_change, ...
    'UniformOutput', false);

%% Draw side-by-side stacked bars
basin_group_names = {'( I+II+VI )', '( III+IV+V )', '( ALL )'}';
font_size = 12;
colors = [155, 224, 140; 226, 135, 67; 76, 124, 188] ./ 255;
bar_width = 0.35;

figure;
layout = tiledlayout(3, 2);
layout.TileSpacing = 'compact';
layout.Padding = 'compact';
set(gcf, 'Units', 'centimeters', 'Position', [0, 0, 16 * 2.2, 9 * 2.2]);

for basin_group_idx = 1:3
    for period_idx = 1:2
        nexttile;
        hold on;

        % Concatenate SSP matrices, reshape them into season-SSP rows, and
        % retain spring, summer, and autumn for plotting.
        oggm_panel = [oggm_seasonal_change{ ...
            3 * period_idx - 2:3 * period_idx, basin_group_idx}];
        oggm_panel = oggm_panel(:, ...
            reshape([1:4; 5:8; 9:12], 1, []))' ./ 3;
        oggm_panel = oggm_panel(1:9, :);

        vas_panel = [vas_seasonal_change{ ...
            3 * period_idx - 2:3 * period_idx, basin_group_idx}];
        vas_panel = vas_panel(:, ...
            reshape([1:4; 5:8; 9:12], 1, []))' ./ 3;
        vas_panel = vas_panel(1:9, :);

        x_oggm = (1:9) - 0.2;
        x_vas = (1:9) + 0.2;
        oggm_bars = bar(x_oggm, oggm_panel, bar_width, ...
            'stacked', 'EdgeColor', 'k');
        vas_bars = bar(x_vas, vas_panel, bar_width, ...
            'stacked', 'EdgeColor', 'k');
        [oggm_bars.LineWidth] = deal(1);
        [vas_bars.LineWidth] = deal(1);
        for component_idx = 1:3
            oggm_bars(component_idx).FaceColor = colors(component_idx, :);
            oggm_bars(component_idx).FaceAlpha = 1.0;
            vas_bars(component_idx).FaceColor = colors(component_idx, :);
            vas_bars(component_idx).FaceAlpha = 0.5;
        end

        oggm_total = scatter(x_oggm, sum(oggm_panel, 2), 15, ...
            'red', 'filled', '^', 'MarkerEdgeColor', 'black');
        vas_total = scatter(x_vas, sum(vas_panel, 2), 15, ...
            'blue', 'filled', '^', 'MarkerEdgeColor', 'black');
        yline(0, 'k-', 'LineWidth', 0.8);
        xline(3.5:3:6.5, 'k--', 'LineWidth', 1);
        hold off;

        xlim([0.2, 9.8]);
        xticks(1:9);
        if basin_group_idx > 2
            xticklabels(repmat({'SSP126', 'SSP245', 'SSP585'}, 1, 3));
        else
            xticklabels([]);
        end

        if basin_group_idx == 1
            if period_idx == 1
                title({'\color{red}2021-2050', ...
                    ' Spring Summer Autumn '}, ...
                    'FontWeight', 'bold', 'FontSize', font_size);
            else
                title({'\color{red}2071-2100', ...
                    ' Spring Summer Autumn '}, ...
                    'FontWeight', 'bold', 'FontSize', font_size);
            end
        end
        if period_idx == 1
            text(0.005, 0.1, basin_group_names{basin_group_idx}, ...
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
        ax.YGrid = 'on';
        ax.GridAlpha = 0.15;
        set(ax, 'LooseInset', [0, 0, 0, 0]);
    end
end

lgd = legend( ...
    [oggm_bars(1), vas_bars(1), oggm_bars(2), vas_bars(2), ...
    oggm_bars(3), vas_bars(3), oggm_total, vas_total], ...
    {'OGGM-Rainfall', 'VAS-Rainfall', ...
    'OGGM-Snowmelt', 'VAS-Snowmelt', ...
    'OGGM-Glacier', 'VAS-Glacier', 'OGGM-Total', 'VAS-Total'});
lgd.Layout.Tile = 'south';
lgd.NumColumns = 4;
lgd.FontSize = font_size;

ylabel(layout, 'Runoff change (mm month^{-1})', ...
    'FontWeight', 'bold', 'FontSize', font_size + 1, ...
    'FontName', 'Times New Roman');
set(gcf, 'Color', [1, 1, 1]);
saveas(gcf, fullfile(figure_dir, 'Future_seasonal_change.png'));

%% Print seasonal difference statistics
component_names = {'Rainfall', 'Snowmelt', 'Glacier'};
fprintf('\n====== VAS - OGGM seasonal runoff-change differences ======\n\n');

for basin_group_idx = 1:3
    fprintf('--- %s ---\n', basin_group_names{basin_group_idx});
    for component_idx = 1:3
        values = [];
        for period_idx = 1:2
            for scenario_idx = 1:3
                values = [values; difference{ ...
                    3 * period_idx - 3 + scenario_idx, ...
                    basin_group_idx}(component_idx, :)]; %#ok<AGROW>
            end
        end
        fprintf('  %-10s mean absolute difference: %.2f mm\n', ...
            component_names{component_idx}, mean(abs(values), 'all'));
    end
end

fprintf('\n--- Total runoff difference ---\n');
for basin_group_idx = 1:3
    total_difference = [];
    for period_idx = 1:2
        for scenario_idx = 1:3
            current_difference = difference{ ...
                3 * period_idx - 3 + scenario_idx, basin_group_idx};
            total_difference = [ ...
                total_difference; sum(current_difference, 1)]; %#ok<AGROW>
        end
    end
    fprintf('  %-12s mean absolute difference: %.2f mm\n', ...
        basin_group_names{basin_group_idx}, ...
        mean(abs(total_difference), 'all'));
end
fprintf('\n===========================================================\n');

%% Export all four seasons
period_names = {'2021-2050', '2071-2100'};
ssp_names = {'SSP126', 'SSP245', 'SSP585'};
season_names = {'Spring', 'Summer', 'Autumn', 'Winter'};
data_rows = {};

for basin_group_idx = 1:3
    for period_idx = 1:2
        oggm_all_seasons = [oggm_seasonal_change{ ...
            3 * period_idx - 2:3 * period_idx, basin_group_idx}];
        oggm_all_seasons = oggm_all_seasons(:, ...
            reshape([1:4; 5:8; 9:12], 1, []))' ./ 3;
        vas_all_seasons = [vas_seasonal_change{ ...
            3 * period_idx - 2:3 * period_idx, basin_group_idx}];
        vas_all_seasons = vas_all_seasons(:, ...
            reshape([1:4; 5:8; 9:12], 1, []))' ./ 3;

        for row_idx = 1:12
            season_idx = ceil(row_idx / 3);
            scenario_idx = mod(row_idx - 1, 3) + 1;
            for component_idx = 1:3
                data_rows{end + 1, 1} = ...
                    basin_group_names{basin_group_idx}; %#ok<SAGROW>
                data_rows{end, 2} = period_names{period_idx};
                data_rows{end, 3} = ssp_names{scenario_idx};
                data_rows{end, 4} = season_names{season_idx};
                data_rows{end, 5} = 'OGGM';
                data_rows{end, 6} = component_names{component_idx};
                data_rows{end, 7} = ...
                    oggm_all_seasons(row_idx, component_idx);

                data_rows{end + 1, 1} = ...
                    basin_group_names{basin_group_idx}; %#ok<SAGROW>
                data_rows{end, 2} = period_names{period_idx};
                data_rows{end, 3} = ssp_names{scenario_idx};
                data_rows{end, 4} = season_names{season_idx};
                data_rows{end, 5} = 'VAS';
                data_rows{end, 6} = component_names{component_idx};
                data_rows{end, 7} = ...
                    vas_all_seasons(row_idx, component_idx);
            end
        end
    end
end

output_table = cell2table(data_rows, 'VariableNames', ...
    {'Basin', 'Period', 'SSP', 'Season', 'Model', 'Component', 'Value'});
output_file = fullfile(data_dir, 'Runoff_Seasonal_Data.csv');
writetable(output_table, output_file);
fprintf('Seasonal runoff-change data saved to: %s\n', output_file);

%% Calculate seasonal runoff changes from R_season_*.mat files
% Output is a 6-by-3 cell array. Rows combine two periods with three SSPs;
% columns represent the two basin groups and the entire basin. Each cell is
% a 3-by-4 matrix of component-by-season changes.
function seasonal_change = compute_seasonal_change(input_dir)
    scenario_names = ["ssp126", "ssp245", "ssp585"];

    historical_file = fullfile( ...
        input_dir, 'Seasonal', 'R_season_historical.mat');
    assert(isfile(historical_file), ...
        'Missing historical seasonal-runoff file: %s', historical_file);
    loaded = load(historical_file, 'R_season');
    historical_values = loaded.R_season.Variables;

    seasonal_change = cell(6, 3);
    for period_idx = 1:2
        for scenario_idx = 1:3
            future_file = fullfile(input_dir, 'Seasonal', ...
                strcat('R_season_', scenario_names(scenario_idx), ...
                '_future', num2str(period_idx), '.mat'));
            assert(isfile(future_file), ...
                'Missing future seasonal-runoff file: %s', future_file);
            loaded = load(future_file, 'R_season');
            future_values = loaded.R_season.Variables;
            difference = cellfun( ...
                @(historical, future) future - historical, ...
                historical_values, future_values, 'UniformOutput', false);

            for basin_group_idx = 1:3
                seasonal_change{ ...
                    3 * period_idx - 3 + scenario_idx, basin_group_idx} = ...
                    mean(cell2mat(reshape( ...
                    difference(:, basin_group_idx), 1, 1, [])), 3)' .* ...
                    [92, 92, 91, 90.25];
            end
        end
    end
end
