function root = project_root()
% PROJECT_ROOT  Return the project root directory (parent of 0_code/)
%   root = project_root() walks up from this file's location until a
%   directory containing `0_code/` is found.  Result is cached (persistent)
%   so repeated calls are free.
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
d = fileparts(mfilename('fullpath'));   % e.g. D:\MRI\0_code\fMRI\utils
for i = 1:20
    if exist(fullfile(d, '0_code'), 'dir')
        r = d;
        return;
    end
    parent = fileparts(d);
    if isempty(parent) || strcmp(parent, d)   % filesystem root reached
        break;
    end
    d = parent;
end
error('project_root:notfound', ...
    'Cannot locate project root (no 0_code/ directory found above %s)\n', ...
    fileparts(mfilename('fullpath')));
end
