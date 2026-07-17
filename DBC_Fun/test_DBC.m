function [cor_ref, cor_fut] = test_DBC(obs, ref, fut, prethresh, flag)
%TEST_DBC Apply daily bias correction to climate-model forcing.
%   Precipitation wet-day frequency is corrected using daily local
%   intensity scaling (LOCI). Precipitation amount, temperature, and wind
%   speed are corrected using the daily translation method.
%
%   The original LOCI method was proposed by Schmidli, J., Frei, C., and
%   Vidale, P. L. (2006), "Downscaling from GCM precipitation: a benchmark
%   for dynamical and statistical downscaling methods," International
%   Journal of Climatology, 26, 679-689.
%
%   Written by Jie Chen, Ph.D., December 2011.

    if nargin < 5
        flag = 'his';
    end
    if strcmpi(flag, 'his')
        flag = 'his';
    else
        flag = 'fut';
    end

    cor_ref = [];
    cor_fut = [];

    %% Correct wet-day frequency using LOCI.
    [obs_pre, ref_pre, fut_pre] = ...
        frequency_correction(obs, ref, fut, prethresh);

    %% Correct precipitation amount using daily translation.
    obs.data = obs_pre.pre;
    ref.data = ref_pre.pre;
    fut.data = fut_pre.pre;

    if strcmp(flag, 'his')
        [out_pre_dbc_ref, dtf_pre_ref, p_pre_ref] = ...
            daily_translation( ...
            obs, ref, ref, 100, 'multiplicative', 'm', 10); %#ok<ASGLU>
        cor_ref.pre = out_pre_dbc_ref.data';
        cor_ref.dates = out_pre_dbc_ref.dates;
    else
        [out_pre_dbc_fut, dtf_pre_fut, p_pre_fut] = ...
            daily_translation( ...
            obs, ref, fut, 100, 'multiplicative', 'm', 10); %#ok<ASGLU>
        cor_fut.pre = out_pre_dbc_fut.data';
        cor_fut.dates = out_pre_dbc_fut.dates;
    end

    %% Correct temperature variables.
    if isfield(obs, 'tmean')
        obs.data = obs.tmean;
        ref.data = ref.tmean;
        fut.data = fut.tmean;
        if strcmp(flag, 'his')
            [out_tmean_dbc_ref, dtf_pre_ref, p_pre_ref] = ...
                daily_translation( ...
                obs, ref, ref, 100, 'additive', 'm', inf); %#ok<ASGLU>
            cor_ref.tmean = out_tmean_dbc_ref.data';
        else
            [out_tmean_dbc_fut, dtf_pre_fut, p_pre_fut] = ...
                daily_translation( ...
                obs, ref, fut, 100, 'additive', 'm', inf); %#ok<ASGLU>
            cor_fut.tmean = out_tmean_dbc_fut.data';
        end
    end

    if isfield(obs, 'tmax')
        obs.data = obs.tmax;
        ref.data = ref.tmax;
        fut.data = fut.tmax;
        if strcmp(flag, 'his')
            [out_tmax_dbc_ref, dtf_pre_ref, p_pre_ref] = ...
                daily_translation( ...
                obs, ref, ref, 100, 'additive', 'm', inf); %#ok<ASGLU>
            cor_ref.tmax = out_tmax_dbc_ref.data';
        else
            [out_tmax_dbc_fut, dtf_pre_fut, p_pre_fut] = ...
                daily_translation( ...
                obs, ref, fut, 100, 'additive', 'm', inf); %#ok<ASGLU>
            cor_fut.tmax = out_tmax_dbc_fut.data';
        end
    end

    if isfield(obs, 'tmin')
        obs.data = obs.tmin;
        ref.data = ref.tmin;
        fut.data = fut.tmin;
        if strcmp(flag, 'his')
            [out_tmin_dbc_ref, dtf_pre_ref, p_pre_ref] = ...
                daily_translation( ...
                obs, ref, ref, 100, 'additive', 'm', inf); %#ok<ASGLU>
            cor_ref.tmin = out_tmin_dbc_ref.data';
        else
            [out_tmin_dbc_fut, dtf_pre_fut, p_pre_fut] = ...
                daily_translation( ...
                obs, ref, fut, 100, 'additive', 'm', inf); %#ok<ASGLU>
            cor_fut.tmin = out_tmin_dbc_fut.data';
        end
    end

    %% Correct wind speed.
    if isfield(obs, 'win')
        obs.data = obs.win;
        ref.data = ref.win;
        fut.data = fut.win;
        if strcmp(flag, 'his')
            [out_win_dbc_ref, dtf_pre_ref, p_pre_ref] = ...
                daily_translation( ...
                obs, ref, ref, 100, 'multiplicative', 'm', 3); %#ok<ASGLU>
            cor_ref.win = out_win_dbc_ref.data';
        else
            [out_win_dbc_fut, dtf_pre_fut, p_pre_fut] = ...
                daily_translation( ...
                obs, ref, fut, 100, 'multiplicative', 'm', 3); %#ok<ASGLU>
            cor_fut.win = out_win_dbc_fut.data';
        end
    end
end
