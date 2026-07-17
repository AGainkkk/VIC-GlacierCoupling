function divide_runoff(PATH)
%DIVIDE_RUNOFF Partition VIC runoff into snowmelt and rainfall components.
%   PATH is the VIC working directory containing Result and soil_veg.

    cfg = paths();
    load(fullfile(cfg.static_data_dir, 'Grid.mat'), 'G');

    grid_lat = G(:, 1);
    grid_lon = G(:, 2);
    R_VIC = cell(length(G), 1);
    parfor ii = 1:length(G)
        flux_name = strcat('fluxes_', ...
            num2str(grid_lat(ii), '%.2f'), '_', ...
            num2str(grid_lon(ii), '%.2f'));
        fluxes_file = fullfile(PATH, 'Result', 'Save', flux_name);
        if ~exist(fluxes_file, 'file')
            fluxes_file = fullfile(PATH, 'Result', flux_name);
        end

        % VIC output variables follow the archived flux-file column contract.
        Result = readmatrix(fluxes_file, 'FileType', 'text');
        ET = Result(:, 5);
        R = Result(:, 6);
        B = Result(:, 7);
        W = sum(Result(:, 8:10), 2);
        SWE = Result(:, 11);
        M = Result(:, 12);
        Rain = Result(:, 13);
        Snow = Result(:, 14);

        n = length(Result);
        Sub = zeros(n, 1);
        f_w_snow = zeros(n, 1);
        f_w_rain = zeros(n, 1);
        B_snow = zeros(n, 1);
        f_w_snow(1) = 0.5;
        f_w_rain(1) = 0.5;

        % Partition surface runoff at every time step.
        denom = M + Rain;
        denom(denom == 0) = eps;
        f_i_snow = min(M ./ denom, 1);
        f_i_rain = 1 - f_i_snow;
        i_vec = Rain + M - R;
        R_snow = M - f_i_snow .* i_vec;
        if min(R - R_snow) < -1e-3
            warning('divide_runoff:SurfaceRunoffImbalance', ...
                'Grid %d has a surface-runoff partitioning imbalance.', ii);
        end

        % Propagate the snow and rainfall fractions through soil storage.
        for tt = 2:n
            Sub(tt) = SWE(tt - 1) + Snow(tt) - M(tt) - SWE(tt);
            f_w_snow(tt) = ( ...
                f_w_snow(tt - 1) .* W(tt - 1) ...
                + f_i_snow(tt - 1) * i_vec(tt) ...
                - f_w_snow(tt - 1) .* (ET(tt) - Sub(tt)) ...
                - f_w_snow(tt - 1) .* B(tt)) ./ W(tt);
            f_w_rain(tt) = ( ...
                f_w_rain(tt - 1) .* W(tt - 1) ...
                + f_i_rain(tt - 1) * i_vec(tt) ...
                - f_w_rain(tt - 1) .* (ET(tt) - Sub(tt)) ...
                - f_w_rain(tt - 1) .* B(tt)) ./ W(tt);
            B_snow(tt) = f_w_snow(tt) .* B(tt);
        end
        if min(B - B_snow) < -1e-3
            warning('divide_runoff:BaseflowImbalance', ...
                'Grid %d has a baseflow partitioning imbalance.', ii);
        end

        RB_snow = R_snow + B_snow;
        if min(R + B - RB_snow) < -1e-3
            warning('divide_runoff:TotalRunoffImbalance', ...
                'Grid %d has a total-runoff partitioning imbalance.', ii);
        end

        R_VIC{ii}(:, 1) = round(min(R + B, RB_snow), 6); %#ok<PFOUS>
        R_VIC{ii}(:, 2) = round(R + B - R_VIC{ii}(:, 1), 6);
    end

    save(fullfile(PATH, 'R_VIC.mat'), 'R_VIC');
end
