function relative_change = allocate_change( ...
        component_areas, before_area, after_area, decay_rate)
%ALLOCATE_CHANGE Allocate a total glacier-area change among grid components.
%   This routine cannot create nonzero component areas from a zero baseline.
%   It also handles cases in which the supplied components do not sum to the
%   total area before the change.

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
