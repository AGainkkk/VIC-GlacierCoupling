%% Compare future runoff contributions from OGGM and VAS
% Each panel shows six SSP-period groups. OGGM bars are opaque and VAS bars
% are semi-transparent.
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

%% Settings and input paths
basin_names = {'ALL', 'I', 'II', 'III', 'IV', 'V', 'VI'}';
font_size = 14;
scenario_names = ["ssp126", "ssp245", "ssp585"];
period_indices = {[7, 36], [57, 86]};
oggm_data_dir = fullfile(plot_data_dir, 'OGGM');
vas_data_dir = fullfile(plot_data_dir, 'VAS');

% Component colors are ordered as glacier, snowmelt, and rainfall.
colors = [76, 124, 188; 226, 135, 67; 155, 224, 140] ./ 255;
x_oggm = (1:6) - 0.22;
x_vas = (1:6) + 0.22;
bar_width = 0.38;

%% Calculate OGGM and VAS contribution fractions
% Row index: (scenario - 1) * 6 + (period - 1) * 3 +
% [rainfall; snowmelt; glacier].
contribution_oggm = compute_future_contributions( ...
    oggm_data_dir, scenario_names, period_indices);
contribution_vas = compute_future_contributions( ...
    vas_data_dir, scenario_names, period_indices);

%% Draw side-by-side stacked bars
figure;
layout = tiledlayout(4, 2);
layout.TileSpacing = 'compact';
layout.Padding = 'compact';
set(gcf, 'Units', 'centimeters', 'Position', [0, 0, 21 * 1.05, 9 * 3.6]);

for basin_idx = 1:7
    nexttile;
    hold on;

    oggm_panel = reshape(contribution_oggm(:, basin_idx), 3, [])';
    vas_panel = reshape(contribution_vas(:, basin_idx), 3, [])';
    oggm_panel = oggm_panel([1, 3, 5, 2, 4, 6], :);
    vas_panel = vas_panel([1, 3, 5, 2, 4, 6], :);
    % Reorder [rainfall, snowmelt, glacier] to match the plotting colors.
    oggm_panel(:, [1, 3]) = oggm_panel(:, [3, 1]);
    vas_panel(:, [1, 3]) = vas_panel(:, [3, 1]);

    oggm_bars = bar(x_oggm, oggm_panel, bar_width, ...
        'stacked', 'EdgeColor', 'k', 'LineStyle', '-');
    vas_bars = bar(x_vas, vas_panel, bar_width, ...
        'stacked', 'EdgeColor', 'k', 'LineStyle', '-');
    [oggm_bars.LineWidth] = deal(1);
    [vas_bars.LineWidth] = deal(1);
    for component_idx = 1:3
        oggm_bars(component_idx).FaceColor = colors(component_idx, :);
        oggm_bars(component_idx).FaceAlpha = 1.00;
        vas_bars(component_idx).FaceColor = colors(component_idx, :);
        vas_bars(component_idx).FaceAlpha = 0.50;
    end

    plot([3.5, 3.5], [0, 100], 'k--', 'LineWidth', 1);
    hold off;

    xlim([0.4, 6.6]);
    xticks(1:6);
    if basin_idx == 6 || basin_idx == 7
        xticklabels({'SSP126', 'SSP245', 'SSP585', ...
            'SSP126', 'SSP245', 'SSP585'});
    else
        xticklabels([]);
    end
    ylim([0, 100]);
    yticks(0:20:100);
    if mod(basin_idx, 2) == 1
        ylabel('Contribution (%)');
    else
        yticklabels([]);
    end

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
    ax.XAxis.FontSize = font_size;
    ax.XAxis.FontWeight = 'bold';
    ax.YAxis.FontSize = font_size;
    ax.YAxis.FontWeight = 'bold';
    set(ax, 'LooseInset', [0, 0, 0, 0]);
end

lgd = legend( ...
    [oggm_bars(1), oggm_bars(2), oggm_bars(3), ...
    vas_bars(1), vas_bars(2), vas_bars(3)], ...
    {'OGGM-Glacier', 'OGGM-Snowmelt', 'OGGM-Rainfall', ...
    'VAS-Glacier', 'VAS-Snowmelt', 'VAS-Rainfall'}, ...
    'NumColumns', 1, 'Box', 'on', 'FontName', 'Times New Roman', ...
    'FontSize', font_size, 'FontWeight', 'bold', ...
    'EdgeColor', 'k', 'LineWidth', 1);
lgd.Layout.Tile = 8;
set(gcf, 'Color', [1, 1, 1]);

exportgraphics(gcf, ...
    fullfile(figure_dir, 'Runoff_Contribution_Future_Combined.png'), ...
    'Resolution', 600);

%% Export contribution fractions
period_names = {'2021-2050', '2071-2100'};
ssp_names = {'SSP126', 'SSP245', 'SSP585'};
component_names = {'Rainfall', 'Snowmelt', 'Glacier'};
data_rows = {};
for basin_idx = 1:7
    for scenario_idx = 1:3
        for period_idx = 1:2
            for component_idx = 1:3
                row_idx = (scenario_idx - 1) * 6 + ...
                    (period_idx - 1) * 3 + component_idx;
                data_rows{end + 1, 1} = basin_names{basin_idx}; %#ok<SAGROW>
                data_rows{end, 2} = period_names{period_idx};
                data_rows{end, 3} = ssp_names{scenario_idx};
                data_rows{end, 4} = component_names{component_idx};
                data_rows{end, 5} = contribution_oggm(row_idx, basin_idx);
                data_rows{end, 6} = contribution_vas(row_idx, basin_idx);
            end
        end
    end
end

output_table = cell2table(data_rows, 'VariableNames', ...
    {'Basin', 'Period', 'SSP', 'Component', ...
    'OGGM_Contribution_pct', 'VAS_Contribution_pct'});
output_file = fullfile(data_dir, 'Runoff_Contribution_Future.csv');
writetable(output_table, output_file);
fprintf('Future contribution data saved to: %s\n', output_file);

%% Calculate future runoff contributions from annual runoff files
function contribution = compute_future_contributions( ...
        input_dir, scenario_names, period_indices)
    contribution = zeros(18, 7);
    for scenario_idx = 1:numel(scenario_names)
        input_file = fullfile(input_dir, ...
            strcat('R_year_', scenario_names(scenario_idx), '.mat'));
        assert(isfile(input_file), ...
            'Missing annual-runoff file: %s', input_file);
        loaded = load(input_file, 'R_year');
        annual_runoff = loaded.R_year;
        if istimetable(annual_runoff) || istable(annual_runoff)
            future_runoff = annual_runoff.Variables;
        else
            future_runoff = annual_runoff;
        end

        for period_idx = 1:numel(period_indices)
            idx = period_indices{period_idx};
            for basin_idx = 1:7
                runoff_all = cat(3, future_runoff{:, basin_idx});
                gcm_count = size(runoff_all, 3);
                contribution_by_gcm = zeros(3, gcm_count);
                for gcm_idx = 1:gcm_count
                    runoff_gcm = runoff_all(:, :, gcm_idx);
                    period_mean = mean( ...
                        runoff_gcm(idx(1):idx(2), :), 1);
                    contribution_by_gcm(:, gcm_idx) = ...
                        period_mean(1:3) / period_mean(4) * 100;
                end
                mean_contribution = mean(contribution_by_gcm, 2);

                row_base = (scenario_idx - 1) * 6 + ...
                    (period_idx - 1) * 3;
                contribution(row_base + 1, basin_idx) = mean_contribution(1);
                contribution(row_base + 2, basin_idx) = mean_contribution(2);
                contribution(row_base + 3, basin_idx) = mean_contribution(3);
            end
        end
    end
end
