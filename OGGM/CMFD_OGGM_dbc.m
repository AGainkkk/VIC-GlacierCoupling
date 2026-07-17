%% Extract CMFD precipitation and temperature for the OGGM input domain
clear; clc; close all
% Locate the shared project configuration independently of the current folder.
script_dir = fileparts(mfilename('fullpath'));
project_root = fileparts(fileparts(script_dir));
addpath(project_root);
cfg = setup_project();
reference_data_root = require_configured_path( ...
    cfg.reference_data_root, 'reference_data_root');
static_data_dir = require_configured_path(cfg.static_data_dir, 'static_data_dir');

% Original and historical-reference date ranges.
D0 = datetime(1979, 1, 1):datetime(2018, 12, 31);
D_ref = datetime(1985, 1, 1):datetime(2014, 12, 31);
[~, i0, ~] = intersect(D0, D_ref);

% Coordinates of the original CMFD grid.
LON = 70.05:0.1:139.95;
LAT = 15.05:0.1:54.95;

% Coordinates of the target subregion (34 latitudes by 152 longitudes).
LAT_RANGE = 27.95:0.1:31.25;
LON_RANGE = 81.95:0.1:97.05;

% Use a tolerance to avoid floating-point coordinate mismatches.
lat_idx = find(ismembertol(LAT, LAT_RANGE, 1e-5));
lon_idx = find(ismembertol(LON, LON_RANGE, 1e-5));

% Load all daily files and extract the target subregion.
input_dirs = {
    fullfile(reference_data_root, 'CMFDdata', 'DailyData', 'Prec')
    fullfile(reference_data_root, 'CMFDdata', 'DailyData', 'MeanT')
};
input_pattern = '*.mat';
V = cell(length(input_dirs), 1);
for j = 1:length(input_dirs)
    input_files = dir(fullfile(input_dirs{j}, input_pattern));
    V{j} = [];
    for i = 1:numel(input_files)
        loaded = load(fullfile(input_dirs{j}, input_files(i).name));
        target_field = fieldnames(loaded);
        V{j} = cat(3, V{j}, ...
            loaded.(target_field{1})(lon_idx, lat_idx, :));
    end
    V{j} = V{j}(:, :, i0);
end

CMFD.dates = datevec(D_ref);
CMFD.pre = V{1} .* 24;
CMFD.tmean = V{2} - 273.15;

if ~isfolder(static_data_dir)
    mkdir(static_data_dir);
end
save(fullfile(static_data_dir, 'CMFD_OGGM_dbc.mat'), 'CMFD', '-mat');
