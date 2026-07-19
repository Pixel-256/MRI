function fMRI_path(action)
% fMRI_path('add')  — 添加 SPM + DPABI + 项目工具路径
% fMRI_path('remove') — 移除这些路径

paths.spm = 'D:\MRI\Osprey\Toolbox_spm12\spm';
paths.dpabi = 'D:\MRI\toolbox\fMRI常用工具包\fMRI常用工具包\DPABI_V4.2_190919';
paths.code = 'D:\MRI\0_code\fMRI';

switch lower(action)
    case 'add'
        addpath(paths.spm);
        addpath(genpath(fullfile(paths.dpabi, 'DPARSF', 'Subfunctions')));
        addpath(genpath(fullfile(paths.dpabi, 'Viewer')));
        addpath(paths.code);
        spm('defaults', 'FMRI');
        spm_jobman('initcfg');      % 显式初始化 batch 系统
        fprintf('✓ fMRI 路径已就绪\n');
    case 'remove'
        rmpath(paths.code);
        rmpath(genpath(fullfile(paths.dpabi, 'Viewer')));
        rmpath(genpath(fullfile(paths.dpabi, 'DPARSF', 'Subfunctions')));
        rmpath(paths.spm);
        fprintf('✓ fMRI 路径已清理\n');
end
