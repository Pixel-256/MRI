%% a72a_palm_wholebrain.m
% 组间比较：MDD vs BD — PALM 置换检验（TFCE + FWE）
% 依赖：DPABI y_GroupAnalysis_PermutationTest_Image + PALM

addpath(fullfile(fileparts(mfilename('fullpath')), 'utils'));
proj = project_root();
fMRI_path('add');

% PALM / DPABI Stats 路径
palm_root = fullfile(proj, 'toolbox', 'fMRI常用工具包', 'fMRI常用工具包', 'DPABI_V4.2_190919', 'StatisticalAnalysis');
addpath(genpath(palm_root));

result_root = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc');
fc_root = fullfile(result_root, 'FC_Analysis');
out_root = fullfile(proj, 'result', 'fMRI', 'intermediate', 'FC_GroupStats_PALM');
if ~exist(out_root, 'dir'); mkdir(out_root); end

%% 分组信息
subjects = subject_info('subjects')';
group_label = subject_info('group_label');

seeds = {'DLPFC_L','DLPFC_R','rACC','sgACC','Thalamus_L','Thalamus_R',...
         'Amygdala_L','Amygdala_R','Insula_L','Insula_R',...
         'Hippocampus_L','Hippocampus_R','mPFC','OFC_L','OFC_R',...
         'Precuneus','Auditory_L','Auditory_R','Caudate_L','Caudate_R',...
         'PCC','NAcc_L'};

%% 设计矩阵：两群体均值模型
%  MDD → [1 0]    BD → [0 1]
subjects = subject_info('subjects');
group_label = subject_info('group_label');
keep = false(numel(subjects), 1);
for s = 1:numel(subjects)
    f = fullfile(fc_root, subjects{s}, ['zFC_' seeds{1} '.nii']);
    keep(s) = exist(f, 'file');
end
subjects = subjects(keep);
group_label = group_label(keep);
Predictor = zeros(numel(subjects), 2);
for s = 1:numel(subjects)
    if group_label(s) == 1
        Predictor(s, :) = [1, 0];
    else
        Predictor(s, :) = [0, 1];
    end
end
Contrast = [1, -1];   % MDD > BD

%% PALM 参数
PALMSettings.nPerm = 5000;
PALMSettings.ClusterInference = 0;
PALMSettings.ClusterFormingThreshold = 2.3;
PALMSettings.TFCE = 1;                % TFCE 增强
PALMSettings.FDR = 0;
PALMSettings.TwoTailed = 1;           % 双尾
PALMSettings.AccelerationMethod = 'NoAcceleration';
PALMSettings.SurfFile = '';
PALMSettings.SurfAreaFile = '';

%% 脑掩模：取第一个种子点第一个被试的 zFC，去 NaN 和零
ref_subj = subjects{1};
ref_seed = seeds{1};
ref_file = fullfile(fc_root, ref_subj, ['zFC_' ref_seed '.nii']);
if ~exist(ref_file, 'file')
    error('找不到参考文件: %s', ref_file);
end
Vmask = spm_vol(ref_file);
mask_data = spm_read_vols(Vmask);
brain_mask = isfinite(mask_data) & (mask_data ~= 0);
Vmask.fname = fullfile(out_root, 'mask.nii');
spm_write_vol(Vmask, brain_mask);
fprintf('脑掩模: %s (%d 体素)\n', Vmask.fname, sum(brain_mask(:)));

%% 逐种子点 PALM 置换检验
for si = 1:length(seeds)
    seed = seeds{si};
    % 跳过已有结果的种子
    seed_done = fullfile(out_root, seed, 'MDD_vs_BD_vox_tstat.nii');
    if exist(seed_done, 'file'); fprintf('  %s 已有结果，跳过\n', seed); continue; end

    fprintf('\n======== %s: MDD vs BD (PALM, TFCE, 5000 perm) ========\n', seed);

    % 收集所有被试的 zFC 文件
    files = {};
    for s = 1:length(subjects)
        f = fullfile(fc_root, subjects{s}, ['zFC_' seed '.nii']);
        if exist(f, 'file')
            files{end+1} = f;
        else
            fprintf('  警告: 缺失 %s\n', f);
        end
    end

    if length(files) < 4
        fprintf('  跳过: 只有 %d/4 个文件\n', length(files));
        continue;
    end

    seed_out = fullfile(out_root, seed);
    mkdir(seed_out);

    % PALM 置换检验（DPABI 封装）
    y_GroupAnalysis_PermutationTest_Image(...
        files, ...                                      % DependentVolume
        Predictor, ...                                  % Predictor
        fullfile(seed_out, 'MDD_vs_BD'), ...            % OutputName
        Vmask.fname, ...                                % MaskFile
        [], ...                                         % CovVolume（无协变量）
        Contrast, ...                                   % Contrast
        'T', ...                                        % TF_Flag
        0, ...                                          % IsOutputResidual
        [], ...                                         % Header
        PALMSettings);                                  % PALM settings

    fprintf('  ✓ %s 完成\n', seed);
end

fprintf('\n✅ 全部完成！结果: %s\n', out_root);

% 清理 PALM 临时文件（每个种子点目录下的 Temp/）
for si = 1:length(seeds)
    temp_dir = fullfile(out_root, seeds{si}, 'Temp');
    if exist(temp_dir, 'dir'); rmdir(temp_dir, 's'); end
end

fMRI_path('remove');
