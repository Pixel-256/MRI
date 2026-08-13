function varargout = fMRI_path(action)
% fMRI_path('add')     — Add SPM + DPABI + utility paths
% fMRI_path('remove')  — Remove those paths
% proj = fMRI_path('root') — Return project root

proj = project_root();

switch lower(action)
    case 'add'
        % 工具包路径（见 ENVIRONMENT.md 安装说明）
        p_spm   = fullfile(proj, 'toolbox', 'spm12');
        p_dpabi = fullfile(proj, 'toolbox', 'dpabi');
        p_bct   = fullfile(proj, 'toolbox', 'bct');
        p_bn    = fullfile(proj, 'toolbox', 'brainnet');
        p_code  = fullfile(proj, 'code');

        addpath(p_spm);
        addpath(genpath(fullfile(p_dpabi, 'DPARSF', 'Subfunctions')));
        addpath(genpath(fullfile(p_dpabi, 'Viewer')));
        addpath(p_bct);
        addpath(p_bn);
        addpath(p_code);
        spm('defaults', 'FMRI');
        spm_jobman('initcfg');
        fprintf('✓ fMRI 路径已就绪  (root: %s)\n', proj);

    case 'remove'
        p_spm   = fullfile(proj, 'toolbox', 'spm12');
        p_dpabi = fullfile(proj, 'toolbox', 'dpabi');
        p_code  = fullfile(proj, 'code');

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
