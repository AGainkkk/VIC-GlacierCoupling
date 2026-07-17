function [contour_matrix, contour_handle, transformed_values] = ...
        mycontourf(x, y, values, levels, color_map, mode, ax)
%MYCONTOURF Draw filled contours with nonuniform value intervals.
%   [M, C, Z1] = MYCONTOURF(X, Y, Z, LEVELS, COLOR_MAP, MODE, AX)
%   linearly maps the intervals in LEVELS to equally spaced color indices.
%   MODE is 'm' for m_map's m_contourf or 'M' for MATLAB's contourf. AX is
%   optional and defaults to the current axes.
%
%   Original implementation by Yifan Liu, Academy of the Future Ocean,
%   Ocean University of China. Written 17 May 2024; edited 1 December 2024.

    if nargin == 5
        mode = 'm';
        ax = gca;
    elseif nargin == 6
        ax = gca;
    end

    if ~(isequal(mode, 'm') || isequal(mode, 'M'))
        error('mycontourf:InvalidMode', ...
            'mode must be ''m'' (m_map) or ''M'' (MATLAB).');
    end
    if numel(levels) < 2 || any(diff(levels) <= 0)
        error('mycontourf:InvalidLevels', ...
            'levels must be a strictly increasing vector with at least two values.');
    end

    level_count = numel(levels);
    transformed_values = linear_interp(values, levels);

    if isequal(mode, 'm')
        [contour_matrix, contour_handle] = m_contourf( ...
            x, y, transformed_values, 1:level_count, 'LineStyle', 'none');
    else
        [contour_matrix, contour_handle] = contourf( ...
            ax, x, y, transformed_values, 1:level_count, 'LineStyle', 'none');
    end

    colormap(ax, color_map);
    clim(ax, [1, level_count]);
end

function transformed_values = linear_interp(values, levels)
%LINEAR_INTERP Map nonuniform intervals to uniform color indices.
    level_count = numel(levels);
    transformed_values = zeros(size(values));
    within_range = values > levels(1) & values <= levels(end);
    transformed_values(within_range) = interp1( ...
        levels, 1:level_count, values(within_range), 'linear');
    transformed_values(values <= levels(1)) = 1;
    transformed_values(values > levels(end)) = level_count - 1;
    transformed_values(isnan(values)) = NaN;
end
