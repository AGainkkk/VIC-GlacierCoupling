function ax = Plot_Grid_Fun(values, basin_grid, boundary, lat, lon, levels, color_map)
%PLOT_GRID_FUN Draw gridded basin values on a geographic axes.
%   VALUES must follow the row order of BASIN_GRID. LAT and LON define the
%   regular 0.1-degree grid edges used to create the texture map.

    [lat_grid, lon_grid] = meshgrid(lat, lon);
    value_grid = grid_to_matrix(values, basin_grid, lat, lon, 0.1);

    surface_handle = geoshow(lat_grid, lon_grid, value_grid, ...
        'DisplayType', 'texturemap');
    surface_handle.AlphaDataMapping = 'none';
    surface_handle.FaceAlpha = 'texturemap';
    alpha(surface_handle, double(~isnan(value_grid)));

    hold on;
    plot([boundary.X], [boundary.Y], 'LineWidth', 1.75, 'Color', 'black');

    ax = gca;
    ax.XLim = [80, 100];
    ax.YLim = [27, 33];
    ax.XTick = 80:5:100;
    ax.XTickLabel = arrayfun(@(value) sprintf('%g°E', value), ...
        ax.XTick, 'UniformOutput', false);
    ax.YTick = 27:2:33;
    ax.YTickLabel = arrayfun(@(value) sprintf('%g°N', value), ...
        ax.YTick, 'UniformOutput', false);
    ax.TickDir = 'out';
    ax.TickLength = [0.01, 0.01];
    ax.FontName = 'Times New Roman';
    ax.FontSize = 9;
    box(ax, 'on');
    colormap(ax, color_map);
    clim(ax, [levels(1), levels(end)]);
end

function value_grid = grid_to_matrix(values, basin_grid, lat, lon, cell_size)
%GRID_TO_MATRIX Place vector values in a regular longitude-latitude matrix.
    lat_centers = lat - 0.5 * cell_size;
    lon_centers = lon + 0.5 * cell_size;
    lat_centers(end) = [];
    lon_centers(end) = [];
    value_grid = nan(numel(lon_centers), numel(lat_centers));

    for grid_idx = 1:size(basin_grid, 1)
        lon_idx = ismembertol(lon_centers, basin_grid(grid_idx, 2));
        lat_idx = ismembertol(lat_centers, basin_grid(grid_idx, 1));
        value_grid(lon_idx, lat_idx) = values(grid_idx);
    end
end
