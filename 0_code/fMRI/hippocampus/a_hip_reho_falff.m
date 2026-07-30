%% a3.5_batch_reho_falff.m
% ReHo（局部一致性）+ fALFF（低频振幅）
% 输入：a3 产出的 resampled_3mm.nii（3mm 已降采样）
% 依赖：DPABI y_reho / y_alff_falff

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'utils'));
fMRI_path('add');

proj = project_root();
result_root = fullfile(proj, 'result', 'fMRI', 'hippocampus', 'intermediate');
fc_root = fullfile(result_root, 'FC_Analysis');
reho_root = fullfile(result_root, 'ReHo');
falff_root = fullfile(result_root, 'fALFF');
if ~exist(reho_root, 'dir'); mkdir(reho_root); end
if ~exist(falff_root, 'dir'); mkdir(falff_root); end

params.TR = 0.9;
params.band = [0.01 0.08];
params.n_voxel = 27;  % ReHo 3×3×3 邻域

%% 扫描被试（取 FC_Analysis 下已有 resampled_3mm.nii 的）
fprintf('扫描 FC_Analysis...\n');
subj_dirs = dir(fc_root);
subj_dirs = subj_dirs([subj_dirs.isdir]);
subj_dirs = subj_dirs(~ismember({subj_dirs.name}, {'.','..'}));

valid_subjects = {};
bold_3mm = {};
for s = 1:length(subj_dirs)
    subj_name = subj_dirs(s).name;
    f = fullfile(fc_root, subj_name, 'resampled_3mm.nii');
    if ~exist(f, 'file'); continue; end
    valid_subjects{end+1} = subj_name;
    bold_3mm{end+1} = f;
    fprintf('  ✓ %s\n', subj_name);
end
fprintf('共 %d 个被试\n', length(valid_subjects));
if isempty(valid_subjects); error('无 resampled_3mm.nii，请先跑 a3'); end

%% 脑掩膜（所有被试交集，避免 NaN 边缘）
fprintf('\n生成脑掩膜（交集）...\n');
mask_intersect = [];
for s = 1:length(valid_subjects)
    V = spm_vol(bold_3mm{s});
    vol = spm_read_vols(V(1));
    mask_s = isfinite(vol) & (vol ~= 0);
    if isempty(mask_intersect)
        mask_intersect = mask_s;
    else
        mask_intersect = mask_intersect & mask_s;
    end
end
mask_file = fullfile(result_root, 'brain_mask_3mm.nii');
% 用第一个被试的 V 确保空间参数正确
Vfirst = spm_vol(bold_3mm{1});
Vmask = Vfirst(1);
Vmask.fname = mask_file;
spm_write_vol(Vmask, mask_intersect);
fprintf('  %d/%d 体素\n', sum(mask_intersect(:)), numel(mask_intersect));

%% 逐被试 ReHo + fALFF
for s = 1:length(valid_subjects)
    subj_name = valid_subjects{s};
    src_3mm = bold_3mm{s};
    fprintf('\n[%d/%d] %s\n', s, length(valid_subjects), subj_name);

    %% ReHo
    reho_file = fullfile(reho_root, [subj_name '_ReHo.nii']);
    if ~exist(reho_file, 'file')
        fprintf('  ReHo...');
        try
            y_reho(src_3mm, params.n_voxel, mask_file, reho_file, ...
                   1, params.band, params.TR, '', '', '', [], 10);
            fprintf(' ✓\n');
        catch ME
            fprintf(' 失败: %s\n', ME.message);
        end
    else
        fprintf('  ReHo 已存在\n');
    end

    %% fALFF
    falff_out = fullfile(falff_root, [subj_name '_fALFF.nii']);
    alff_out  = fullfile(falff_root, [subj_name '_ALFF.nii']);
    if ~exist(falff_out, 'file') || ~exist(alff_out, 'file')
        fprintf('  fALFF...');
        try
            y_alff_falff(src_3mm, params.TR, params.band(2), params.band(1), ...
                         mask_file, {alff_out; falff_out}, '', '', [], 10);
            fprintf(' ✓\n');
        catch ME
            fprintf(' 失败: %s\n', ME.message);
        end
    else
        fprintf('  fALFF 已存在\n');
    end
end

%% 平滑（6mm FWHM，组比较前标准步骤）
fprintf('\n平滑（6mm FWHM）...\n');
for s = 1:length(valid_subjects)
    subj_name = valid_subjects{s};
    src = fullfile(reho_root, [subj_name '_ReHo.nii']);
    if exist(src, 'file')
        dst = fullfile(reho_root, [subj_name '_ReHo_s6.nii']);
        if ~exist(dst, 'file')
            spm_smooth(src, dst, [6 6 6]);
            fprintf('  %s_ReHo_s6 ✓\n', subj_name);
        end
    end
    src = fullfile(falff_root, [subj_name '_fALFF.nii']);
    if exist(src, 'file')
        dst = fullfile(falff_root, [subj_name '_fALFF_s6.nii']);
        if ~exist(dst, 'file')
            spm_smooth(src, dst, [6 6 6]);
            fprintf('  %s_fALFF_s6 ✓\n', subj_name);
        end
    end
end

fprintf('\n✅ 完成!\n');
fprintf('  ReHo: %s/<subj>_ReHo[_s6].nii\n', reho_root);
fprintf('  fALFF: %s/<subj>_fALFF[_s6].nii\n', falff_root);
fMRI_path('remove');
