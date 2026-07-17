function Plot_Bar(data_matrix, category_labels, series_labels, colors)
%PLOT_BAR Draw a grouped bar chart for evaluation metrics.
%   PLOT_BAR(DATA_MATRIX, CATEGORY_LABELS, SERIES_LABELS, COLORS) plots one
%   group per row of DATA_MATRIX and one series per column. COLORS must
%   provide one RGB row for each series.

    if size(data_matrix, 2) ~= numel(series_labels)
        error('Plot_Bar:SeriesCountMismatch', ...
            'The number of matrix columns must match the number of series labels.');
    end
    if size(data_matrix, 1) ~= numel(category_labels)
        error('Plot_Bar:CategoryCountMismatch', ...
            'The number of matrix rows must match the number of category labels.');
    end
    if size(colors, 1) < size(data_matrix, 2) || size(colors, 2) ~= 3
        error('Plot_Bar:InvalidColors', ...
            'colors must contain one RGB row for each data series.');
    end

    bars = bar(data_matrix, 'grouped');
    for series_idx = 1:numel(bars)
        bars(series_idx).FaceColor = colors(series_idx, :);
    end

    ax = gca;
    ax.XTickLabel = category_labels;
    ax.FontSize = 12;
    legend(series_labels, 'Location', 'northwest');
end
