%% Evaluate seasonal bias-correction performance
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');

raw_file = fullfile(plot_data_dir, 'GCM_dbc0_season.mat');
corrected_file = fullfile(plot_data_dir, 'GCM_dbc_season.mat');
reference_file = fullfile(plot_data_dir, 'CMFD_season.mat');
assert(isfile(raw_file), 'Missing uncorrected seasonal GCM file: %s', raw_file);
assert(isfile(corrected_file), ...
    'Missing bias-corrected seasonal GCM file: %s', corrected_file);
assert(isfile(reference_file), ...
    'Missing seasonal CMFD reference file: %s', reference_file);

raw = load(raw_file, 'Season_Mean', 'Season_10th', 'Season_90th');
corrected = load( ...
    corrected_file, 'Season_Mean', 'Season_10th', 'Season_90th');
reference = load(reference_file, ...
    'CMFD_season_mean', 'CMFD_season_10th', 'CMFD_season_90th');

gcm_season = {
    raw.Season_Mean, raw.Season_10th, raw.Season_90th;
    corrected.Season_Mean, corrected.Season_10th, corrected.Season_90th
};
reference_season = {
    reference.CMFD_season_mean, ...
    reference.CMFD_season_10th, ...
    reference.CMFD_season_90th
};

rmse_values = cell(2, 9);
for correction_idx = 1:2
    for gcm_idx = 1:12
        % Precipitation.
        rmse_values{correction_idx, 1}(gcm_idx, :) = rmse( ...
            gcm_season{correction_idx, 1}{gcm_idx}.pre, ...
            reference_season{1}.pre, 2)';
        rmse_values{correction_idx, 2}(gcm_idx, :) = rmse( ...
            gcm_season{correction_idx, 2}{gcm_idx}.pre, ...
            reference_season{2}.pre, 2)';
        rmse_values{correction_idx, 3}(gcm_idx, :) = rmse( ...
            gcm_season{correction_idx, 3}{gcm_idx}.pre, ...
            reference_season{3}.pre, 2)';

        % Maximum temperature.
        rmse_values{correction_idx, 4}(gcm_idx, :) = rmse( ...
            gcm_season{correction_idx, 1}{gcm_idx}.tmax, ...
            reference_season{1}.tmax, 2)';
        rmse_values{correction_idx, 5}(gcm_idx, :) = rmse( ...
            gcm_season{correction_idx, 2}{gcm_idx}.tmax, ...
            reference_season{2}.tmax, 2)';
        rmse_values{correction_idx, 6}(gcm_idx, :) = rmse( ...
            gcm_season{correction_idx, 3}{gcm_idx}.tmax, ...
            reference_season{3}.tmax, 2)';

        % Minimum temperature.
        rmse_values{correction_idx, 7}(gcm_idx, :) = rmse( ...
            gcm_season{correction_idx, 1}{gcm_idx}.tmin, ...
            reference_season{1}.tmin, 2)';
        rmse_values{correction_idx, 8}(gcm_idx, :) = rmse( ...
            gcm_season{correction_idx, 2}{gcm_idx}.tmin, ...
            reference_season{2}.tmin, 2)';
        rmse_values{correction_idx, 9}(gcm_idx, :) = rmse( ...
            gcm_season{correction_idx, 3}{gcm_idx}.tmin, ...
            reference_season{3}.tmin, 2)';
    end
end

season_names = ["Spring", "Summer", "Autumn", "Winter"];
statistic_names = ["Mean", "10th percentile", "90th percentile"];
panel_labels = ["(a)", "(b)"];

layout = tiledlayout(6, 3);
layout.TileSpacing = 'compact';
layout.Padding = 'compact';
set(gcf, 'Units', 'centimeters', 'Position', [5, 5, 32, 36]);

for correction_idx = 1:2
    for metric_idx = 1:9
        nexttile((correction_idx - 1) * 9 + metric_idx);
        boxchart(rmse_values{correction_idx, metric_idx}, ...
            'BoxFaceColor', [1.00, 0.00, 0.00], ...
            'BoxEdgeColor', [0, 0, 0], ...
            'BoxMedianLineColor', [0.82, 0.02, 0.55], ...
            'MarkerColor', [1, 0, 0]);

        column_idx = mod(metric_idx - 1, 3) + 1;
        row_idx = ceil(metric_idx / 3);
        if row_idx == 1
            title(statistic_names(column_idx), ...
                'FontWeight', 'bold', 'FontName', 'Times New Roman');
        end

        if column_idx == 1
            switch row_idx
                case 1
                    ylabel('Precipitation RMSE (mm day^{-1})');
                case 2
                    ylabel('T_{max} RMSE (^{\circ}C)');
                case 3
                    ylabel('T_{min} RMSE (^{\circ}C)');
            end
        end

        if row_idx == 3
            xticklabels(season_names);
        else
            xticks([]);
        end

        ax = gca;
        ax.FontName = 'Times New Roman';
        ax.FontSize = 12;
        ax.FontWeight = 'bold';
        ax.LineWidth = 1;
        ax.TickDir = 'out';
        ax.Box = 'on';
        ax.TickLength = [0.005, 0.005];
        set(ax, 'LooseInset', [0, 0, 0, 0]);
    end
end

annotation('textbox', [0.01, 0.955, 0.05, 0.04], ...
    'String', panel_labels(1), 'LineStyle', 'none', ...
    'FontSize', 18, 'FontWeight', 'bold', ...
    'FontName', 'Times New Roman');
annotation('textbox', [0.01, 0.475, 0.05, 0.04], ...
    'String', panel_labels(2), 'LineStyle', 'none', ...
    'FontSize', 18, 'FontWeight', 'bold', ...
    'FontName', 'Times New Roman');

output_dir = fullfile(script_dir, 'picture');
if ~isfolder(output_dir)
    mkdir(output_dir);
end
saveas(gcf, fullfile(output_dir, 'box_DBC.png'));

%% Plot projected meteorological changes
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');

annual_mean_file = fullfile(plot_data_dir, 'GCM_meteo_AnnualMean.mat');
assert(isfile(annual_mean_file), ...
    'Missing annual meteorological-mean file: %s', annual_mean_file);
loaded = load(annual_mean_file, 'GCM_meteo_AnnualMean');
annual_mean = loaded.GCM_meteo_AnnualMean.Variables;

time = datetime(1985:2100, 1, 1);
colors = [155, 224, 140; 226, 135, 67; ...
    76, 124, 188; 119, 101, 136] ./ 255;
basin_names = {'ALL', 'I', 'II', 'III', 'IV', 'V', 'VI'}';
variable_names = {'Precipitation change (%)', ...
    'Temperature change (^{\circ}C)'};

layout = tiledlayout(7, 2);
layout.TileSpacing = 'compact';
layout.Padding = 'compact';
set(gcf, 'Units', 'centimeters', 'Position', [0, 0, 18, 32]);

for variable_idx = 1:2
    for basin_idx = 1:7
        nexttile(variable_idx + 2 * basin_idx - 2);
        hold on;
        plot_handles = gobjects(3, 1);
        for scenario_idx = 1:3
            if variable_idx == 1
                projected_values = cell2mat([ ...
                    annual_mean{1, basin_idx}(variable_idx, :); ...
                    annual_mean{scenario_idx + 1, basin_idx}(variable_idx, :)]) ...
                    ./ mean(cell2mat( ...
                    annual_mean{1, basin_idx}(variable_idx, :)), 1) - 1;
                projected_values = projected_values .* 100;
            else
                maximum_temperature = cell2mat([ ...
                    annual_mean{1, basin_idx}(2, :); ...
                    annual_mean{scenario_idx + 1, basin_idx}(2, :)]) ...
                    - mean(cell2mat(annual_mean{1, basin_idx}(2, :)), 1);
                minimum_temperature = cell2mat([ ...
                    annual_mean{1, basin_idx}(3, :); ...
                    annual_mean{scenario_idx + 1, basin_idx}(3, :)]) ...
                    - mean(cell2mat(annual_mean{1, basin_idx}(3, :)), 1);
                projected_values = 0.5 .* ...
                    (maximum_temperature + minimum_temperature);
            end
            ensemble_mean = mean(projected_values, 2);

            plot_handles(scenario_idx) = plot( ...
                time, ensemble_mean, ...
                'Color', colors(scenario_idx, :), 'LineWidth', 2);
            fill([time, fliplr(time)], ...
                [(ensemble_mean + std(projected_values, 0, 2))', ...
                fliplr((ensemble_mean - std(projected_values, 0, 2))')], ...
                colors(scenario_idx, :), ...
                'EdgeColor', 'none', 'FaceAlpha', 0.3);
        end

        if basin_idx == 1
            title(variable_names{variable_idx}, ...
                'FontWeight', 'bold', 'FontSize', 12);
        else
            ylabel('');
        end
        text(0.025, 0.9, ['(', basin_names{basin_idx}, ')'], ...
            'Units', 'normalized', 'FontSize', 12, ...
            'FontWeight', 'bold', 'FontName', 'Times New Roman', ...
            'Color', 'black');

        xlim([time(31), time(116)]);
        xticks([time(31), time(66:50:116)]);
        xtickformat('yyyy');
        ax = gca;
        ax.FontName = 'Times New Roman';
        ax.FontSize = 12;
        ax.FontWeight = 'bold';
        ax.LineWidth = 1;
        ax.TickDir = 'out';
        ax.Box = 'on';
        ax.TickLength = [0.005, 0.005];
        set(ax, 'LooseInset', [0, 0, 0, 0]);
        hold off;
    end
end

lgd = legend(plot_handles, {'SSP126', 'SSP245', 'SSP585'});
lgd.Layout.Tile = 'south';
lgd.NumColumns = 3;
lgd.FontSize = 10;
