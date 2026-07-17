function colorbar_axes = mycolorbar(ticks, colors, mode, end_style, position)
%MYCOLORBAR Draw a discrete color bar with optional triangular end caps.
%   AX = MYCOLORBAR(TICKS, COLORS, MODE, END_STYLE) creates a horizontal
%   ('h') or vertical ('v') color bar. TICKS must contain one more value than
%   COLORS has rows.
%
%   END_STYLE controls which limits use triangular caps:
%     'none' or '=='  - no triangular caps
%     'lower' or '<=' - lower cap only
%     'upper', '=>', or '>=' - upper cap only
%     'all' or '<>'   - caps at both ends
%
%   AX = MYCOLORBAR(..., POSITION) uses the normalized axes position
%   [left, bottom, width, height].
%
%   Original implementation by Yifan Liu, Academy of the Future Ocean,
%   Ocean University of China. Written 17 May 2024; edited 1 May 2025.

    if ~isnumeric(colors) || size(colors, 2) ~= 3 || ...
            any(~isfinite(colors(:))) || any(colors(:) < 0 | colors(:) > 1)
        error('mycolorbar:InvalidColors', ...
            'colors must be a finite N-by-3 RGB array with values from 0 to 1.');
    end

    color_count = size(colors, 1);
    if color_count < 2
        error('mycolorbar:InsufficientColors', ...
            'At least two colors are required.');
    end
    tick_count = numel(ticks);
    if tick_count ~= color_count + 1
        error('mycolorbar:SizeMismatch', ...
            ['ticks must contain exactly one more value than colors has rows ', ...
             '(received %d ticks and %d colors).'], tick_count, color_count);
    end

    valid_styles = {'none', '==', 'lower', '<=', 'upper', '=>', '>=', 'all', '<>'};
    if ~any(strcmp(end_style, valid_styles))
        error('mycolorbar:InvalidEndStyle', ...
            ['end_style must be ''none'', ''lower'', ''upper'', or ''all'' ', ...
             '(symbolic aliases are also accepted).']);
    end
    if ~(strcmp(mode, 'h') || strcmp(mode, 'v'))
        error('mycolorbar:InvalidMode', ...
            'mode must be ''h'' (horizontal) or ''v'' (vertical).');
    end

    if nargin < 5
        if strcmp(mode, 'h')
            position = [0.1, 0.1, 0.8, 0.03];
        else
            position = [0.9, 0.1, 0.03, 0.8];
        end
    end

    set(gcf, 'Color', 'w');
    colorbar_axes = axes('Position', position);
    color_indices = (1:color_count) + 0.5;

    if strcmp(mode, 'v')
        set(colorbar_axes, 'YAxisLocation', 'right');
    end

    colormap(colorbar_axes, colors);
    clim(colorbar_axes, [1, tick_count]);
    if strcmp(mode, 'h')
        axis(colorbar_axes, [0, color_count, 0, 1]);
        hold(colorbar_axes, 'on');
        line(colorbar_axes, [0, 1], [0, 0], ...
            'LineWidth', 2, 'Color', 'w');
        line(colorbar_axes, [color_count - 1, color_count], [0, 0], ...
            'LineWidth', 2, 'Color', 'w');
    else
        axis(colorbar_axes, [0, 1, 0, color_count]);
        hold(colorbar_axes, 'on');
        line(colorbar_axes, [1, 1], [0, 1], ...
            'LineWidth', 2, 'Color', 'w');
        line(colorbar_axes, [1, 1], [color_count - 1, color_count], ...
            'LineWidth', 2, 'Color', 'w');
    end
    box(colorbar_axes, 'off');

    % Draw the interior rectangular color patches.
    if color_count > 2
        interior_vertices = zeros(4 * (color_count - 2), 2);
        interior_vertices(1:4, :) = [1, 0; 1, 1; 2, 1; 2, 0];
        interior_faces = reshape(1:(color_count - 2) * 4, 4, color_count - 2)';
        for patch_idx = 2:color_count - 2
            interior_vertices(4 * patch_idx - 3:4 * patch_idx, :) = ...
                [patch_idx, 0; patch_idx, 1; patch_idx + 1, 1; patch_idx + 1, 0];
        end
        interior_colors = color_indices(2:end - 1)';
        if strcmp(mode, 'v')
            interior_vertices = flip(interior_vertices, 2);
        end
        patch(colorbar_axes, 'Faces', interior_faces, ...
            'Vertices', interior_vertices, ...
            'FaceVertexCData', interior_colors, 'FaceColor', 'flat', ...
            'EdgeColor', 'none');
    end

    if any(strcmp(end_style, {'all', '<>'}))
        draw_both_caps(colorbar_axes, mode, color_count, ticks, color_indices);
    elseif any(strcmp(end_style, {'none', '=='}))
        draw_no_caps(colorbar_axes, mode, color_count, ticks, color_indices);
    elseif any(strcmp(end_style, {'lower', '<='}))
        draw_lower_cap(colorbar_axes, mode, color_count, ticks, color_indices);
    else
        draw_upper_cap(colorbar_axes, mode, color_count, ticks, color_indices);
    end

    set(colorbar_axes, 'TickDir', 'none');
end

function draw_both_caps(ax, mode, color_count, ticks, color_indices)
%DRAW_BOTH_CAPS Draw triangular caps at the lower and upper limits.
    vertices = [ ...
        0.5, 0.5; 1, 0; 1, 1; ...
        color_count - 1, 1; color_count - 1, 0; color_count - 0.5, 0.5];
    faces = [1, 2, 3; 4, 5, 6];
    patch_colors = [color_indices(1); color_indices(end)];
    if strcmp(mode, 'v')
        vertices = flip(vertices, 2);
    end
    patch(ax, 'Faces', faces, 'Vertices', vertices, ...
        'FaceVertexCData', patch_colors, 'FaceColor', 'flat', 'EdgeColor', 'none');

    if strcmp(mode, 'h')
        axis(ax, [0.5, color_count - 0.5, 0, 1]);
        set(ax, 'Color', 'none', 'XColor', 'k', 'YColor', 'none', ...
            'XTick', 1:color_count - 1, ...
            'XTickLabel', num2cell(ticks(2:end - 1)), 'YTick', []);
        plot(ax, [0.5, 1, color_count - 1, color_count - 0.5, ...
            color_count - 1, 1, 0.5], [0.5, 0, 0, 0.5, 1, 1, 0.5], ...
            'LineWidth', 1, 'Color', 'k');
    else
        axis(ax, [0, 1, 0.5, color_count - 0.5]);
        set(ax, 'Color', 'none', 'YColor', 'k', 'XColor', 'none', ...
            'YTick', 1:color_count - 1, ...
            'YTickLabel', num2cell(ticks(2:end - 1)), 'XTick', []);
        plot(ax, [0.5, 0, 0, 0.5, 1, 1, 0.5], ...
            [0.5, 1, color_count - 1, color_count - 0.5, ...
             color_count - 1, 1, 0.5], 'LineWidth', 1, 'Color', 'k');
    end
end

function draw_no_caps(ax, mode, color_count, ticks, color_indices)
%DRAW_NO_CAPS Draw rectangular end patches.
    vertices = [ ...
        0, 0; 1, 0; 1, 1; 0, 1; ...
        color_count - 1, 1; color_count - 1, 0; color_count, 0; color_count, 1];
    faces = [1, 2, 3, 4; 5, 6, 7, 8];
    patch_colors = [color_indices(1); color_indices(end)];
    if strcmp(mode, 'v')
        vertices = flip(vertices, 2);
    end
    patch(ax, 'Faces', faces, 'Vertices', vertices, ...
        'FaceVertexCData', patch_colors, 'FaceColor', 'flat', 'EdgeColor', 'none');

    if strcmp(mode, 'h')
        set(ax, 'Color', 'none', 'XColor', 'k', 'YColor', 'none', ...
            'XTick', 0:color_count, 'XTickLabel', num2cell(ticks), 'YTick', []);
        plot(ax, [0, color_count, color_count, 0, 0], [0, 0, 1, 1, 0], ...
            'LineWidth', 1, 'Color', 'k');
    else
        set(ax, 'Color', 'none', 'YColor', 'k', 'XColor', 'none', ...
            'YTick', 0:color_count, 'YTickLabel', num2cell(ticks), 'XTick', []);
        plot(ax, [0, 0, 1, 1, 0], [0, color_count, color_count, 0, 0], ...
            'LineWidth', 1, 'Color', 'k');
    end
end

function draw_lower_cap(ax, mode, color_count, ticks, color_indices)
%DRAW_LOWER_CAP Draw a triangular lower cap and rectangular upper end.
    lower_vertices = [0.5, 0.5; 1, 0; 1, 1];
    upper_vertices = [ ...
        color_count - 1, 1; color_count - 1, 0; color_count, 0; color_count, 1];
    if strcmp(mode, 'v')
        lower_vertices = flip(lower_vertices, 2);
        upper_vertices = flip(upper_vertices, 2);
    end
    patch(ax, 'Faces', [1, 2, 3], 'Vertices', lower_vertices, ...
        'FaceVertexCData', color_indices(1), 'FaceColor', 'flat', 'EdgeColor', 'none');
    patch(ax, 'Faces', [1, 2, 3, 4], 'Vertices', upper_vertices, ...
        'FaceVertexCData', color_indices(end), 'FaceColor', 'flat', 'EdgeColor', 'none');

    if strcmp(mode, 'h')
        axis(ax, [0.5, color_count, 0, 1]);
        set(ax, 'Color', 'none', 'XColor', 'k', 'YColor', 'none', ...
            'XTick', 1:color_count, 'XTickLabel', num2cell(ticks(2:end)), 'YTick', []);
        plot(ax, [0.5, 1, color_count, color_count, 1, 0.5], ...
            [0.5, 0, 0, 1, 1, 0.5], 'LineWidth', 1, 'Color', 'k');
    else
        axis(ax, [0, 1, 0.5, color_count]);
        set(ax, 'Color', 'none', 'YColor', 'k', 'XColor', 'none', ...
            'YTick', 1:color_count, 'YTickLabel', num2cell(ticks(2:end)), 'XTick', []);
        plot(ax, [0.5, 0, 0, 1, 1, 0.5], ...
            [0.5, 1, color_count, color_count, 1, 0.5], ...
            'LineWidth', 1, 'Color', 'k');
    end
end

function draw_upper_cap(ax, mode, color_count, ticks, color_indices)
%DRAW_UPPER_CAP Draw a rectangular lower end and triangular upper cap.
    upper_vertices = [ ...
        color_count - 1, 1; color_count - 1, 0; color_count - 0.5, 0.5];
    lower_vertices = [0, 0; 1, 0; 1, 1; 0, 1];
    if strcmp(mode, 'v')
        upper_vertices = flip(upper_vertices, 2);
        lower_vertices = flip(lower_vertices, 2);
    end
    patch(ax, 'Faces', [1, 2, 3], 'Vertices', upper_vertices, ...
        'FaceVertexCData', color_indices(end), 'FaceColor', 'flat', 'EdgeColor', 'none');
    patch(ax, 'Faces', [1, 2, 3, 4], 'Vertices', lower_vertices, ...
        'FaceVertexCData', color_indices(1), 'FaceColor', 'flat', 'EdgeColor', 'none');

    if strcmp(mode, 'h')
        axis(ax, [0, color_count - 0.5, 0, 1]);
        set(ax, 'Color', 'none', 'XColor', 'k', 'YColor', 'none', ...
            'XTick', 0:color_count - 1, ...
            'XTickLabel', num2cell(ticks(1:end - 1)), 'YTick', []);
        plot(ax, [0, color_count - 1, color_count - 0.5, ...
            color_count - 1, 0, 0], [0, 0, 0.5, 1, 1, 0], ...
            'LineWidth', 1, 'Color', 'k');
    else
        axis(ax, [0, 1, 0, color_count - 0.5]);
        set(ax, 'Color', 'none', 'YColor', 'k', 'XColor', 'none', ...
            'YTick', 0:color_count - 1, ...
            'YTickLabel', num2cell(ticks(1:end - 1)), 'XTick', []);
        plot(ax, [0, 0, 0.5, 1, 1, 0], ...
            [0, color_count - 1, color_count - 0.5, ...
             color_count - 1, 0, 0], 'LineWidth', 1, 'Color', 'k');
    end
end
