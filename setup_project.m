function cfg = setup_project()
%SETUP_PROJECT Add project folders to the MATLAB path and return configuration.
%   Run this function from the archive root before executing individual
%   analysis or plotting sections. Machine-specific values are configured in
%   config/paths.m or through the environment variables documented there.

    project_root = fileparts(mfilename('fullpath'));
    addpath(fullfile(project_root, 'config'));
    cfg = paths();
end
