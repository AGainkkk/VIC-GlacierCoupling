%% Compare CMFD runoff contributions from OGGM and VAS
% Each panel shows annual and seasonal contribution fractions for one basin.
% OGGM bars are opaque, while VAS bars are semi-transparent.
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

%% Load seasonal runoff data
oggm_file = fullfile(plot_data_dir, 'OGGM', 'R_season_CMFD.mat');
vas_file = fullfile(plot_data_dir, 'VAS', 'R_season_CMFD.mat');
assert(isfile(oggm_file), 'Missing OGGM seasonal-runoff file: %s', oggm_file);
assert(isfile(vas_file), 'Missing VAS seasonal-runoff file: %s', vas_file);

loaded = load(oggm_file, 'R_season');
runoff_oggm = loaded.R_season;
loaded = load(vas_file, 'R_season');
runoff_vas = loaded.R_season;

%% Calculate annual and seasonal contribution fractions
basin_names = {'ALL', 'I', 'II', 'III', 'IV', 'V', 'VI'}';
season_names = {'Ann', 'Spr', 'Sum', 'Aut', 'Win'};
component_names = {'Glacier', 'Snowmelt', 'Rainfall'};
colors = [76, 124, 188; 226, 135, 67; 155, 224, 140] ./ 255;

contribution_oggm = cell(7, 1);
contribution_vas = cell(7, 1);
for basin_idx = 1:7
    seasonal_contribution = squeeze(mean(runoff_oggm{basin_idx}, 1));
    contribution = zeros(size(seasonal_contribution, 1) + 1, ...
        size(seasonal_contribution, 2));
    contribution(1, :) = sum(seasonal_contribution, 1);
    contribution(2:end, :) = seasonal_contribution;
    contribution = contribution ./ contribution(:, 4) .* 100;
    contribution(:, 4) = [];
    contribution = contribution([1, 3, 4, 5, 2], :);
    contribution(:, [1, 3]) = contribution(:, [3, 1]);
    contribution_oggm{basin_idx} = contribution;

    seasonal_contribution = squeeze(mean(runoff_vas{basin_idx}, 1));
    contribution = zeros(size(seasonal_contribution, 1) + 1, ...
        size(seasonal_contribution, 2));
    contribution(1, :) = sum(seasonal_contribution, 1);
    contribution(2:end, :) = seasonal_contribution;
    contribution = contribution ./ contribution(:, 4) .* 100;
    contribution(:, 4) = [];
    contribution = contribution([1, 3, 4, 5, 2], :);
    contribution(:, [1, 3]) = contribution(:, [3, 1]);
    contribution_vas{basin_idx} = contribution;
end

%% Draw side-by-side stacked bars
x_oggm = (1:5) - 0.22;
x_vas = (1:5) + 0.22;
bar_width = 0.38;

figure;
layout = tiledlayout(2, 4);
layout.TileSpacing = 'compact';
layout.Padding = 'compact';
set(gcf, 'Units', 'centimeters', 'Position', [0, 0, 2.2 * 16, 16]);

for basin_idx = 1:7
    nexttile;
    hold on;
    oggm_bars = bar(x_oggm, contribution_oggm{basin_idx}, bar_width, ...
        'stacked', 'EdgeColor', 'k', 'LineStyle', '-');
    vas_bars = bar(x_vas, contribution_vas{basin_idx}, bar_width, ...
        'stacked', 'EdgeColor', 'k', 'LineStyle', '-');
    [oggm_bars.LineWidth] = deal(1);
    [vas_bars.LineWidth] = deal(1);
    for component_idx = 1:3
        oggm_bars(component_idx).FaceColor = colors(component_idx, :);
        oggm_bars(component_idx).FaceAlpha = 1.00;
        vas_bars(component_idx).FaceColor = colors(component_idx, :);
        vas_bars(component_idx).FaceAlpha = 0.50;
    end
    hold off;

    xlim([0.4, 5.6]);
    xticks(1:5);
    if basin_idx >= 4
        xticklabels(season_names);
    else
        xticklabels([]);
    end
    yticks(0:20:100);
    ylim([0, 100]);
    if basin_idx == 1 || basin_idx == 5
        ylabel('Contribution (%)');
    else
        yticklabels([]);
    end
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
    ax.XAxis.FontSize = 12.5;
    ax.XAxis.FontWeight = 'bold';
    ax.YAxis.FontSize = 12.5;
    ax.YAxis.FontWeight = 'bold';
    set(ax, 'LooseInset', [0, 0, 0, 0]);
end

lgd = legend( ...
    [oggm_bars(1), oggm_bars(2), oggm_bars(3), ...
    vas_bars(1), vas_bars(2), vas_bars(3)], ...
    {'OGGM-Glacier', 'OGGM-Snowmelt', 'OGGM-Rainfall', ...
    'VAS-Glacier', 'VAS-Snowmelt', 'VAS-Rainfall'}, ...
    'NumColumns', 1, 'Box', 'on', 'FontName', 'Times New Roman', ...
    'FontSize', 12, 'FontWeight', 'bold', ...
    'EdgeColor', 'k', 'LineWidth', 1);
lgd.Layout.Tile = 8;
set(gcf, 'Color', [1, 1, 1]);

exportgraphics(gcf, ...
    fullfile(figure_dir, 'Runoff_Contribution_CMFD_Combined.png'), ...
    'Resolution', 600);

%% Export contribution fractions
data_rows = {};
for basin_idx = 1:7
    for season_idx = 1:5
        for component_idx = 1:3
            data_rows{end + 1, 1} = basin_names{basin_idx}; %#ok<SAGROW>
            data_rows{end, 2} = season_names{season_idx};
            data_rows{end, 3} = 'OGGM';
            data_rows{end, 4} = component_names{component_idx};
            data_rows{end, 5} = ...
                contribution_oggm{basin_idx}(season_idx, component_idx);

            data_rows{end + 1, 1} = basin_names{basin_idx}; %#ok<SAGROW>
            data_rows{end, 2} = season_names{season_idx};
            data_rows{end, 3} = 'VAS';
            data_rows{end, 4} = component_names{component_idx};
            data_rows{end, 5} = ...
                contribution_vas{basin_idx}(season_idx, component_idx);
        end
    end
end

output_table = cell2table(data_rows, 'VariableNames', ...
    {'Basin', 'Season', 'Model', 'Component', 'Contribution_pct'});
output_file = fullfile(data_dir, 'Runoff_Contribution_CMFD.csv');
writetable(output_table, output_file);
fprintf('CMFD contribution data saved to: %s\n', output_file);
