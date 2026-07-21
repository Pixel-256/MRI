function varargout = fMRI_path(action)
% fMRI_path('add')     — Add SPM + DPABI + project code paths
% fMRI_path('remove')  — Remove those paths
% proj = fMRI_path('root') — Return project root (delegates to project_root)

proj = project_root();

switch lower(action)
    case 'add'
        p_spm   = fullfile(proj, 'Osprey', 'Toolbox_spm12', 'spm');
        p_dpabi = fullfile(proj, 'toolbox', 'fMRI常用工具包', 'fMRI常用工具包', ...
                          'DPABI_V4.2_190919');
        p_code  = fullfile(proj, '0_code', 'fMRI');

        addpath(p_spm);
        addpath(genpath(fullfile(p_dpabi, 'DPARSF', 'Subfunctions')));
        addpath(genpath(fullfile(p_dpabi, 'Viewer')));
        addpath(p_code);
        spm('defaults', 'FMRI');
        spm_jobman('initcfg');
        fprintf('✓ fMRI 路径已就绪  (root: %s)\n', proj);

    case 'remove'
        p_spm   = fullfile(proj, 'Osprey', 'Toolbox_spm12', 'spm');
        p_dpabi = fullfile(proj, 'toolbox', 'fMRI常用工具包', 'fMRI常用工具包', ...
                          'DPABI_V4.2_190919');
        p_code  = fullfile(proj, '0_code', 'fMRI');

        rmpath(p_code);
        rmpath(genpath(fullfile(p_dpabi, 'Viewer')));
        rmpath(genpath(fullfile(p_dpabi, 'DPARSF', 'Subfunctions')));
        rmpath(p_spm);
        fprintf('✓ fMRI 路径已清理\n');

    case 'root'
        varargout{1} = proj;

    otherwise
        error('fMRI_path: Unknown action "%s".  Use ''add'', ''remove'', or ''root''.', action);
end
end
