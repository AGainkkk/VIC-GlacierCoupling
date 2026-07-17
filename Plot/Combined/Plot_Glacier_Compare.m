%% Compare projected glacier retreat from OGGM and VAS
% Panels (a) and (b) show glacier-area loss in 2050 and 2100, respectively.
% Hollow markers denote OGGM, filled markers denote VAS, and colors denote SSPs.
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

%% Load glacier-area data
oggm_area_file = fullfile(plot_data_dir, 'OGGM', 'OGGM_GCM_AREA.mat');
vas_area_file = fullfile(plot_data_dir, 'VAS', 'VAS_GCM_AREA.mat');
assert(isfile(oggm_area_file), 'Missing OGGM glacier-area file: %s', oggm_area_file);
assert(isfile(vas_area_file), 'Missing VAS glacier-area file: %s', vas_area_file);

loaded = load(oggm_area_file, 'Sub_Area');
area_oggm = loaded.Sub_Area;
loaded = load(vas_area_file, 'Sub_Area');
area_vas = loaded.Sub_Area;

%% Plot settings
basin_names = {'ALL', 'I', 'II', 'III', 'IV', 'V', 'VI'};
scenario_names = {'SSP126', 'SSP245', 'SSP585'};
colors = [155, 224, 140; 226, 135, 67; 76, 124, 188] ./ 255;

% Sub_Area{ii} is arranged as time (1985-2100) by basin by GCM.
% The retained source indexing uses row 2 as the baseline, row 37 for 2050,
% and row 87 for 2100.
idx_base = 2;
idx_2050 = 37;
idx_2100 = 87;

%% Calculate glacier-area loss for each basin and SSP
loss_2050_oggm = zeros(7, 3);
loss_2050_vas = zeros(7, 3);
loss_2100_oggm = zeros(7, 3);
loss_2100_vas = zeros(7, 3);

for scenario_idx = 1:3
    mean_oggm = mean(area_oggm{scenario_idx + 1}, 3);
    mean_vas = mean(area_vas{scenario_idx + 1}, 3);
    loss_2050_oggm(:, scenario_idx) = ...
        (100 - 100 * mean_oggm(idx_2050, :) ./ mean_oggm(idx_base, :))';
    loss_2100_oggm(:, scenario_idx) = ...
        (100 - 100 * mean_oggm(idx_2100, :) ./ mean_oggm(idx_base, :))';
    loss_2050_vas(:, scenario_idx) = ...
        (100 - 100 * mean_vas(idx_2050, :) ./ mean_vas(idx_base, :))';
    loss_2100_vas(:, scenario_idx) = ...
        (100 - 100 * mean_vas(idx_2100, :) ./ mean_vas(idx_base, :))';
end

difference_2050 = loss_2050_oggm - loss_2050_vas;
difference_2100 = loss_2100_oggm - loss_2100_vas;

%% Export glacier-area loss data
Basin = repmat(basin_names(:), 3, 1);
SSP = repmat(scenario_names(:), 7, 1);
output_table = table(Basin, SSP, ...
    loss_2050_oggm(:), loss_2050_vas(:), difference_2050(:), ...
    loss_2100_oggm(:), loss_2100_vas(:), difference_2100(:), ...
    'VariableNames', {'Basin', 'SSP', ...
    'OGGM_2050_Loss_pct', 'VAS_2050_Loss_pct', 'Diff_2050_pct', ...
    'OGGM_2100_Loss_pct', 'VAS_2100_Loss_pct', 'Diff_2100_pct'});
writetable(output_table, fullfile(data_dir, 'Glacier_Loss_Rate.csv'));

%% Print agreement statistics
fprintf('\n=== OGGM versus VAS agreement metrics ===\n');
fprintf('2050 mean |OGGM - VAS| = %.2f %%, maximum |OGGM - VAS| = %.2f %%\n', ...
    mean(abs(difference_2050(:))), max(abs(difference_2050(:))));
fprintf('2100 mean |OGGM - VAS| = %.2f %%, maximum |OGGM - VAS| = %.2f %%\n', ...
    mean(abs(difference_2100(:))), max(abs(difference_2100(:))));
[~, max_idx] = max(abs(difference_2100(:)));
[basin_idx, scenario_idx] = ind2sub(size(difference_2100), max_idx);
fprintf('Largest 2100 divergence: basin %s under %s.\n', ...
    basin_names{basin_idx}, scenario_names{scenario_idx});

%% Draw dumbbell plots
figure;
tiledlayout(1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
set(gcf, 'Units', 'centimeters', 'Position', [0, 0, 18, 16]);

for panel_idx = 1:2
    nexttile;
    hold on;
    if panel_idx == 1
        loss_oggm = loss_2050_oggm;
        loss_vas = loss_2050_vas;
        panel_title = '(a) 2050';
    else
        loss_oggm = loss_2100_oggm;
        loss_vas = loss_2100_vas;
        panel_title = '(b) 2100';
    end

    scenario_handles = gobjects(3, 1);
    for basin_idx = 1:7
        for scenario_idx = 1:3
            y_value = basin_idx + (scenario_idx - 2) * 0.22;
            oggm_value = loss_oggm(basin_idx, scenario_idx);
            vas_value = loss_vas(basin_idx, scenario_idx);
            scenario_handles(scenario_idx) = plot( ...
                [oggm_value, vas_value], [y_value, y_value], '-', ...
                'Color', colors(scenario_idx, :), 'LineWidth', 1.5);
            plot(oggm_value, y_value, 'o', ...
                'MarkerEdgeColor', colors(scenario_idx, :), ...
                'MarkerFaceColor', 'w', 'MarkerSize', 7, 'LineWidth', 1.5);
            plot(vas_value, y_value, 'o', ...
                'MarkerEdgeColor', colors(scenario_idx, :), ...
                'MarkerFaceColor', colors(scenario_idx, :), ...
                'MarkerSize', 7, 'LineWidth', 1.5);
        end
    end

    set(gca, 'YTick', 1:7, 'YTickLabel', basin_names, 'YDir', 'reverse');
    ylim([0.3, 7.7]);
    xlabel('Glacier-area loss (%)');
    title(panel_title, 'FontWeight', 'bold');
    grid on;
    ax = gca;
    ax.FontName = 'Times New Roman';
    ax.FontSize = 12;
    ax.FontWeight = 'bold';
    ax.LineWidth = 1;
    ax.TickDir = 'out';
    ax.Box = 'on';
    ax.TickLength = [0.005, 0.005];
    ax.GridAlpha = 0.15;
    ax.TitleHorizontalAlignment = 'left';
    hold off;

    if panel_idx == 1
        legend_scenario_handles = scenario_handles;
    end
end

% Use neutral markers for model labels so marker fill is not confused with SSP color.
hold on;
oggm_legend_handle = plot(nan, nan, 'o', ...
    'MarkerEdgeColor', 'k', 'MarkerFaceColor', 'w', ...
    'MarkerSize', 7, 'LineWidth', 1.5);
vas_legend_handle = plot(nan, nan, 'o', ...
    'MarkerEdgeColor', 'k', 'MarkerFaceColor', 'k', ...
    'MarkerSize', 7, 'LineWidth', 1.5);
hold off;

legend_handles = [legend_scenario_handles(1), legend_scenario_handles(2), ...
    legend_scenario_handles(3), oggm_legend_handle, vas_legend_handle];
legend_labels = {'SSP126', 'SSP245', 'SSP585', 'OGGM', 'VAS'};
lgd = legend(legend_handles, legend_labels, ...
    'Orientation', 'horizontal', 'NumColumns', 5, 'FontSize', 12);
lgd.Box = 'on';
lgd.Layout.Tile = 'south';

exportgraphics(gcf, fullfile(figure_dir, 'Glacier_OGGM_VAS_diff.png'), ...
    'Resolution', 600);
