function [out, dtf, P] = daily_translation(obs, ref, fut, N, type, freq, cap)
%DAILY_TRANSLATION Apply rank-based daily bias correction.
%   A scaling factor is computed from the observed and reference-period GCM
%   distributions, then applied to the future-period GCM data.
%
%   OBS, REF, and FUT may be numeric arrays for annual correction. Monthly
%   correction requires structures with data and dates fields. TYPE is
%   either 'multiplicative' or 'additive'. FREQ is 'm' for monthly or 'y'
%   for annual correction. CAP limits the scaling factor and defaults to
%   Inf.
%
%   DTF contains the scaling factors evaluated at percentile levels P. Its
%   first dimension is 1 for annual correction and 12 for monthly
%   correction.

    if ~exist('freq', 'var')
        freq = 'y';
    end
    if ~exist('cap', 'var')
        cap = inf;
    end

    switch lower(freq)
        case 'y'
            if isstruct(obs), obs = obs.data; end
            if isstruct(ref), ref = ref.data; end
            if isstruct(fut), fut = fut.data; end

            [out, dtf, P] = rank_based_scaling( ...
                fut, ref, obs, N, type, cap);

        case 'm'
            dtf = zeros(12, N);
            for month_id = 1:12
                obs_idx = find(obs.dates(:, 2) == month_id);
                fut_idx = find(fut.dates(:, 2) == month_id);
                ref_idx = find(ref.dates(:, 2) == month_id);

                [out.data(fut_idx), dtf(month_id, :), P] = ...
                    rank_based_scaling( ...
                    fut.data(fut_idx), ref.data(ref_idx), ...
                    obs.data(obs_idx), N, type, cap);
            end
            out.dates = fut.dates;

        otherwise
            error('daily_translation:UnsupportedFrequency', ...
                'Frequency must be ''m'' (monthly) or ''y'' (annual).');
    end
end
