%% batch_dartel_normalize.m
% DARTEL 组模板创建 + MNI 归一化（独立后处理脚本）
% 在所有被试预处理完成后运行
% 需要：分割结果（c1/c2*.nii）+ 头动校正后文件（r*.nii）

addpath(fullfile(fileparts(mfilename('fullpath')), 'utils'));
fMRI_path('add');

%% 配置
proj = project_root();
result_root = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc');
nifti_root = fullfile(result_root, 'NIfTI');
output_root = fullfile(result_root, 'preprocessed_v2');
target_bold = 'Ax_BOLD';
target_t1 = {'T1', 'BRAVO'};

%% 扫描所有被试
subj_dirs = dir(nifti_root);
subj_dirs = subj_dirs([subj_dirs.isdir]);
subj_dirs = subj_dirs(~ismember({subj_dirs.name}, {'.', '..', 'DICOM', 'results', ...
    'conversion_report.xlsx', 'conversion_results.mat', 'preprocessed', 'preprocessed_v2'}));

fprintf('找到 %d 个被试\n', length(subj_dirs));

%% 收集所有被试的 GM/WM 分割结果
gm_files = {};
wm_files = {};
valid_subjects = {};
ref_dim = [256 256 160];  % 标准 T1 维度

for s = 1:length(subj_dirs)
    subj_name = subj_dirs(s).name;
    subj_nifti = fullfile(nifti_root, subj_name);

    % 找 T1 目录
    all_dirs = dir(subj_nifti);
    all_dirs = all_dirs([all_dirs.isdir]);
    t1_dir = '';
    for d = 1:length(all_dirs)
        for t = 1:length(target_t1)
            if contains(all_dirs(d).name, target_t1{t}, 'IgnoreCase', true)
                t1_dir = fullfile(subj_nifti, all_dirs(d).name);
                break;
            end
        end
        if ~isempty(t1_dir), break; end
    end

    if isempty(t1_dir)
        fprintf('  ⏭ %s: 无 T1，跳过\n', subj_name);
        continue;
    end

    gm = dir(fullfile(t1_dir, 'c1*.nii'));
    wm = dir(fullfile(t1_dir, 'c2*.nii'));

    if isempty(gm) || isempty(wm)
        fprintf('  ⏭ %s: 无分割结果，跳过\n', subj_name);
        continue;
    end

    % 检查分割结果维度（所有被试必须一致）
    gm_hdr = nifti(fullfile(t1_dir, gm(1).name));
    gm_dim = size(gm_hdr.dat);
    if length(gm_dim) < 3 || gm_dim(1) ~= 256 || gm_dim(2) ~= 256
        fprintf('  ⏭ %s: 分割结果维度异常 (%s)，跳过\n', subj_name, mat2str(gm_dim(1:3)));
        continue;
    end
    if any(gm_dim(1:3) ~= ref_dim)
        fprintf('  ⏭ %s: 分割结果维度不匹配 (%s vs %s)，跳过\n', subj_name, mat2str(gm_dim(1:3)), mat2str(ref_dim));
        continue;
    end

    gm_files{end+1} = fullfile(t1_dir, gm(1).name);
    wm_files{end+1} = fullfile(t1_dir, wm(1).name);
    valid_subjects{end+1} = subj_name;
    fprintf('  ✓ %s: GM/WM 已加载\n', subj_name);
end

fprintf('\n共 %d 个被试将参与 DARTEL 组模板创建\n', length(valid_subjects));

if length(valid_subjects) < 2
    error('DARTEL 需要至少 2 个被试');
end

%% Step 1: 创建 DARTEL 组模板
% 先检查是否已有模板文件
template_file = '';
template_dir = pwd;
template_names = {'Template_1_6.nii', 'Template_6.nii'};
search_dirs = {pwd};
if ~isempty(gm_files)
    search_dirs{end+1} = fileparts(gm_files{1});
end
for sd = 1:length(search_dirs)
    for tn = 1:length(template_names)
        tf = fullfile(search_dirs{sd}, template_names{tn});
        if exist(tf, 'file')
            template_file = tf;
            template_dir = search_dirs{sd};
            break;
        end
    end
    if ~isempty(template_file), break; end
end

if ~isempty(template_file)
    fprintf('找到已有模板: %s\n', template_file);
    fprintf('跳过 Step 1\n');
else
    fprintf('\n========================================\n');
    fprintf('Step 1: DARTEL 组模板创建\n');
    fprintf('========================================\n');

    matlabbatch = {};
    for s = 1:length(valid_subjects)
        matlabbatch{1}.spm.tools.dartel.warp.images{s} = {gm_files{s}; wm_files{s}};
    end
    matlabbatch{1}.spm.tools.dartel.warp.settings.template = 'Template_1';
    matlabbatch{1}.spm.tools.dartel.warp.settings.ngaus = [1 1];
    matlabbatch{1}.spm.tools.dartel.warp.settings.localregul = 1e-4;
    matlabbatch{1}.spm.tools.dartel.warp.settings.warpsrc = 0;
    matlabbatch{1}.spm.tools.dartel.warp.settings.optim.Rlet = 1;
    matlabbatch{1}.spm.tools.dartel.warp.settings.optim.Tol = 1e-6;
    matlabbatch{1}.spm.tools.dartel.warp.settings.optim.Slt = 1;
    matlabbatch{1}.spm.tools.dartel.warp.settings.optim.Mit = 32;
    matlabbatch{1}.spm.tools.dartel.warp.settings.optim.fwhm = 0;

    save(fullfile(output_root, 'batch_dartel_template_group.mat'), 'matlabbatch');
    try
        spm_jobman('run', matlabbatch);
        fprintf('DARTEL 组模板创建完成\n');
    catch ME
        fprintf('DARTEL 组模板创建失败: %s\n', ME.message);
        return;
    end

    % 创建后查找模板文件
    for tn = 1:length(template_names)
        tf = fullfile(pwd, template_names{tn});
        if exist(tf, 'file')
            template_file = tf;
            template_dir = pwd;
            break;
        end
        if ~isempty(gm_files)
            tf = fullfile(fileparts(gm_files{1}), template_names{tn});
            if exist(tf, 'file')
                template_file = tf;
                template_dir = fileparts(gm_files{1});
                break;
            end
        end
    end
    if isempty(template_file)
        error('DARTEL 模板创建后未找到模板文件');
    end
    fprintf('模板路径: %s\n', template_file);
end

%% Step 2: 逐被试 DARTEL 归一化
fprintf('\n========================================\n');
fprintf('Step 2: DARTEL MNI 归一化\n');
fprintf('========================================\n');

for s = 1:length(valid_subjects)
    subj_name = valid_subjects{s};
    subj_nifti = fullfile(nifti_root, subj_name);
    subj_output = fullfile(output_root, subj_name);
    bold_dir = '';

    % 找 BOLD 目录
    all_dirs = dir(subj_nifti);
    all_dirs = all_dirs([all_dirs.isdir]);
    bold_count = 0;
    for d = 1:length(all_dirs)
        if contains(all_dirs(d).name, target_bold, 'IgnoreCase', true)
            bc = length(dir(fullfile(subj_nifti, all_dirs(d).name, '*.nii')));
            if bc > bold_count
                bold_dir = fullfile(subj_nifti, all_dirs(d).name);
                bold_count = bc;
            end
        end
    end

    if isempty(bold_dir)
        fprintf('  ⏭ %s: 无 BOLD 目录\n', subj_name);
        continue;
    end

    % 使用 FinalOutput 中的 4D 文件
    final_dir = fullfile(subj_output, 'FinalOutput');
    if ~exist(final_dir, 'dir')
        fprintf('  ⏭ %s: 无 FinalOutput 目录，跳过\n', subj_name);
        continue;
    end
    % 使用 4D 文件（DARTEL 要求 images 数与 flowfields 数一致）
    src_4d = fullfile(final_dir, 'merged_4d.nii');
    if ~exist(src_4d, 'file')
        sr_files = dir(fullfile(final_dir, 'sr*.nii'));
        if isempty(sr_files)
            fprintf('  ⏭ %s: 无可归一化文件，跳过\n', subj_name);
            continue;
        end
        src_4d = fullfile(final_dir, 'temp_4d_dartel.nii');
        merge_3d_to_4d(final_dir, src_4d, 'sr*.nii');
    end
    r_paths = {src_4d};

    % 找 flowfield
    ff_dir = fileparts(gm_files{s});
    ff_search = dir(fullfile(ff_dir, 'u_rc1*.nii'));
    if isempty(ff_search)
        ff_search = dir(fullfile(ff_dir, 'u_c1*.nii'));
    end
    if isempty(ff_search)
        ff_search = dir(fullfile(template_dir, 'u_rc1*.nii'));
    end
    if isempty(ff_search)
        fprintf('  ⏭ %s: 未找到 flowfield\n', subj_name);
        continue;
    end
    flowfield = fullfile(ff_search(1).folder, ff_search(1).name);

    % DARTEL MNI 归一化
    matlabbatch = {};
    matlabbatch{1}.spm.tools.dartel.mni_norm.template = {template_file};
    matlabbatch{1}.spm.tools.dartel.mni_norm.data.subjs.flowfields = {flowfield};
    matlabbatch{1}.spm.tools.dartel.mni_norm.data.subjs.images{1} = r_paths;
    % 指定 1.5mm 标准 MNI 空间，保证输出 affine 为 MNI 标准
    matlabbatch{1}.spm.tools.dartel.mni_norm.vox = [1.5 1.5 1.5];
    matlabbatch{1}.spm.tools.dartel.mni_norm.bb = [NaN NaN NaN; NaN NaN NaN];
    matlabbatch{1}.spm.tools.dartel.mni_norm.preserve = 0;
    matlabbatch{1}.spm.tools.dartel.mni_norm.fwhm = [0 0 0];

    try
        spm_jobman('run', matlabbatch);
        fprintf('  ✓ %s: DARTEL 归一化完成\n', subj_name);

        % 复制 wr*.nii 到 FinalOutput
        w_files = dir(fullfile(final_dir, 'w*.nii'));
        final_dir = fullfile(subj_output, 'FinalOutput');
        if ~isempty(w_files) && exist(final_dir, 'dir')
            for f = 1:length(w_files)
                % 已直接在 FinalOutput 中
            end
            fprintf('    已复制 %d 个归一化文件到 FinalOutput\n', length(w_files));
        end
    catch ME
        fprintf('  ✗ %s: DARTEL 归一化失败: %s\n', subj_name, ME.message);
    end
end

fprintf('\n========================================\n');
fprintf('DARTEL 归一化完成!\n');
fprintf('归一化文件 (wr*.nii) 已复制到各被试 FinalOutput/\n');
fprintf('========================================\n');

fMRI_path('remove');
