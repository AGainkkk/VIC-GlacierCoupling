%% Compare monthly VIC-VAS and VIC-OGGM streamflow
clc; clear; close all;
script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(script_dir);
addpath(project_root);
cfg = setup_project();

observations_file = require_configured_path( ...
    cfg.streamflow_observations_file, 'streamflow_observations_file');
metadata_file = require_configured_path( ...
    cfg.streamflow_metadata_file, 'streamflow_metadata_file');
oggm_results_dir = require_configured_path( ...
    cfg.oggm_routing_results_dir, 'oggm_routing_results_dir');
vas_results_dir = require_configured_path( ...
    cfg.vas_routing_results_dir, 'vas_routing_results_dir');

load(observations_file, 'OBS');
load(metadata_file, 'base');

period_labels = struct('calibration', 'Calibration', 'validation', 'Validation');
y_label = 'Normalized streamflow';
legend_labels = {'VIC-VAS', 'VIC-OGGM', 'Observed'};

% slanCL is an external scientific color-map utility.
colors = slanCL(1033);
station_names = {'S1', 'S2', 'S3', 'S4', 'S5', 'S6', 'S7'};

output_dir = fullfile(script_dir, 'output');
if ~isfolder(output_dir)
    mkdir(output_dir);
end

metric_variables = { ...
    'Station', 'Period', 'N_Days', 'Obs_Mean', ...
    'VAS_NSE', 'VAS_lnNSE', 'VAS_KGE', 'VAS_WE_percent', ...
    'OGGM_NSE', 'OGGM_lnNSE', 'OGGM_KGE', 'OGGM_WE_percent', ...
    'Period_Start', 'Period_End'};
% Store two metric rows for each of the six plotted stations.
metric_rows = cell(12, numel(metric_variables));

figure;
set(gcf, 'Units', 'centimeters', 'Position', [1, 1, 42, 18]);
layout = tiledlayout(2, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
set(gcf, 'DefaultAxesFontName', 'Times New Roman');
set(gcf, 'DefaultTextFontName', 'Times New Roman');

for plot_idx = 1:6
    station_idx = plot_idx + 1; % The first station is excluded from this figure.
    sim_cal_oggm = read_simulated_flow(base, station_idx, oggm_results_dir, true);
    sim_val_oggm = read_simulated_flow(base, station_idx, oggm_results_dir, false);
    sim_cal_vas = read_simulated_flow(base, station_idx, vas_results_dir, true);
    sim_val_vas = read_simulated_flow(base, station_idx, vas_results_dir, false);

    observed_dates = datetime(OBS{station_idx, 1}(1), 1, 1): ...
        datetime(OBS{station_idx, 1}(end), 12, 31);
    simulated_dates = datetime(sim_cal_oggm{station_idx, 1}(1), 1, 1): ...
        datetime(sim_val_oggm{station_idx, 1}(end), 12, 31);
    [daily_dates, observed_idx, simulated_idx] = intersect( ...
        observed_dates, simulated_dates);
    observed_flow = OBS{station_idx, 2}(observed_idx);
    oggm_flow = [sim_cal_oggm{station_idx, 2}; sim_val_oggm{station_idx, 2}];
    vas_flow = [sim_cal_vas{station_idx, 2}; sim_val_vas{station_idx, 2}];
    oggm_flow = oggm_flow(simulated_idx);
    vas_flow = vas_flow(simulated_idx);

    % Aggregate daily values to monthly means.
    daily_data = timetable(daily_dates', observed_flow, oggm_flow, vas_flow, ...
        'VariableNames', {'Observed', 'OGGM', 'VAS'});
    monthly_data = retime(daily_data, 'monthly', 'mean');
    monthly_dates = monthly_data.Time;
    observed_monthly = monthly_data.Observed;
    oggm_monthly = monthly_data.OGGM;
    vas_monthly = monthly_data.VAS;

    % Normalize all series by the mean observed monthly streamflow.
    observed_monthly_mean = mean(observed_monthly, 'omitnan');
    observed_normalized = observed_monthly / observed_monthly_mean;
    oggm_normalized = oggm_monthly / observed_monthly_mean;
    vas_normalized = vas_monthly / observed_monthly_mean;

    % Daily NSE values are retained for the period annotations.
    [~, nse_cal_oggm, ~] = calculate_metrics(OBS, sim_cal_oggm, station_idx);
    [~, nse_val_oggm, ~] = calculate_metrics(OBS, sim_val_oggm, station_idx);
    [~, nse_cal_vas, ~] = calculate_metrics(OBS, sim_cal_vas, station_idx);
    [~, nse_val_vas, ~] = calculate_metrics(OBS, sim_val_vas, station_idx);

    calibration_start = datetime(base.VIC.cal_time(station_idx, 1), 1, 1);
    calibration_end = datetime(base.VIC.cal_time(station_idx, 2), 12, 31);
    validation_start = datetime(base.VIC.val_time(station_idx, 1), 1, 1);
    validation_end = datetime(base.VIC.val_time(station_idx, 2), 12, 31);

    daily_dates_column = daily_dates(:);
    calibration_mask = daily_dates_column >= calibration_start & ...
        daily_dates_column <= calibration_end;
    validation_mask = daily_dates_column >= validation_start & ...
        daily_dates_column <= validation_end;

    vas_calibration = compute_daily_metrics( ...
        observed_flow(calibration_mask), vas_flow(calibration_mask));
    oggm_calibration = compute_daily_metrics( ...
        observed_flow(calibration_mask), oggm_flow(calibration_mask));
    vas_validation = compute_daily_metrics( ...
        observed_flow(validation_mask), vas_flow(validation_mask));
    oggm_validation = compute_daily_metrics( ...
        observed_flow(validation_mask), oggm_flow(validation_mask));

    calibration_row = 2 * plot_idx - 1;
    validation_row = 2 * plot_idx;
    metric_rows(calibration_row, :) = { ...
        station_names{station_idx}, 'Calibration', sum(calibration_mask), ...
        mean(observed_flow(calibration_mask), 'omitnan'), ...
        vas_calibration.NSE, vas_calibration.lnNSE, ...
        vas_calibration.KGE, vas_calibration.WE, ...
        oggm_calibration.NSE, oggm_calibration.lnNSE, ...
        oggm_calibration.KGE, oggm_calibration.WE, ...
        iso_date(calibration_start), iso_date(calibration_end)};
    metric_rows(validation_row, :) = { ...
        station_names{station_idx}, 'Validation', sum(validation_mask), ...
        mean(observed_flow(validation_mask), 'omitnan'), ...
        vas_validation.NSE, vas_validation.lnNSE, ...
        vas_validation.KGE, vas_validation.WE, ...
        oggm_validation.NSE, oggm_validation.lnNSE, ...
        oggm_validation.KGE, oggm_validation.WE, ...
        iso_date(validation_start), iso_date(validation_end)};

    nexttile(plot_idx);
    set(gca, 'LineWidth', 1.4, 'FontWeight', 'bold', 'Box', 'on', ...
        'FontSize', 12, 'FontName', 'Times New Roman');
    hold on;
    plot(monthly_dates, vas_normalized, 'Color', colors(2, :), 'LineWidth', 1.4);
    plot(monthly_dates, oggm_normalized, 'Color', colors(1, :), 'LineWidth', 1.4);
    plot(monthly_dates, observed_normalized, 'Color', colors(3, :), 'LineWidth', 1.4);
    xtickformat('yyyy');
    xlim([monthly_dates(1), monthly_dates(end) + calmonths(1)]);
    title(station_names{station_idx}, 'FontWeight', 'bold', ...
        'FontSize', 13, 'FontName', 'Times New Roman');
    hold off;

    y_limits = ylim;
    arrow_y = y_limits(1) + 0.88 * diff(y_limits);
    x_limits = xlim;
    calibration_start_clipped = max(calibration_start, x_limits(1));
    calibration_end_clipped = min(calibration_end, x_limits(2));
    validation_start_clipped = max(validation_start, x_limits(1));
    validation_end_clipped = min(validation_end, x_limits(2));

    % Mark period boundaries that fall inside the plotted interval.
    if calibration_start >= monthly_dates(1) && calibration_start <= monthly_dates(end)
        xline(calibration_start, '--k', 'LineWidth', 0.8, 'Alpha', 0.6);
    end
    if calibration_end >= monthly_dates(1) && calibration_end <= monthly_dates(end)
        xline(calibration_end, '--k', 'LineWidth', 0.8, 'Alpha', 0.6);
    end
    if validation_start >= monthly_dates(1) && validation_start <= monthly_dates(end)
        xline(validation_start, '--', 'Color', [0.5, 0.5, 0.5], ...
            'LineWidth', 0.8, 'Alpha', 0.6);
    end
    if validation_end >= monthly_dates(1) && validation_end <= monthly_dates(end)
        xline(validation_end, '--', 'Color', [0.5, 0.5, 0.5], ...
            'LineWidth', 0.8, 'Alpha', 0.6);
    end

    if calibration_start_clipped < calibration_end_clipped
        annotation_arrow_on_axes(gca, calibration_start_clipped, ...
            calibration_end_clipped, arrow_y, 'k', period_labels.calibration, ...
            nse_cal_oggm, nse_cal_vas, colors);
    end
    if validation_start_clipped < validation_end_clipped
        annotation_arrow_on_axes(gca, validation_start_clipped, ...
            validation_end_clipped, arrow_y, [0.5, 0.5, 0.5], ...
            period_labels.validation, nse_val_oggm, nse_val_vas, colors);
    end
end

ylabel(layout, y_label, 'FontSize', 13, 'FontName', 'Times New Roman', ...
    'FontWeight', 'bold');
plot_legend = legend(legend_labels);
plot_legend.Layout.Tile = 'south';
plot_legend.Orientation = 'horizontal';
plot_legend.Box = 'off';
plot_legend.FontSize = 12;
plot_legend.FontWeight = 'bold';
set(plot_legend, 'FontName', 'Times New Roman');

saveas(gcf, fullfile(output_dir, 'Streamflow.png'));

%% Export daily metrics
metric_table = cell2table(metric_rows, 'VariableNames', metric_variables);
metrics_file = fullfile(output_dir, 'Daily_Metrics_VAS_OGGM.xlsx');
if isfile(metrics_file)
    delete(metrics_file);
end
writetable(metric_table, metrics_file, 'Sheet', 'Daily_Metrics');
fprintf('Daily metrics exported to %s\n', metrics_file);
disp(metric_table);

%% Local functions
function date_text = iso_date(date_value)
%ISO_DATE Convert a scalar datetime value to an ISO 8601 calendar date.
    date_value.Format = 'yyyy-MM-dd';
    date_text = char(date_value);
end

function annotation_arrow_on_axes(ax, start_time, end_time, y_position, ...
        color, label, nse_oggm, nse_vas, colors)
%ANNOTATION_ARROW_ON_AXES Draw a labeled, double-headed period arrow.
    hold(ax, 'on');
    plot(ax, [start_time, end_time], [y_position, y_position], '-', ...
        'Color', color, 'LineWidth', 2.0);
    plot(ax, start_time, y_position, '<', 'Color', color, ...
        'MarkerSize', 6, 'MarkerFaceColor', color);
    plot(ax, end_time, y_position, '>', 'Color', color, ...
        'MarkerSize', 6, 'MarkerFaceColor', color);

    midpoint = start_time + (end_time - start_time) / 2;
    y_limits = ylim(ax);
    offset = diff(y_limits) * 0.04;
    text(ax, midpoint, y_position + offset, label, ...
        'HorizontalAlignment', 'center', 'FontSize', 12, ...
        'FontWeight', 'bold', 'Color', color, 'FontName', 'Times New Roman');
    text(ax, midpoint, y_position - 1.5 * offset, ...
        sprintf('NSE = %.4f', nse_oggm), 'HorizontalAlignment', 'center', ...
        'FontSize', 12, 'FontWeight', 'bold', 'Color', colors(1, :), ...
        'FontName', 'Times New Roman');
    text(ax, midpoint, y_position - 3.5 * offset, ...
        sprintf('NSE = %.4f', nse_vas), 'HorizontalAlignment', 'center', ...
        'FontSize', 12, 'FontWeight', 'bold', 'Color', colors(2, :), ...
        'FontName', 'Times New Roman');
end

function metrics = compute_daily_metrics(observed, simulated)
%COMPUTE_DAILY_METRICS Compute NSE, log-NSE, KGE, and water-balance error.
    observed = observed(:);
    simulated = simulated(:);
    valid = ~isnan(observed) & ~isnan(simulated);
    observed = observed(valid);
    simulated = simulated(valid);

    if numel(observed) < 2
        metrics.NSE = NaN;
        metrics.lnNSE = NaN;
        metrics.KGE = NaN;
        metrics.WE = NaN;
        return;
    end

    metrics.NSE = 1 - sum((simulated - observed).^2) / ...
        sum((observed - mean(observed)).^2);

    % Shift by 1% of the observed mean to handle zero and small flows.
    log_shift = max(0.01 * mean(observed), eps);
    log_observed = log(max(observed, 0) + log_shift);
    log_simulated = log(max(simulated, 0) + log_shift);
    metrics.lnNSE = 1 - sum((log_simulated - log_observed).^2) / ...
        sum((log_observed - mean(log_observed)).^2);

    correlation = corr(observed, simulated);
    variability_ratio = std(simulated) / std(observed);
    mean_ratio = mean(simulated) / mean(observed);
    metrics.KGE = 1 - sqrt((correlation - 1)^2 + ...
        (variability_ratio - 1)^2 + (mean_ratio - 1)^2);

    % Positive water-balance error indicates overestimation.
    metrics.WE = (sum(simulated) - sum(observed)) / sum(observed) * 100;
end

function simulation = read_simulated_flow(base, station_idx, results_dir, is_calibration)
%READ_SIMULATED_FLOW Read one station's calibration or validation series.
    if is_calibration
        target_dates = datetime(base.VIC.cal_time(station_idx, 1), 1, 1): ...
            datetime(base.VIC.cal_time(station_idx, 2), 12, 31);
        simulation{station_idx, 1} = ...
            base.VIC.cal_time(station_idx, 1):base.VIC.cal_time(station_idx, 2);
    else
        target_dates = datetime(base.VIC.val_time(station_idx, 1), 1, 1): ...
            datetime(base.VIC.val_time(station_idx, 2), 12, 31);
        simulation{station_idx, 1} = ...
            base.VIC.val_time(station_idx, 1):base.VIC.val_time(station_idx, 2);
    end

    complete_dates = datetime(base.VIC.time(station_idx, 1), 1, 1): ...
        datetime(base.VIC.time(station_idx, 2), 12, 31);
    [~, row_idx, ~] = intersect(complete_dates, target_dates);
    result_names = cellfun(@(name) [name, '.day'], ...
        base.St_Name, 'UniformOutput', false);
    result_file = fullfile(results_dir, result_names{station_idx});
    row_range = ['D', num2str(row_idx(1)), ':D', num2str(row_idx(end))];
    simulation{station_idx, 2} = readmatrix(result_file, 'FileType', 'text', ...
        'Range', row_range) .* 0.02831685;
end

function [water_error, nash_coefficient, kge] = ...
        calculate_metrics(observations, simulation, station_idx)
%CALCULATE_METRICS Evaluate one simulated period against observations.
    nse_function = @(sim, obs) 1 - sum((sim - obs).^2) / ...
        sum((obs - mean(obs)).^2);
    water_error_function = @(sim, obs) ...
        (sum(sim) - sum(obs)) / sum(obs) * 100;
    kge_function = @(sim, obs) 1 - sqrt( ...
        ((sum(corrcoef(obs, sim), 'all') - 2) / 2 - 1)^2 + ...
        (mean(sim) / mean(obs) - 1)^2 + ...
        (std(sim) / std(obs) - 1)^2);

    observation_dates = datetime(observations{station_idx, 1}(1), 1, 1): ...
        datetime(observations{station_idx, 1}(end), 12, 31);
    simulation_dates = datetime(simulation{station_idx, 1}(1), 1, 1): ...
        datetime(simulation{station_idx, 1}(end), 12, 31);
    missing = isnan(observations{station_idx, 2});
    observation_dates(missing) = [];
    observations{station_idx, 2}(missing) = [];
    [~, observed_idx, simulated_idx] = intersect( ...
        observation_dates, simulation_dates);

    simulated_values = simulation{station_idx, 2}(simulated_idx);
    observed_values = observations{station_idx, 2}(observed_idx);
    water_error = water_error_function(simulated_values, observed_values);
    nash_coefficient = nse_function(simulated_values, observed_values);
    kge = kge_function(simulated_values, observed_values);
end
