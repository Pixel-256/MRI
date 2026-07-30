%% a72c_brainnet_cortex.m
% 全脑 PALM 结果 → BrainNet 皮层图
%
% 输入: a72a_palm_wholebrain 产出的 FC_GroupStats_PALM
%
% 首次: BrainNet GUI 调参数:
%   File → Load Surface(BrainMesh_ICBM152.nv) + Volume(随便选一个T.nii)
%   Option → Volume → Display:Positive&Negative, 调色标
%   Option → Save Config → 保存为 brainnet_cortex_cfg.mat

proj = project_root();
brainnet_path = fullfile(proj, 'toolbox', 'fMRI常用工具包', 'fMRI常用工具包', 'BrainNet');
addpath(brainnet_path);
addpath(fullfile(brainnet_path, 'BrainNet_spm12_files'));  % BrainNet_spm_vol 等

stats_root = fullfile(proj, 'result', 'fMRI', 'intermediate', 'FC_GroupStats_PALM');
out_dir = fullfile(proj, 'result', 'fMRI', 'FC', 'Figures');
cfg_file = fullfile(out_dir, 'brainnet_cortex_cfg.mat');
if ~exist(out_dir, 'dir'); mkdir(out_dir); end
if ~exist(cfg_file, 'file')
    error('请先 GUI 调参:\n  BrainNet → Load Surface + Volume → Option调好 → Save Config\n  路径: %s', cfg_file);
end

surf = fullfile(brainnet_path, 'Data', 'SurfTemplate', 'BrainMesh_ICBM152.nv');
seeds = {'DLPFC_L','DLPFC_R','rACC','sgACC','Thalamus_L','Thalamus_R',...
         'Amygdala_L','Amygdala_R','Insula_L','Insula_R',...
         'Hippocampus_L','Hippocampus_R','mPFC','OFC_L','OFC_R',...
         'Precuneus','Auditory_L','Auditory_R','Caudate_L','Caudate_R',...
         'PCC','NAcc_L'};

for s = 1:length(seeds)
    vol = fullfile(stats_root, seeds{s}, 'MDD_vs_BD_vox_tstat.nii');
    if ~exist(vol, 'file')
        vol = fullfile(stats_root, seeds{s}, 'MDD_vs_BD_T.nii');
    end
    if ~exist(vol, 'file'); continue; end

    out = fullfile(out_dir, ['cortex_' seeds{s} '_MDDvsBD.png']);
    if exist(out, 'file'); continue; end

    % BrainNet_MapCfg 根据文件名后缀自动识别 Volume(.nii)
    BrainNet_MapCfg(surf, vol, cfg_file, out);
    fprintf('  %s\n', seeds{s});
end

fprintf('\n输出: %s\n', out_dir);
