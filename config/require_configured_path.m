function value = require_configured_path(value, field_name)
%REQUIRE_CONFIGURED_PATH Reject an unresolved path placeholder.
%   VALUE = REQUIRE_CONFIGURED_PATH(VALUE, FIELD_NAME) returns VALUE when it
%   is configured and otherwise raises an error that identifies the missing
%   paths() field.

    if ~(ischar(value) || (isstring(value) && isscalar(value)))
        error('require_configured_path:InvalidType', ...
            'Configuration field "%s" must contain one path.', field_name);
    end

    value = char(value);
    if ~isempty(regexp(value, '<[A-Z][A-Z0-9_]*>', 'once'))
        error('require_configured_path:UnresolvedPlaceholder', ...
            ['Configuration field cfg.%s is unresolved ("%s"). ', ...
             'Edit config/paths.m or set its documented environment variable.'], ...
            field_name, value);
    end
end
