function [out, sf, P] = rank_based_scaling(obs, ref, fut, N, type, cap)
%RANK_BASED_SCALING Apply a percentile-dependent scaling relationship.
%   OBS is the series to scale. REF and FUT define the denominator and
%   numerator distributions, respectively. TYPE is 'multiplicative' or
%   'additive', N is the number of percentile levels, and CAP limits the
%   resulting scaling factor. CAP defaults to Inf.
%
%   Small positive random perturbations avoid percentile singularities
%   that could otherwise produce NaN values during interpolation.

    if ~exist('cap', 'var')
        cap = inf;
    end

    ref_perturbation = rand(size(ref)) * 1e-12;
    fut_perturbation = rand(size(fut)) * 1e-12;
    obs_perturbation = rand(size(obs)) * 1e-12;

    % Interpolate all distributions onto a common percentile grid.
    source_percentiles = linspace(0, 100, 50);
    P = linspace(0, 100, N);
    ref_percentile_values = interp1(source_percentiles, ...
        prctile(ref + ref_perturbation, source_percentiles), P, ...
        'makima', 'extrap');
    fut_percentile_values = interp1(source_percentiles, ...
        prctile(fut + fut_perturbation, source_percentiles), P, ...
        'makima', 'extrap');
    obs_percentile_values = interp1(source_percentiles, ...
        prctile(obs + obs_perturbation, source_percentiles), P, ...
        'makima', 'extrap');

    switch lower(type)
        case 'multiplicative'
            sf = fut_percentile_values ./ ref_percentile_values;
            sf(sf < 0) = 0;
            sf(sf > cap) = cap;
            % sf(fut_percentile_values < 1e-12) = 0; % Added by PG.
            % sf(ref_percentile_values < 1e-12) = 0; % Added by PG.
            out = interp1(obs_percentile_values, sf, obs, ...
                'nearest', 'extrap') .* obs;

        case 'additive'
            sf = fut_percentile_values - ref_percentile_values;
            sf(sf > cap) = cap;
            out = interp1(obs_percentile_values, sf, obs, ...
                'nearest', 'extrap') + obs;

        otherwise
            error('rank_based_scaling:UnsupportedType', ...
                ['Scaling type must be ''multiplicative'' or ', ...
                 '''additive''.']);
    end

    if any(isnan(sf))
        % Retained for compatibility: NaN factors are not rejected here.
    end
    if any(isnan(out))
        % Retained for compatibility: NaN outputs are not rejected here.
    end
end
