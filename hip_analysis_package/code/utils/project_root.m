function root = project_root()
% PROJECT_ROOT  Return the project root directory
%   root = project_root() walks up from this file's location until a
%   directory containing `code/` is found (the marker for the package root).
%   Result is cached (persistent) so repeated calls are free.
%
%   All analysis scripts use this to derive input / output paths so the
%   entire project can be moved to another drive or machine without editing
%   any file.

persistent ROOT
if isempty(ROOT)
    ROOT = locate_root();
end
root = ROOT;
end

% -------------------------------------------------------------------------
function r = locate_root()
d = fileparts(mfilename('fullpath'));   % <root>/code/utils
for i = 1:20
    if exist(fullfile(d, 'code'), 'dir')
        r = d;
        return;
    end
    parent = fileparts(d);
    if isempty(parent) || strcmp(parent, d)
        break;
    end
    d = parent;
end
error('project_root:notfound', ...
    'Cannot locate project root (no 0_code/ directory found above %s)\n', ...
    fileparts(mfilename('fullpath')));
end
