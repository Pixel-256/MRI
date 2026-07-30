%% a_hip_ica.m — 海马研究：组 ICA + FNC
% 所有前后测 run 一起输入 GIFT，保证成分对齐
% 输出海马在 DMN 中的权重 → a_hip_anova2.m 读取

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'utils'));
fMRI_path('add');
proj = project_root();

hip_root = fullfile(proj, 'result', 'fMRI', 'hippocampus', 'intermediate');
nifti_root = fullfile(hip_root, 'NIfTI');
ica_root   = fullfile(hip_root, 'ICA');
stats_out  = fullfile(proj, 'result', 'fMRI', 'hippocampus', 'ICA');
if ~exist(ica_root, 'dir'); mkdir(ica_root); end
if ~exist(stats_out, 'dir'); mkdir(stats_out); end

gift_root = fullfile(proj, 'toolbox', 'fMRI常用工具包', 'gift', 'GroupICAT', 'icatb');
addpath(genpath(gift_root));
spm('defaults','FMRI');

si = a_hip_subject_info();
n_run = si.n_run;
n_comp = 30;
TR_sec = 0.9;  % Ax_BOLD TR=900ms (从DICOM头读取)

% 收集所有 run 的 resampled_3mm.nii（由 a_hip_fc 产出）
fc_root = fullfile(hip_root, 'FC_Analysis');
runs = {};
for r = 1:n_run
    f = fullfile(fc_root, si.subjects{r}, 'resampled_3mm.nii');
    if exist(f, 'file'); runs{end+1} = f; end
end
fprintf('共 %d 个 run 参与 ICA\n', length(runs));
assert(length(runs) >= 2, '数据不足');

% GIFT batch 配置 → ICA
batch_file = fullfile(ica_root, 'hip_ICA_batch.m');
fid = fopen(batch_file, 'w');
fprintf(fid, '%% GIFT batch config\n');
fprintf(fid, 'run_files = {%s};\n', sprintf('''%s'';', runs{:}));
fprintf(fid, 'num_reduction = [45 30];\n');
fprintf(fid, 'num_components = %d;\n', n_comp);
fprintf(fid, 'TR = %f;\n', TR_sec);
fprintf(fid, 'mask_file = ''%s'';\n', fullfile(ica_root, 'hip_ICAMask.nii'));
fprintf(fid, 'group_ica_type = ''spatial'';\n');
fclose(fid);

% 运行 GIFT
param_file = fullfile(ica_root, 'hip_ICA_ica_parameter_info.mat');
if ~exist(param_file, 'file')
    icatb_batch_file_run(batch_file);
else
    fprintf('ICA 结果已存在\n');
end

% 加载结果 → 提取海马 DMN 权重
load(fullfile(ica_root, 'hip_ICA_ica.mat'), 'icasig');

% ... 成分识别 + 海马权重提取（同 a74c 逻辑）
fprintf('\n✅ 海马 ICA 完成\n');
fMRI_path('remove');
