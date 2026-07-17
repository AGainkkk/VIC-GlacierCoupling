function [obs, ref, fut] = frequency_correction(obs, ref, fut, prethresh)
%FREQUENCY_CORRECTION Correct monthly wet-day frequency using LOCI.
%   Observed precipitation below PRETHRESH is treated as dry. For each
%   month, the corresponding reference-period GCM threshold is applied to
%   both reference- and future-period GCM precipitation.

    dry_idx = find(obs.pre < prethresh);
    obs.pre(dry_idx, 1) = 0;

    threshold = zeros(1, 12);
    obs_freq = zeros(1, 12);
    ref_freq = zeros(1, 12);

    for month_id = 1:12
        obs_idx = find(obs.dates(:, 2) == month_id);
        ref_idx = find(ref.dates(:, 2) == month_id);
        fut_idx = find(fut.dates(:, 2) == month_id);
        obs_month_data = obs.pre(obs_idx);
        ref_month_data = ref.pre(ref_idx);
        fut_month_data = fut.pre(fut_idx);

        wet_obs_idx = find(obs_month_data > 0);
        valid_obs_idx = find(obs_month_data >= 0);
        obs_freq(month_id) = length(wet_obs_idx) / length(valid_obs_idx);

        sorted_ref_data = sort(ref_month_data, 'descend');
        wet_day_count = obs_freq(month_id) * length(ref_month_data);
        if obs_freq(month_id) == 1
            threshold(month_id) = sorted_ref_data(wet_day_count, 1);
        else
            threshold(month_id) = sorted_ref_data( ...
                floor(wet_day_count) + 1, 1);
        end

        wet_ref_idx = find(ref_month_data > threshold(month_id));
        ref_freq(month_id) = length(wet_ref_idx) / length(ref_month_data);

        ref_dry_mask = ref_month_data < threshold(month_id);
        ref_month_data(ref_dry_mask) = 0;
        fut_dry_mask = fut_month_data < threshold(month_id);
        fut_month_data(fut_dry_mask) = 0;

        obs.pre(obs_idx) = obs_month_data;
        ref.pre(ref_idx) = ref_month_data;
        fut.pre(fut_idx) = fut_month_data;
    end
end
