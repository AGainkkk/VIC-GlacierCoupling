%% Extract and save VAS glacier-area time series
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
data_root = require_configured_path(cfg.data_root, 'data_root');
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');
cmfd_vas_result_file = require_configured_path( ...
    cfg.cmfd_vas_result_file, 'cmfd_vas_result_file');

gcm_names = {
    'ACCESS-ESM1-5'
    'BCC-CSM2-MR'
    'CMCC-CM2-SR5'
    'CanESM5'
    'MRI-ESM2-0'
    'EC-Earth3'
    'FGOALS-g3'
    'MIROC6'
    'ACCESS-CM2'
    'GFDL-ESM4'
    'MPI-ESM1-2-HR'
    'NorESM2-MM'
};
scenario_names = ["historical", "ssp126", "ssp245", "ssp585"];

grid_file = fullfile(cfg.static_data_dir, 'Grid.mat');
basin_grid_file = fullfile(cfg.static_data_dir, 'G_7_new.mat');
grid_area_file = fullfile(cfg.static_data_dir, 'Grid_area.txt');
assert(isfile(grid_file), 'Missing basin grid file: %s', grid_file);
assert(isfile(basin_grid_file), ...
    'Missing sub-basin grid file: %s', basin_grid_file);
assert(isfile(grid_area_file), 'Missing grid-area file: %s', grid_area_file);

loaded = load(grid_file, 'G');
grid = loaded.G;
loaded = load(basin_grid_file, 'G_7');
subbasin_grids = loaded.G_7;
grid_area_km2 = readmatrix(grid_area_file, 'Range', 'C:C') ./ 1e6;
[~, subbasin_indices] = cellfun( ...
    @(coordinates) ismembertol(coordinates, grid, 'ByRows', true), ...
    subbasin_grids, 'UniformOutput', false);

subbasin_count = 7;
gcm_count = numel(gcm_names);
Sub_Area = cell(size(scenario_names));
for scenario_idx = 1:numel(scenario_names)
    if scenario_names(scenario_idx) == "historical"
        year_count = 31;
    else
        year_count = 87;
    end
    Sub_Area{scenario_idx} = zeros(year_count, subbasin_count, gcm_count);
end

for gcm_idx = 1:gcm_count
    for scenario_idx = 1:numel(scenario_names)
        input_file = fullfile(data_root, gcm_names{gcm_idx}, 'VIC', ...
            scenario_names(scenario_idx), 'VAS', 'VAS_Area_Process.mat');
        if ~isfile(input_file)
            warning('Plot_VAS:MissingInput', ...
                'Missing VAS glacier-area file: %s', input_file);
            continue;
        end
        loaded = load(input_file, 'VAS_Result');
        vas_result = loaded.VAS_Result;
        if scenario_names(scenario_idx) == "historical"
            year_count = 31;
        else
            year_count = 87;
        end

        for basin_idx = 1:subbasin_count
            grid_indices = subbasin_indices{basin_idx};
            basin_area = zeros(year_count, 1);
            for grid_idx = 1:numel(grid_indices)
                glacier_fraction = ...
                    vas_result(grid_indices(grid_idx)).Glacier_Ratio;
                if isscalar(glacier_fraction)
                    continue;
                end
                available_years = numel(glacier_fraction);
                if available_years >= year_count
                    basin_area = basin_area + ...
                        glacier_fraction(1:year_count) .* ...
                        grid_area_km2(grid_indices(grid_idx));
                else
                    basin_area(1:available_years) = ...
                        basin_area(1:available_years) + glacier_fraction .* ...
                        grid_area_km2(grid_indices(grid_idx));
                end
            end
            Sub_Area{scenario_idx}(:, basin_idx, gcm_idx) = basin_area;
        end
    end
end
Sub_Area{1}(1, :, :) = [];

vas_plot_data_dir = fullfile(plot_data_dir, 'VAS');
if ~isfolder(vas_plot_data_dir)
    mkdir(vas_plot_data_dir);
end
save(fullfile(vas_plot_data_dir, 'VAS_GCM_AREA.mat'), 'Sub_Area');

assert(isfile(cmfd_vas_result_file), ...
    'Missing CMFD VAS glacier-area file: %s', cmfd_vas_result_file);
loaded = load(cmfd_vas_result_file, 'VAS_Result');
vas_result = loaded.VAS_Result;
cmfd_year_count = 31;
CMFD_Sub_Area = zeros(cmfd_year_count, subbasin_count);
for basin_idx = 1:subbasin_count
    grid_indices = subbasin_indices{basin_idx};
    basin_area = zeros(cmfd_year_count, 1);
    for grid_idx = 1:numel(grid_indices)
        glacier_fraction = vas_result(grid_indices(grid_idx)).Glacier_Ratio;
        if isscalar(glacier_fraction)
            continue;
        end
        available_years = numel(glacier_fraction);
        if available_years >= cmfd_year_count
            basin_area = basin_area + ...
                glacier_fraction(1:cmfd_year_count) .* ...
                grid_area_km2(grid_indices(grid_idx));
        else
            basin_area(1:available_years) = ...
                basin_area(1:available_years) + glacier_fraction .* ...
                grid_area_km2(grid_indices(grid_idx));
        end
    end
    CMFD_Sub_Area(:, basin_idx) = basin_area;
end
CMFD_Sub_Area(1, :) = [];
save(fullfile(vas_plot_data_dir, 'VAS_CMFD_AREA.mat'), 'CMFD_Sub_Area');

%% Plot future glacier-area change
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');

area_file = fullfile(plot_data_dir, 'VAS', 'VAS_GCM_AREA.mat');
assert(isfile(area_file), 'Missing VAS basin-area file: %s', area_file);
loaded = load(area_file, 'Sub_Area');
subbasin_area = loaded.Sub_Area;

colors = [155, 224, 140; 226, 135, 67; 76, 124, 188] ./ 255;
basin_names = {'ALL', 'I', 'II', 'III', 'IV', 'V', 'VI'};
all_years = datetime(1985:2100, 1, 1);
future_years = datetime(2014:2100, 1, 1);
area_gcm_mean = cellfun( ...
    @(values) mean(values, 3), subbasin_area, 'UniformOutput', false);
area_gcm_std = cellfun( ...
    @(values) std(values, 0, 3), subbasin_area, 'UniformOutput', false);

loss_2100 = 100 - 100 .* ...
    [area_gcm_mean{2}(87, :); ...
    area_gcm_mean{3}(87, :); ...
    area_gcm_mean{4}(87, :)]' ./ ...
    [area_gcm_mean{2}(2, :); ...
    area_gcm_mean{3}(2, :); ...
    area_gcm_mean{4}(2, :)]';
loss_2050 = 100 - 100 .* ...
    [area_gcm_mean{2}(37, :); ...
    area_gcm_mean{3}(37, :); ...
    area_gcm_mean{4}(37, :)]' ./ ...
    [area_gcm_mean{2}(2, :); ...
    area_gcm_mean{3}(2, :); ...
    area_gcm_mean{4}(2, :)]';

layout = tiledlayout(2, 4);
layout.TileSpacing = 'compact';
layout.Padding = 'compact';
set(gcf, 'Units', 'centimeters', ...
    'Position', [0, 0, 16 * 1.75, 9.5 * 1.75]);

for basin_idx = 1:numel(basin_names)
    nexttile;
    hold on;
    plot_handles = gobjects(3, 1);
    for scenario_idx = 1:3
        plot_handles(scenario_idx) = plot( ...
            future_years, area_gcm_mean{scenario_idx + 1}(:, basin_idx), ...
            'Color', colors(scenario_idx, :), 'LineWidth', 2);
        fill([future_years, fliplr(future_years)], ...
            [(area_gcm_mean{scenario_idx + 1}(:, basin_idx) + ...
            area_gcm_std{scenario_idx + 1}(:, basin_idx))', ...
            fliplr((area_gcm_mean{scenario_idx + 1}(:, basin_idx) - ...
            area_gcm_std{scenario_idx + 1}(:, basin_idx))')], ...
            colors(scenario_idx, :), ...
            'EdgeColor', 'none', 'FaceAlpha', 0.3);
        text(0.70, 0.95, '2100', 'Units', 'normalized', ...
            'FontSize', 12, 'FontWeight', 'bold', ...
            'FontName', 'Times New Roman', 'Color', 'black');
        text(0.70, 0.95 - 0.05 * scenario_idx, ...
            [num2str(loss_2100(basin_idx, scenario_idx), 4), '%'], ...
            'Units', 'normalized', 'FontSize', 12, ...
            'FontWeight', 'bold', 'FontName', 'Times New Roman', ...
            'Color', colors(scenario_idx, :));
        text(0.05, 0.20, '2050', 'Units', 'normalized', ...
            'FontSize', 12, 'FontWeight', 'bold', ...
            'FontName', 'Times New Roman', 'Color', 'black');
        text(0.05, 0.20 - 0.05 * scenario_idx, ...
            [num2str(loss_2050(basin_idx, scenario_idx), 4), '%'], ...
            'Units', 'normalized', 'FontSize', 12, ...
            'FontWeight', 'bold', 'FontName', 'Times New Roman', ...
            'Color', colors(scenario_idx, :));
    end
    hold off;

    if basin_idx == 1 || basin_idx == 5
        ylabel('Glacier area (km^2)');
    end
    xticks([all_years(31), all_years(66:50:116)]);
    xlim([all_years(31), all_years(end)]);
    xtickformat('yyyy');
    title(basin_names{basin_idx}, 'FontWeight', 'bold');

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

lgd = legend(plot_handles, {'SSP126', 'SSP245', 'SSP585'});
lgd.Layout.Tile = 8;
lgd.FontSize = 12;
lgd.NumColumns = 1;

%% Plot historical glacier-area change
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
plot_data_dir = require_configured_path(cfg.plot_data_dir, 'plot_data_dir');

gcm_area_file = fullfile(plot_data_dir, 'VAS', 'VAS_GCM_AREA.mat');
cmfd_area_file = fullfile(plot_data_dir, 'VAS', 'VAS_CMFD_AREA.mat');
assert(isfile(gcm_area_file), 'Missing VAS GCM-area file: %s', gcm_area_file);
assert(isfile(cmfd_area_file), 'Missing VAS CMFD-area file: %s', cmfd_area_file);
loaded = load(gcm_area_file, 'Sub_Area');
area_gcm = loaded.Sub_Area;
loaded = load(cmfd_area_file, 'CMFD_Sub_Area');
area_cmfd = loaded.CMFD_Sub_Area;

% Publication reference values are intentionally omitted from the archive.
% Supply seven basin values before running this section.
area_rgi_km2 = nan(1, 7);
area_wcgi_km2 = nan(1, 7);
assert(all(isfinite(area_rgi_km2)) && all(isfinite(area_wcgi_km2)), ...
    ['Reference glacier-area arrays are not configured. Provide seven ', ...
    'RGI and WCGI areas for the plotted basins.']);

basin_names = {'ALL', 'I', 'II', 'III', 'IV', 'V', 'VI'};
historical_years = datetime(1985:2014, 1, 1);
area_gcm_mean = cellfun( ...
    @(values) mean(values, 3), area_gcm, 'UniformOutput', false);
area_gcm_std = cellfun( ...
    @(values) std(values, 0, 3), area_gcm, 'UniformOutput', false);
area_cmfd_mean = mean(area_cmfd, 3);

layout = tiledlayout(2, 4);
layout.TileSpacing = 'compact';
layout.Padding = 'compact';
set(gcf, 'Units', 'centimeters', ...
    'Position', [0, 0, 16 * 1.75, 9 * 1.75]);

for basin_idx = 1:numel(basin_names)
    nexttile;
    hold on;
    plot(datetime(1985:2014, 1, 1), area_cmfd_mean(:, basin_idx), ...
        'Color', [120, 190, 220] ./ 255, 'LineWidth', 2);
    historical_handle = plot( ...
        historical_years, area_gcm_mean{1}(:, basin_idx), ...
        'Color', [190, 115, 212] ./ 255, 'LineWidth', 2);
    fill([historical_years, fliplr(historical_years)], ...
        [(area_gcm_mean{1}(:, basin_idx) + ...
        area_gcm_std{1}(:, basin_idx))', ...
        fliplr((area_gcm_mean{1}(:, basin_idx) - ...
        area_gcm_std{1}(:, basin_idx))')], ...
        [190, 115, 212] ./ 255, ...
        'EdgeColor', 'none', 'FaceAlpha', 0.3);
    rgi_handle = plot(datetime(2001:2010, 1, 1), ...
        repmat(area_rgi_km2(basin_idx), 1, 10), ...
        'Color', 'black', 'LineWidth', 2);
    wcgi_handle = plot(datetime(2015:2018, 1, 1), ...
        repmat(area_wcgi_km2(basin_idx), 1, 4), ...
        'Color', 'red', 'LineWidth', 2);
    hold off;

    if basin_idx == 1 || basin_idx == 5
        ylabel('Glacier area (km^2)');
    end
    xlim([historical_years(1), datetime(2018, 1, 1)]);
    xticks([historical_years(1:5:end), datetime([2014, 2018], 1, 1)]);
    xtickformat('yyyy');
    title(basin_names{basin_idx});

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

lgd = legend( ...
    [historical_handle, rgi_handle, wcgi_handle], ...
    {'Historical ensemble', 'RGI', 'WCGI'});
lgd.Layout.Tile = 8;
lgd.FontSize = 12;
lgd.NumColumns = 1;

%% Compare historical glacier-area fractions with inventories
clc;
clear;
close all;

script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();

cmfd_vas_result_file = require_configured_path( ...
    cfg.cmfd_vas_result_file, 'cmfd_vas_result_file');
wcgi_glacier_file = require_configured_path( ...
    cfg.wcgi_glacier_file, 'wcgi_glacier_file');
rgi_area_file = require_configured_path(cfg.rgi_area_file, 'rgi_area_file');
grid_file = fullfile(cfg.static_data_dir, 'Grid.mat');
basin_grid_file = fullfile(cfg.static_data_dir, 'G_7_new.mat');
grid_area_file = fullfile(cfg.static_data_dir, 'Grid_area.txt');

required_files = {
    cmfd_vas_result_file
    wcgi_glacier_file
    rgi_area_file
    grid_file
    basin_grid_file
    grid_area_file
};
for file_idx = 1:numel(required_files)
    assert(isfile(required_files{file_idx}), ...
        'Missing historical glacier-area input: %s', required_files{file_idx});
end

loaded = load(cmfd_vas_result_file, 'VAS_Result');
cmfd_area_structure = loaded.VAS_Result;
loaded = load(grid_file, 'G');
grid = loaded.G;
loaded = load(basin_grid_file, 'G_7');
subbasin_grids = loaded.G_7;
% Explicit assignment avoids relying on the variable name created by LOAD.
basin_grid_area = readmatrix(grid_area_file);
[~, subbasin_indices] = cellfun( ...
    @(coordinates) ismembertol(coordinates, grid, 'ByRows', true), ...
    subbasin_grids, 'UniformOutput', false);

calibration_indices = (2001:2010) - 1984;
validation_indices = (2014:2018) - 1984;
cmfd_fraction = {cmfd_area_structure.Glacier_Ratio}';
cmfd_calibration_area = zeros(numel(grid), 1);
cmfd_validation_area = zeros(numel(grid), 1);
for grid_idx = 1:numel(grid)
    if any(cmfd_fraction{grid_idx}, 'all')
        cmfd_calibration_area(grid_idx) = ...
            mean(cmfd_fraction{grid_idx}(calibration_indices));
        cmfd_validation_area(grid_idx) = ...
            mean(cmfd_fraction{grid_idx}(validation_indices));
    end
end
cmfd_calibration_area = ...
    cmfd_calibration_area .* basin_grid_area(:, 3) ./ 1e6;
cmfd_validation_area = ...
    cmfd_validation_area .* basin_grid_area(:, 3) ./ 1e6;

wcgi_area = readmatrix(wcgi_glacier_file);
wcgi_area = wcgi_area(:, 4);
loaded = load(rgi_area_file, 'AREA');
rgi_area_structure = loaded.AREA;
rgi_area = cell2mat({rgi_area_structure.Glacier_Ratio}') .* ...
    basin_grid_area(:, 3) ./ 1e6;

calibration_fraction = zeros(2, 7);
validation_fraction = zeros(2, 7);
for basin_idx = 1:7
    grid_indices = subbasin_indices{basin_idx};
    cmfd_calibration_basin = cmfd_calibration_area(grid_indices);
    cmfd_validation_basin = cmfd_validation_area(grid_indices);
    rgi_basin = rgi_area(grid_indices);
    wcgi_basin = wcgi_area(grid_indices);
    calibration_mask = true(size(rgi_basin));
    validation_mask = true(size(wcgi_basin));

    calibration_fraction(1, basin_idx) = ...
        sum(cmfd_calibration_basin(calibration_mask)) ./ ...
        sum(basin_grid_area(grid_indices(calibration_mask), 3) ./ 1e6);
    calibration_fraction(2, basin_idx) = ...
        sum(rgi_basin(calibration_mask)) ./ ...
        sum(basin_grid_area(grid_indices(calibration_mask), 3) ./ 1e6);
    validation_fraction(1, basin_idx) = ...
        sum(cmfd_validation_basin(validation_mask)) ./ ...
        sum(basin_grid_area(grid_indices(validation_mask), 3) ./ 1e6);
    validation_fraction(2, basin_idx) = ...
        sum(wcgi_basin(validation_mask)) ./ ...
        sum(basin_grid_area(grid_indices(validation_mask), 3) ./ 1e6);
end

bar_data = [calibration_fraction(2, :); validation_fraction(2, :)]' .* 100;
basin_names = {'ALL', 'I', 'II', 'III', 'IV', 'V', 'VI'};

figure;
set(gcf, 'Units', 'centimeters', ...
    'Position', [0, 0, 16 * 1.5, 9 * 1.5]);
hold on;
bars = bar(bar_data, 'grouped');
x_rgi = bars(1).XEndPoints;
x_wcgi = bars(2).XEndPoints;
scatter(x_rgi, calibration_fraction(1, :) .* 100, 50, ...
    'filled', 'MarkerFaceColor', 'red', 'MarkerEdgeColor', 'k');
scatter(x_wcgi, validation_fraction(1, :) .* 100, 50, ...
    'filled', 'MarkerFaceColor', 'red', 'MarkerEdgeColor', 'k');

ax = gca;
ax.XTickLabel = basin_names;
lgd = legend({'RGI', 'WCGI', 'VAS simulation'}, 'Location', 'northwest');
lgd.Box = 'off';
lgd.FontSize = 12;
ylabel('Glacier-area fraction (%)');
ax.FontName = 'Times New Roman';
ax.FontSize = 12;
ax.FontWeight = 'bold';
ax.LineWidth = 1.2;
ax.Box = 'on';
ax.TickDir = 'out';
ax.TickLength = [0.003, 0.003];
set(ax, 'LooseInset', [0, 0, 0.005, 0.005]);
