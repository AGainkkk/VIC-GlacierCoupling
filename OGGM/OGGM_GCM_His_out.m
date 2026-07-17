%% Convert historical OGGM outputs to grid-scale glacier fractions
clc; clear; close all
% Locate the shared project configuration independently of the current folder.
script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
data_root = require_configured_path(cfg.data_root, 'data_root');
static_data_dir = require_configured_path(cfg.static_data_dir, 'static_data_dir');
failed_glacier_file = fullfile(cfg.project_root, 'gfail.txt');
ys = 1985;
gcmname = {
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

% Process each climate model.
for g = 1:length(gcmname)
    % Model-specific OGGM directory.
    parent_dir = fullfile(data_root, gcmname{g}, 'OGGM');
    output_file = fullfile(parent_dir, 'GRID_AREA_historical.mat');
    disp("Processing: " + output_file);
    % Read the OGGM analysis table.
    ana = readtable(fullfile(parent_dir, strcat(gcmname{g}, '_his_analysis.csv')));
    % Read the OGGM summary NetCDF file.
    netcdf_file = fullfile(parent_dir, strcat(gcmname{g}, '_his_out.nc'));
    [OGGM, gd_new, AREA] = OGGM_GCM_his( ...
        ana, netcdf_file, ys, parent_dir, static_data_dir, failed_glacier_file);
    % Retain one record per failed glacier.
    gfail = unique(readlines(failed_glacier_file));
    writelines(gfail, failed_glacier_file, ...
        'TrailingLineEndingRule', 'always');

    % Retain the last historical year as the initial GCM state.
    gd_y0 = arrayfun(@(x) struct(...
        'RGIId', x.RGIId, ...
        'lat', x.lat, ...
        'lon', x.lon, ...
        'ratio_in_glacier', x.ratio_in_glacier(end), ...
        'ratio_in_grid', x.ratio_in_grid(end)), gd_new);
    gd_y0 = struct2table(gd_y0);
    [~, Lc] = ismember(gd_y0.RGIId, unique(gd_y0.RGIId));
    % Normalize fractions within each glacier; remove glaciers that disappear.
    for ii = 1:length(unique(gd_y0.RGIId))
        gt = gd_y0(ii == Lc, :);
        if isempty(gt)
            continue
        end
        gd_y0.ratio_in_glacier(ii == Lc) = gt.ratio_in_glacier ./ sum(gt.ratio_in_glacier);
    end
    gd_y0(isnan(gd_y0.ratio_in_glacier), :) = [];
    % Verify the normalized glacier fractions.
    assert(~any(isnan(gd_y0.ratio_in_glacier)), ...
        'gd_y0 contains NaN glacier fractions.');

    save(fullfile(parent_dir, 'glacier_distribution_his_ye.mat'), ...
        'gd_y0', '-append', '-mat');
    save(output_file, 'AREA', '-mat');
end


%% Read and normalize glacier-area time series
function [OGGM_GCM, gd_new, AREA] = OGGM_GCM_his( ...
        ana, netcdf_file, ys, output_dir, static_data_dir, failed_glacier_file)

    area0 = h5read(netcdf_file, '/on_area');
    area0(:, end) = [];
    OGGM_GCM = repmat(struct( ...
        'RGIId', [], ...
        'RGI_date', [], ...
        'time', [], ...
        'on_area', []), ...
        size(ana, 1), 1);
    ga_y0 = nan(size(ana, 1), 1);
    on_area_ratios = nan(size(area0));
    [OGGM_GCM.RGIId] = ana.rgi_id{:};
    rgi_date = num2cell(ana.rgi_year);
    [OGGM_GCM.RGI_date] = rgi_date{:};
    % Store the simulation start year.
    [OGGM_GCM.time] = deal(ys);
    for i = 1:length(OGGM_GCM)
        % Normalize each glacier-area series to its first year.
        on_area_ratios(i, :) = area0(i, :) ./ area0(i, 1);
        if any(isnan(on_area_ratios(i, :)))
            continue
        end
        OGGM_GCM(i).on_area = [area0(i, :); on_area_ratios(i, :)]';
        ga_y0(i) = area0(i, end);
    end
    assert(~any( ...
        cellfun(@(X) any(isnan(X), "all"), {OGGM_GCM.on_area}) ...
    ), 'OGGM_GCM contains NaN glacier-area values.')

    save(fullfile(output_dir, 'glacier_distribution_his_ye.mat'), 'ga_y0', '-append', '-mat')
    [gd_new, AREA] = glacier_distribution( ...
        OGGM_GCM, static_data_dir, failed_glacier_file);

end

%% Allocate glacier-area changes to the initial grid distribution
function [gd_new, AREA] = glacier_distribution( ...
        OGGM_GCM, static_data_dir, failed_glacier_file)
    % Load the initial glacier distribution.
    initial_distribution = load( ...
        fullfile(static_data_dir, 'glacier_distribution_y0.mat'), 'gd_y0');
    gd_y0 = initial_distribution.gd_y0;

    % Use the RGI-year distribution as a fixed baseline rather than recursing.
    % Remove glaciers for which OGGM did not produce an area time series.
    gfail_id = cellfun(@isempty, {OGGM_GCM.on_area}');
    gfail = string({OGGM_GCM(gfail_id).RGIId}');
    writelines(gfail, failed_glacier_file, 'WriteMode', 'append', ...
        'TrailingLineEndingRule', 'always');

    gd_y0(ismember(gd_y0.RGIId, string({OGGM_GCM(gfail_id).RGIId}')), :) = [];
    gd_new = table2struct(gd_y0);
    [~, Lc] = ismember(gd_y0.RGIId, string({OGGM_GCM.RGIId}'));

    for ii = 1:length(OGGM_GCM)
        gt = gd_y0(ii == Lc, :);
        if isempty(gt)
            continue
        end
        ar = OGGM_GCM(ii).on_area(:, 2);
        % Locate the RGI-year baseline value.
        [~, ~, i_ar] = intersect(1, ar);
        % Initialize the fraction arrays.
        [p, ra] = deal(zeros(size(gt, 1), size(ar, 1)));
        p(:, i_ar) = gt.ratio_in_glacier;
        ra(:, i_ar) = gt.ratio_in_grid;
        % Calculate every year relative to the same baseline year.
        for jj = 1:length(ar)
            if jj < i_ar
                r = allocate_change(p(:, i_ar), ar(i_ar), ar(i_ar - jj));
                p(:, i_ar - jj) = p(:, i_ar) .* (1 + r);
                ra(:, i_ar - jj) = ra(:, i_ar) .* (1 + r);
            elseif jj > i_ar
                r = allocate_change(p(:, i_ar), ar(i_ar), ar(jj));
                p(:, jj) = p(:, i_ar) .* (1 + r);
                ra(:, jj) = ra(:, i_ar) .* (1 + r);
            end
        end
        % Store the time-varying fractions in the corresponding glacier records.
        id = find(ii == Lc);
        for kk = 1:length(id)
            gd_new(id(kk)).ratio_in_glacier = p(kk, :)';
            gd_new(id(kk)).ratio_in_grid = ra(kk, :)';
        end
    end


    % Verify the allocated glacier fractions.
    assert(~any( ...
        cellfun(@(X) any(isnan(X), "all"), {gd_new.ratio_in_glacier}) ...
    ), 'gd_new.ratio_in_glacier contains NaN values.')

    assert(~any( ...
        cellfun(@(X) any(isnan(X), "all"), {gd_new.ratio_in_grid}) ...
    ), 'gd_new.ratio_in_grid contains NaN values.')
    AREA = grid_ratio(gd_new, static_data_dir);

end

%% Aggregate glacier fractions on the model grid
function AREA = grid_ratio(gd_new, static_data_dir)
    grid_data = load(fullfile(static_data_dir, 'Grid.mat'), 'G');
    G = grid_data.G;

    % Match glacier coordinates to grid coordinates.
    grid = round(G, 2);

    % Initialize the output structure.
    AREA = repmat(struct( ...
        'lat', [], ...
        'lon', [], ...
        'time', [], ...
        'Glacier_Ratio', []), ...
        size(grid, 1), 1);
    lat_values = num2cell(grid(:, 1));
    [AREA.lat] = lat_values{:};
    lon_values = num2cell(grid(:, 2));
    [AREA.lon] = lon_values{:};
    [AREA.time] = deal(1985);
    % Write time-varying glacier fractions to the model grid.
    [~, Loc] = ismembertol([gd_new.lat; gd_new.lon]', grid, 10^-6, "ByRows", true);

    for ii = 1:length(AREA)
        AREA(ii).Glacier_Ratio = sum(cell2mat({gd_new(ii == Loc).ratio_in_grid}), 2);
    end
    % Set glacier-free grid cells to zero.
    [AREA(cellfun(@isempty, {AREA.Glacier_Ratio})).Glacier_Ratio] = deal(0);
    assert(~any(cellfun(@(X) any(X > 1), {AREA.Glacier_Ratio})), ...
        'A grid-cell glacier fraction exceeds 1.');

end

%% Allocate a total glacier-area change among grid components
function relative_change = allocate_change( ...
        component_areas, before_area, after_area, decay_rate)
    % Allocate change while handling zero baselines and residual components.
    if nargin < 4
        decay_rate = 2;
    end
    if iscolumn(component_areas)
        component_areas = component_areas';
    end

    % Add a residual when the components do not sum to the pre-change area.
    has_residual = ~ismembertol( ...
        sum(component_areas), before_area, 10^-8);
    if has_residual
        component_areas(end + 1) = before_area - sum(component_areas);
    end
    if before_area == 0 && after_area ~= 0
        error('allocate_change:ZeroBaseline', ...
            'Cannot allocate a nonzero glacier area from a zero baseline.');
    end
    if all(component_areas == 0) || ...
            (before_area == 0 && after_area == 0)
        warning('allocate_change:ZeroArea', ...
            'All component areas are zero; returning zero changes.');
        relative_change = zeros(size(component_areas));
        return;
    end

    max_iterations = 100;
    % Protect high-fraction glacier grids by reducing them more gradually.
    remaining_change = after_area - before_area;
    updated_areas = allocate( ...
        component_areas, remaining_change, max_iterations, decay_rate);

    % Compute the relative change in each component.
    relative_change = (updated_areas - component_areas) ./ component_areas;
    relative_change(isnan(relative_change)) = 0;
    relative_change = relative_change';
    if has_residual
        % Remove the temporary residual component.
        relative_change = relative_change(1:end-1);
    end
end

function component_areas = allocate( ...
        component_areas, remaining_change, max_iterations, decay_rate)
    unfixed = component_areas > 0;
    for i = 1:max_iterations
        if ~any(unfixed)
            break
        end
        component_areas(unfixed) = component_areas(unfixed) + ...
            normprod(remaining_change, ...
            exp(-decay_rate .* component_areas(unfixed))')';
        remaining_change = sum(component_areas(component_areas < 0));
        component_areas(component_areas < 0) = 0;
        unfixed = component_areas > 0;
    end
end
