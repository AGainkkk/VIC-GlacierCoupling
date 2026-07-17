%% Plot historical CMFD trends
clc; clear; close all;
script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');

load(fullfile(plot_data_dir, 'CMFD_meteo_AnnualMean.mat'), ...
    'CMFD_meteo_AnnualMean');
load(fullfile(plot_data_dir, 'R_year_CMFD.mat'), 'R_year');

years = 1985:2014;
basin_names = {'ALL', 'I', 'II', 'III', 'IV', 'V', 'VI'};
y_labels = { ...
    'Precipitation (mm)', 'T_{max} (°C)', 'T_{min} (°C)', ...
    'Rainfall runoff (mm)', 'Snowmelt runoff (mm)', ...
    'Glacier runoff (mm)', 'Total runoff (mm)'};
trend_units = { ...
    'mm yr^{-1}', '°C yr^{-1}', '°C yr^{-1}', ...
    'mm yr^{-1}', 'mm yr^{-1}', 'mm yr^{-1}', 'mm yr^{-1}'};

% Significance values corresponding to variables (rows) and basins (columns).
significance = [ ...
    0.06, 0.14, 0.89, 0.16, 0.10, 0.07, 0.01; ...
    0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00; ...
    0.01, 0.03, 0.30, 0.01, 0.00, 0.00, 0.14; ...
    0.04, 0.03, 0.94, 0.10, 0.59, 0.24, 0.01; ...
    0.09, 0.00, 0.89, 0.43, 0.59, 0.62, 0.01; ...
    0.00, 0.00, 0.01, 0.00, 0.00, 0.25, 0.00; ...
    0.03, 0.02, 0.07, 0.05, 0.50, 0.23, 0.02];

for basin_idx = 1:7
    layout = tiledlayout(7, 1);
    layout.TileSpacing = 'compact';
    layout.Padding = 'compact';
    set(gcf, 'Units', 'centimeters', 'Position', [0, 0, 9 * 1.75, 16 * 1.75]);

    % Convert daily mean precipitation to an annual total.
    CMFD_meteo_AnnualMean{1, basin_idx}{1} = ...
        CMFD_meteo_AnnualMean{1, basin_idx}{1} .* 365;

    for variable_idx = 1:7
        nexttile;
        if variable_idx < 4
            values = CMFD_meteo_AnnualMean{variable_idx, basin_idx}{1};
        else
            values = R_year{basin_idx}(:, variable_idx - 3);
        end

        plot_time_series(years, values);
        coefficients = theil_sen_fit(years, values);
        if significance(variable_idx, basin_idx) < 0.05
            trend_label = sprintf('%.2f %s *', ...
                coefficients(1), trend_units{variable_idx});
        else
            trend_label = sprintf('%.2f %s', ...
                coefficients(1), trend_units{variable_idx});
        end
        text(0.02, 0.90, trend_label, 'Units', 'normalized', ...
            'FontName', 'Times New Roman', 'FontSize', 12, ...
            'FontWeight', 'bold', 'Color', 'r');

        ylabel(y_labels{variable_idx});
        if variable_idx == 1
            title(basin_names{basin_idx});
        end
        xlim([years(1), years(end) + 1]);
        xticks([years(1:5:26), years(end) + 1]);
        if variable_idx ~= 7
            xticklabels([]);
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

function plot_time_series(years, values)
%PLOT_TIME_SERIES Plot raw values and their Theil-Sen trend.
    if numel(years) ~= numel(values)
        error('Plot_CMFD:LengthMismatch', ...
            'The year and data vectors must have the same length.');
    end

    coefficients = theil_sen_fit(years, values);
    fitted_values = polyval(coefficients, years);
    hold on;
    plot(years, values, 'k-o', 'LineWidth', 1, 'MarkerSize', 4, ...
        'MarkerFaceColor', 'black');
    plot(years, fitted_values, 'r--', 'LineWidth', 1.5);
end

function coefficients = theil_sen_fit(predictor, response)
%THEIL_SEN_FIT Estimate a Theil-Sen slope and corresponding intercept.
%   COEFFICIENTS has the same [slope, intercept] form returned by POLYFIT.

    predictor = predictor(:);
    response = response(:);
    point_count = numel(response);
    if point_count < 2
        error('Plot_CMFD:InsufficientData', ...
            'At least two data points are required for a trend estimate.');
    end

    slopes = zeros(point_count * (point_count - 1) / 2, 1);
    slope_count = 0;
    for first_idx = 1:point_count
        for second_idx = first_idx + 1:point_count
            if predictor(second_idx) ~= predictor(first_idx)
                slope_count = slope_count + 1;
                slopes(slope_count) = ...
                    (response(second_idx) - response(first_idx)) / ...
                    (predictor(second_idx) - predictor(first_idx));
            end
        end
    end

    if slope_count == 0
        error('Plot_CMFD:ConstantPredictor', ...
            'The predictor must contain at least two distinct values.');
    end
    sen_slope = median(slopes(1:slope_count));
    sen_intercept = median(response - sen_slope * predictor);
    coefficients = [sen_slope, sen_intercept];
end
