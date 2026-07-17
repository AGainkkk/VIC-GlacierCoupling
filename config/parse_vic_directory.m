function [data_root, gcm_name, scenario] = parse_vic_directory(vic_dir)
%PARSE_VIC_DIRECTORY Parse <DATA_ROOT>/<GCM_NAME>/VIC/<SCENARIO> safely.
%   [DATA_ROOT, GCM_NAME, SCENARIO] = PARSE_VIC_DIRECTORY(VIC_DIR) accepts
%   either slash style and does not depend on a fixed drive letter or root
%   depth.

    if ~(ischar(vic_dir) || (isstring(vic_dir) && isscalar(vic_dir)))
        error('parse_vic_directory:InvalidType', ...
            'vic_dir must be a character vector or a string scalar.');
    end

    normalized_dir = strrep(char(vic_dir), '/', filesep);
    normalized_dir = strrep(normalized_dir, '\', filesep);
    while ~isempty(normalized_dir) && any(normalized_dir(end) == ['/', '\'])
        normalized_dir(end) = [];
    end

    [vic_parent, scenario] = fileparts(normalized_dir);
    [gcm_dir, vic_folder] = fileparts(vic_parent);
    [data_root, gcm_name] = fileparts(gcm_dir);

    if isempty(data_root) || isempty(gcm_name) || isempty(scenario) || ...
            ~strcmpi(vic_folder, 'VIC')
        error('parse_vic_directory:UnexpectedLayout', ...
            ['Expected vic_dir to follow ', ...
             '<DATA_ROOT>/<GCM_NAME>/VIC/<SCENARIO>; ', ...
             'received "%s".'], char(vic_dir));
    end
end
