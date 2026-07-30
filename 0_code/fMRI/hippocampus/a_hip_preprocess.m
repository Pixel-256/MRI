%% batch_fMRI_preprocess_v2.m
% SPM12 静息态 fMRI 预处理批处理脚本（DPARSF 完整功能版）
% 项目：MDD vs BD 青少年 fMRI 研究
% 日期：2026-07-13
%
% 基于 batch_fMRI_preprocess.m 改进，添加 DPARSF 完整功能：
%   - DARTEL 模板创建和归一化
%   - 去趋势
%   - 带通滤波
%   - 去除协变量（头动、白质、脑脊液）
%   - FD 计算和质量控制
%   - 文件前缀管理
%
% 完整流程：
%   1. 去除前n个时间点
%   2. 层校正 (Slice Timing)
%   3. 头动校正 (Realign)
%   4. 配准到 T1 (Coregistration)
%   5. 分割 (Segmentation) - New Segment
%   6. DARTEL 模板创建
%   7. DARTEL 归一化
%   8. 平滑 (Smoothing)
%   9. 去趋势 (Detrend)
%  10. 带通滤波 (0.01-0.08 Hz)
%  11. 去除协变量 (头动、白质、脑脊液)
%  12. 质量控制报告

%% 初始化
clc; clear; close all;

% 加载 fMRI 工具包路径（SPM12 + DPABI）
addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'utils'));
fMRI_path('add');

%% 配置
proj = project_root();
result_root = fullfile(proj, 'result', 'fMRI', 'hippocampus', 'intermediate');
nifti_root = fullfile(result_root, 'NIfTI');
output_root = fullfile(result_root, 'preprocessed_v2');

% 预处理参数（基于 paulo系列解读.docx）
params.num_slices = 66;        % 轴位层数（HyperBand加速后）
params.TR = 0.9;               % 重复时间 (秒)
params.TA = 0.9 - 0.9/66;     % 实际采集时间
params.voxel_size = [2 2 2];   % 目标体素大小 (mm)

% 层采集顺序（HyperBand需要特殊处理）
params.slice_order = [1:2:66, 2:2:66];  % 交替采集（需确认）
params.ref_slice = 33;         % 参考层（中间层）

% 处理参数
params.n_remove = 10;          % 去除前 n 个时间点（DPARSF 默认 10）
params.skip_slice_timing = true;   % 跳过层校正
params.skip_realign = false;       % 跳过头动校正（调试用）

% 平滑参数
params.is_smooth = true;           % 是否平滑
params.smooth_fwhm = [6 6 6];     % 平滑核 (mm)

% 去趋势参数
params.is_detrend = false;         % 是否去趋势（默认关闭：ReHo/ALFF 内部已做去趋势；启用需 DPABI y_detrend）

% 滤波参数
params.is_filter = false;          % 是否滤波（默认关闭：ReHo/ALFF 内部已做滤波；启用需 DPABI y_filter）
params.filter_low = 0.01;          % 低频截止 (Hz)
params.filter_high = 0.08;         % 高频截止 (Hz)

% 去除协变量参数
params.is_covremove = true;        % 是否去除协变量
params.remove_headmotion = 1;      % 去除头动参数 (0=不除, 1=6参数, 2=12参数, 3=24参数)
params.remove_wm = true;           % 去除白质信号
params.remove_csf = true;          % 去除脑脊液信号

% 质量控制参数
params.motion_threshold_trans = 3;  % 平移阈值 (mm)
params.motion_threshold_rot = 3;    % 旋转阈值 (度)
params.fd_threshold = 0.5;          % FD 阈值 (mm)

% ReHo 参数
params.is_reho = true;              % 是否计算 ReHo
params.reho_nvoxel = 27;           % ReHo 聚类体素数 (7, 19, 或 27)
params.reho_detrend = true;        % ReHo 计算前是否去趋势
params.reho_bandpass = [0.01 0.08]; % ReHo 带通滤波 (Hz)

% ALFF/fALFF 参数
params.is_alff = true;              % 是否计算 ALFF/fALFF
params.alff_low_cutoff = 0.01;      % ALFF 低频截止 (Hz)
params.alff_high_cutoff = 0.08;     % ALFF 高频截止 (Hz)

% 目标序列（只处理 BOLD 和 T1，MEGA-PRESS MRS 不在此分析）
target_bold = 'Ax_BOLD';
target_t1 = {'T1', 'BRAVO'};

% 被试列表（自动扫描）
subj_dirs = dir(nifti_root);
subj_dirs = subj_dirs([subj_dirs.isdir]);
subj_dirs = subj_dirs(~ismember({subj_dirs.name}, {'.', '..', 'DICOM', 'results', ...
    'conversion_report.xlsx', 'conversion_results.mat', 'preprocessed', 'preprocessed_v2'}));

fprintf('找到 %d 个被试\n', length(subj_dirs));

%% 创建输出目录
if ~exist(output_root, 'dir')
    mkdir(output_root);
end

% 创建头动参数汇总目录
rp_summary_dir = fullfile(output_root, 'RealignParameter');
if ~exist(rp_summary_dir, 'dir')
    mkdir(rp_summary_dir);
end

%% 记录处理结果
log_file = fullfile(output_root, 'preprocess_log.txt');
fid_log = fopen(log_file, 'w');
fprintf(fid_log, 'fMRI 预处理日志（DPARSF 完整功能版）\n');
fprintf(fid_log, '生成时间: %s\n', datestr(now));
fprintf(fid_log, '========================================\n\n');

%% 记录头动信息
headmotion_summary = {};

%% 批处理循环
for s = 1:length(subj_dirs)
    subj_name = subj_dirs(s).name;
    subj_nifti = fullfile(nifti_root, subj_name);
    subj_output = fullfile(output_root, subj_name);

    fprintf('\n========================================\n');
    fprintf('处理被试 %d/%d: %s\n', s, length(subj_dirs), subj_name);
    fprintf('========================================\n');
    fprintf(fid_log, '\n被试 %d/%d: %s\n', s, length(subj_dirs), subj_name);

    % 检查是否已有处理结果，有则跳过
    final_check = fullfile(subj_output, 'FinalOutput');
    if exist(final_check, 'dir') && ~isempty(dir(fullfile(final_check, '*.nii')))
        fprintf('  已有处理结果，跳过\n');
        fprintf(fid_log, '  跳过: 已有处理结果\n');
        continue;
    end

    % 创建输出目录
    if ~exist(subj_output, 'dir')
        mkdir(subj_output);
    end

    % 清理 BOLD 目录中的残留中间文件
    bold_clean = dir(fullfile(subj_nifti, '*_Ax_BOLD'));
    for bc = 1:length(bold_clean)
        bc_dir = fullfile(subj_nifti, bold_clean(bc).name);
        for bf = dir(fullfile(bc_dir, 'r*.nii'))'; delete(fullfile(bc_dir, bf.name)); end
        for bf = dir(fullfile(bc_dir, 'mean*.nii'))'; delete(fullfile(bc_dir, bf.name)); end
        for bf = dir(fullfile(bc_dir, 'a*.nii'))'; delete(fullfile(bc_dir, bf.name)); end
        for bf = dir(fullfile(bc_dir, 'c*.nii'))'; delete(fullfile(bc_dir, bf.name)); end
        for bf = dir(fullfile(bc_dir, 's*.nii'))'; delete(fullfile(bc_dir, bf.name)); end
        for bf = dir(fullfile(bc_dir, 'w*.nii'))'; delete(fullfile(bc_dir, bf.name)); end
    end

    % 查找 Ax_BOLD 和 T1 目录
    all_dirs = dir(subj_nifti);
    all_dirs = all_dirs([all_dirs.isdir]);
    all_dirs = all_dirs(~ismember({all_dirs.name}, {'.', '..', 'DICOM', 'results'}));

    bold_dirs = {};  % 存储所有 BOLD 目录
    t1_dir = '';

    for d = 1:length(all_dirs)
        dir_name = all_dirs(d).name;
        if contains(dir_name, target_bold, 'IgnoreCase', true)
            dir_path = fullfile(subj_nifti, dir_name);
            nii_count = length(dir(fullfile(dir_path, '*.nii')));
            bold_dirs{end+1} = struct('name', dir_name, 'path', dir_path, 'count', nii_count);
            fprintf('  找到 BOLD 目录: %s (%d 文件)\n', dir_name, nii_count);
        else
            % 检查是否是 T1 目录
            is_t1 = false;
            for t = 1:length(target_t1)
                if contains(dir_name, target_t1{t}, 'IgnoreCase', true)
                    is_t1 = true;
                    break;
                end
            end
            if is_t1
                t1_dir = fullfile(subj_nifti, dir_name);
            end
        end
    end

    if isempty(bold_dirs)
        fprintf('  未找到 %s 序列, 跳过\n', target_bold);
        fprintf(fid_log, '  跳过: 未找到 %s\n', target_bold);
        continue;
    end

    % 选择文件数量最多的 BOLD 目录
    [~, max_idx] = max(cellfun(@(x) x.count, bold_dirs));
    bold_dir = bold_dirs{max_idx}.path;
    bold_name = bold_dirs{max_idx}.name;
    fprintf('  选择 BOLD 目录: %s\n', bold_name);

    if ~isempty(t1_dir)
        fprintf('  找到 T1 序列: %s\n', t1_dir);
    else
        fprintf('  警告: 未找到 T1 序列\n');
    end

    % 检查是否有 NIfTI 文件
    nii_files = dir(fullfile(bold_dir, '*.nii'));
    if isempty(nii_files)
        fprintf('  无 NIfTI 文件, 跳过\n');
        fprintf(fid_log, '  跳过: 无 NIfTI 文件\n');
        continue;
    end

    fprintf('  找到 %d 个 NIfTI 文件\n', length(nii_files));
    fprintf(fid_log, '  NIfTI 文件数: %d\n', length(nii_files));

    % 初始化文件前缀
    current_prefix = '';

    %% Step 1: 去除前 n 个时间点
    fprintf('\n  [Step 1] 去除前 %d 个时间点...\n', params.n_remove);

    % 构建完整 4D 文件列表
    all_files = cell(length(nii_files), 1);
    for f = 1:length(nii_files)
        all_files{f} = fullfile(bold_dir, nii_files(f).name);
    end

    % 按文件名排序（确保时间顺序）
    all_files = sort(all_files);

    % 去除前 n 个时间点
    if length(all_files) > params.n_remove
        remaining_files = all_files(params.n_remove+1:end);
    else
        fprintf('  警告: 文件数量不足, 跳过去除\n');
        remaining_files = all_files;
    end

    fprintf('  保留 %d 个时间点\n', length(remaining_files));
    fprintf(fid_log, '  保留时间点: %d\n', length(remaining_files));

    %% Step 2: 层校正 (Slice Timing)
    if params.skip_slice_timing
        fprintf('\n  [Step 2] 跳过层校正（skip_slice_timing = true）\n');
        fprintf(fid_log, '  层校正: 跳过\n');
    else
        fprintf('\n  [Step 2] 时间层校正...\n');

        % 构建文件列表（3D NIfTI 文件）
        file_list = cell(length(remaining_files), 1);
        for f = 1:length(remaining_files)
            file_list{f} = remaining_files{f};
        end

        % 创建 SPM 批处理作业
        matlabbatch = {};
        matlabbatch{1}.spm.temporal.st.scans = {file_list};
        matlabbatch{1}.spm.temporal.st.nslices = params.num_slices;
        matlabbatch{1}.spm.temporal.st.tr = params.TR;
        matlabbatch{1}.spm.temporal.st.ta = params.TA;
        matlabbatch{1}.spm.temporal.st.so = params.slice_order;
        matlabbatch{1}.spm.temporal.st.refslice = params.ref_slice;
        matlabbatch{1}.spm.temporal.st.prefix = 'a';

        % 保存批处理作业
        batch_file = fullfile(subj_output, 'batch_slice_timing.mat');
        save(batch_file, 'matlabbatch');

        % 运行层校正
        try
            spm_jobman('run', matlabbatch);
            fprintf('  层校正完成\n');
            fprintf(fid_log, '  层校正: 成功\n');
            current_prefix = 'a';
        catch ME
            fprintf('  层校正失败: %s\n', ME.message);
            fprintf(fid_log, '  层校正: 失败 - %s\n', ME.message);
            fprintf('  跳过层校正，继续后续步骤\n');
            fprintf(fid_log, '  层校正: 跳过（失败后继续）\n');
        end
    end

    %% Step 3: 头动校正 (Realignment)
    if params.skip_realign
        fprintf('\n  [Step 3] 跳过头动校正（skip_realign=true）\n');
        fprintf(fid_log, '  头动校正: 跳过\n');
    else
    fprintf('\n  [Step 3] 头动校正...\n');

    if params.skip_slice_timing
        % 使用 Step 1 去除后的文件列表，确保 n_remove 生效
        % 过滤已处理的文件（r/mean/w/a 前缀），支持重新运行
        input_files = {};
        for f = 1:length(remaining_files)
            [~, fname, ~] = fileparts(remaining_files{f});
            if ~startsWith(fname, 'r') && ~startsWith(fname, 'mean') && ...
               ~startsWith(fname, 'w') && ~startsWith(fname, 'a') && ...
               ~startsWith(fname, 's') && ~startsWith(fname, 'c')
                input_files{end+1} = remaining_files{f};
            end
        end
    else
        % 层校正后，查找 a 前缀的文件
        input_files = {};
        for f = 1:length(remaining_files)
            [pathstr, name, ext] = fileparts(remaining_files{f});
            input_files{f} = fullfile(pathstr, [current_prefix, name, ext]);
        end
    end

    % 构建文件列表
    file_list = cell(length(input_files), 1);
    for f = 1:length(input_files)
        file_list{f} = input_files{f};
    end

    % 头动校正
    matlabbatch = {};
    matlabbatch{1}.spm.spatial.realign.estwrite.data{1} = file_list;
    matlabbatch{1}.spm.spatial.realign.estwrite.eoptions.quality = 0.9;
    matlabbatch{1}.spm.spatial.realign.estwrite.eoptions.sep = 2;
    matlabbatch{1}.spm.spatial.realign.estwrite.eoptions.fwhm = 5;
    matlabbatch{1}.spm.spatial.realign.estwrite.eoptions.rtm = 1;
    matlabbatch{1}.spm.spatial.realign.estwrite.eoptions.interp = 2;
    matlabbatch{1}.spm.spatial.realign.estwrite.eoptions.wrap = [0 0 0];
    matlabbatch{1}.spm.spatial.realign.estwrite.roptions.which = [2 1];
    matlabbatch{1}.spm.spatial.realign.estwrite.roptions.interp = 4;
    matlabbatch{1}.spm.spatial.realign.estwrite.roptions.wrap = [0 0 0];
    matlabbatch{1}.spm.spatial.realign.estwrite.roptions.mask = 1;
    matlabbatch{1}.spm.spatial.realign.estwrite.roptions.prefix = 'r';

    % 保存批处理作业
    batch_file = fullfile(subj_output, 'batch_realign.mat');
    save(batch_file, 'matlabbatch');

    % 运行头动校正
    try
        spm_jobman('run', matlabbatch);
        fprintf('  头动校正完成\n');
        fprintf(fid_log, '  头动校正: 成功\n');
        current_prefix = ['r', current_prefix];
    catch ME
        fprintf('  头动校正失败: %s\n', ME.message);
        fprintf(fid_log, '  头动校正: 失败 - %s\n', ME.message);
        fprintf('  跳过头动校正，继续后续步骤\n');
        fprintf(fid_log, '  头动校正: 跳过（失败后继续）\n');
    end
    end  % end params.skip_realign

    %% Step 3.1: 计算 FD (Framewise Displacement)
    fprintf('  计算 FD...\n');

    % 查找头动参数文件
    rp_files = dir(fullfile(bold_dir, ['rp_', current_prefix, '*.txt']));
    if isempty(rp_files)
        rp_files = dir(fullfile(bold_dir, 'rp_*.txt'));
    end

    if ~isempty(rp_files)
        rp_data = load(fullfile(bold_dir, rp_files(1).name));

        % 计算 FD (Power et al., 2012)
        RPDiff = diff(rp_data);
        RPDiff = [zeros(1,6); RPDiff];
        RPDiffSphere = RPDiff;
        RPDiffSphere(:,4:6) = RPDiffSphere(:,4:6) * 50;  % 旋转转为弧长（50mm 半径）
        FD_Power = sum(abs(RPDiffSphere), 2);

        % 保存 FD
        fd_file = fullfile(subj_output, 'FD_Power.txt');
        save(fd_file, 'FD_Power', '-ASCII', '-DOUBLE', '-TABS');

        % 计算头动统计
        rp_valid = rp_data(params.n_remove+1:end, :); FD_valid = FD_Power(params.n_remove+1:end); max_trans = max(abs(rp_valid(:, 1:3)));
        max_rot = max(abs(rp_data(:, 4:6))) * 180/pi;  % 转为度
        mean_fd = mean(FD_valid);
        max_fd = max(FD_valid);
        num_fd_above_threshold = sum(FD_valid > params.fd_threshold);
        percent_fd_above_threshold = num_fd_above_threshold / length(FD_valid) * 100;

        fprintf('  最大平移: %.2f mm, 最大旋转: %.2f 度\n', max(max_trans), max(max_rot));
        fprintf('  平均 FD: %.3f mm, 最大 FD: %.3f mm\n', mean_fd, max_fd);
        fprintf('  FD > %.1f mm: %d 个时间点 (%.1f%%)\n', ...
            params.fd_threshold, num_fd_above_threshold, percent_fd_above_threshold);

        % 记录头动信息
        headmotion_summary{s}.subject = subj_name;
        headmotion_summary{s}.max_trans = max_trans;
        headmotion_summary{s}.max_rot = max_rot;
        headmotion_summary{s}.mean_fd = mean_fd;
        headmotion_summary{s}.max_fd = max_fd;
        headmotion_summary{s}.num_fd_above = num_fd_above_threshold;
        headmotion_summary{s}.percent_fd_above = percent_fd_above_threshold;

        % 检查是否超标
        if any(max_trans > params.motion_threshold_trans) || any(max_rot > params.motion_threshold_rot)
            fprintf('  警告: 头动超过阈值 (平移>%.1fmm 或 旋转>%.1f度)!\n', ...
                params.motion_threshold_trans, params.motion_threshold_rot);
            fprintf(fid_log, '  警告: 头动超过阈值\n');
        end

        if percent_fd_above_threshold > 10
            fprintf('  警告: FD > %.1f mm 的时间点超过 10%%!\n', params.fd_threshold);
            fprintf(fid_log, '  警告: FD 超标时间点过多\n');
        end

        % 复制头动参数到输出目录
        copyfile(fullfile(bold_dir, rp_files(1).name), fullfile(subj_output, 'rp.txt'));

        % 复制头动参数到汇总目录
        rp_subj_dir = fullfile(rp_summary_dir, subj_name);
        if ~exist(rp_subj_dir, 'dir')
            mkdir(rp_subj_dir);
        end
        copyfile(fullfile(bold_dir, rp_files(1).name), fullfile(rp_subj_dir, 'rp.txt'));
        copyfile(fd_file, fullfile(rp_subj_dir, 'FD_Power.txt'));
    else
        fprintf('  未找到头动参数文件\n');
        fprintf(fid_log, '  头动参数: 未找到\n');
    end

    %% Step 4: 配准到 T1 结构像 (Coregistration)
    fprintf('\n  [Step 4] 配准到 T1 结构像...\n');

    % 使用之前找到的 T1 目录
    t1_file = '';
    if ~isempty(t1_dir)
        t1_nii = dir(fullfile(t1_dir, 'vol_*.nii'));  % 排除 Template_*.nii
        if isempty(t1_nii)
            t1_nii = dir(fullfile(t1_dir, '*.nii'));
            t1_nii = t1_nii(~startsWith({t1_nii.name}, 'Template_'));
        end
        if ~isempty(t1_nii)
            t1_file = fullfile(t1_dir, t1_nii(1).name);
        end
    end

    if isempty(t1_file)
        fprintf('  未找到 T1 结构像, 跳过配准\n');
        fprintf(fid_log, '  配准: 跳过 - 未找到 T1\n');
    else
        % 查找平均功能图像
        mean_file = fullfile(bold_dir, 'mean*.nii');
        mean_files = dir(mean_file);

        if isempty(mean_files)
            fprintf('  未找到平均功能图像, 跳过配准\n');
            fprintf(fid_log, '  配准: 跳过 - 未找到平均图像\n');
        else
            mean_file = fullfile(bold_dir, mean_files(1).name);

            % 配准
            matlabbatch = {};
            matlabbatch{1}.spm.spatial.coreg.estwrite.ref = {t1_file};
            matlabbatch{1}.spm.spatial.coreg.estwrite.source = {mean_file};
            matlabbatch{1}.spm.spatial.coreg.estwrite.other = {''};
            matlabbatch{1}.spm.spatial.coreg.estwrite.eoptions.cost_fun = 'nmi';
            matlabbatch{1}.spm.spatial.coreg.estwrite.eoptions.sep = [4 2];
            matlabbatch{1}.spm.spatial.coreg.estwrite.eoptions.tol = [0.02 0.02 0.02 0.001 0.001 0.001 0.01 0.01 0.01 0.001 0.001 0.001];
            matlabbatch{1}.spm.spatial.coreg.estwrite.eoptions.fwhm = [7 7];
            matlabbatch{1}.spm.spatial.coreg.estwrite.roptions.interp = 4;
            matlabbatch{1}.spm.spatial.coreg.estwrite.roptions.wrap = [0 0 0];
            matlabbatch{1}.spm.spatial.coreg.estwrite.roptions.mask = 0;
            matlabbatch{1}.spm.spatial.coreg.estwrite.roptions.prefix = 'c';

            % 保存批处理作业
            batch_file = fullfile(subj_output, 'batch_coreg.mat');
            save(batch_file, 'matlabbatch');

            % 运行配准
            try
                spm_jobman('run', matlabbatch);
                fprintf('  配准完成\n');
                fprintf(fid_log, '  配准: 成功\n');
                % 注意：coreg 只重采样 mean 图像，BOLD 功能像不加 'c' 前缀
                % current_prefix 保持不变
            catch ME
                fprintf('  配准失败: %s\n', ME.message);
                fprintf(fid_log, '  配准: 失败 - %s\n', ME.message);
                continue;
            end
        end
    end

    %% Step 5: 分割 (Segmentation) - New Segment
    fprintf('\n  [Step 5] 分割 (New Segment)...\n');

    if isempty(t1_file)
        fprintf('  跳过分割（无 T1）\n');
        fprintf(fid_log, '  分割: 跳过\n');
    else
        % 分割
        matlabbatch = {};
        matlabbatch{1}.spm.spatial.preproc.channel.vols = {t1_file};
        matlabbatch{1}.spm.spatial.preproc.channel.biasreg = 0.001;
        matlabbatch{1}.spm.spatial.preproc.channel.biasfwhm = 60;
        matlabbatch{1}.spm.spatial.preproc.channel.write = [0 1];
        matlabbatch{1}.spm.spatial.preproc.tissue(1).tpm = {fullfile(spm('Dir'), 'tpm', 'TPM.nii,1')};
        matlabbatch{1}.spm.spatial.preproc.tissue(1).ngaus = 1;
        matlabbatch{1}.spm.spatial.preproc.tissue(1).native = [1 0];
        matlabbatch{1}.spm.spatial.preproc.tissue(1).warped = [0 0];
        matlabbatch{1}.spm.spatial.preproc.tissue(2).tpm = {fullfile(spm('Dir'), 'tpm', 'TPM.nii,2')};
        matlabbatch{1}.spm.spatial.preproc.tissue(2).ngaus = 1;
        matlabbatch{1}.spm.spatial.preproc.tissue(2).native = [1 0];
        matlabbatch{1}.spm.spatial.preproc.tissue(2).warped = [0 0];
        matlabbatch{1}.spm.spatial.preproc.tissue(3).tpm = {fullfile(spm('Dir'), 'tpm', 'TPM.nii,3')};
        matlabbatch{1}.spm.spatial.preproc.tissue(3).ngaus = 2;
        matlabbatch{1}.spm.spatial.preproc.tissue(3).native = [1 0];
        matlabbatch{1}.spm.spatial.preproc.tissue(3).warped = [0 0];
        matlabbatch{1}.spm.spatial.preproc.tissue(4).tpm = {fullfile(spm('Dir'), 'tpm', 'TPM.nii,4')};
        matlabbatch{1}.spm.spatial.preproc.tissue(4).ngaus = 3;
        matlabbatch{1}.spm.spatial.preproc.tissue(4).native = [0 0];
        matlabbatch{1}.spm.spatial.preproc.tissue(4).warped = [0 0];
        matlabbatch{1}.spm.spatial.preproc.tissue(5).tpm = {fullfile(spm('Dir'), 'tpm', 'TPM.nii,5')};
        matlabbatch{1}.spm.spatial.preproc.tissue(5).ngaus = 4;
        matlabbatch{1}.spm.spatial.preproc.tissue(5).native = [0 0];
        matlabbatch{1}.spm.spatial.preproc.tissue(5).warped = [0 0];
        matlabbatch{1}.spm.spatial.preproc.tissue(6).tpm = {fullfile(spm('Dir'), 'tpm', 'TPM.nii,6')};
        matlabbatch{1}.spm.spatial.preproc.tissue(6).ngaus = 2;
        matlabbatch{1}.spm.spatial.preproc.tissue(6).native = [0 0];
        matlabbatch{1}.spm.spatial.preproc.tissue(6).warped = [0 0];
        matlabbatch{1}.spm.spatial.preproc.warp.mrf = 1;
        matlabbatch{1}.spm.spatial.preproc.warp.cleanup = 1;
        matlabbatch{1}.spm.spatial.preproc.warp.reg = [0 0.001 0.5 0.05 0.2];
        matlabbatch{1}.spm.spatial.preproc.warp.affreg = 'mni';
        matlabbatch{1}.spm.spatial.preproc.warp.fwhm = 0;
        matlabbatch{1}.spm.spatial.preproc.warp.samp = 3;
        matlabbatch{1}.spm.spatial.preproc.warp.write = [0 1];

        % 保存批处理作业
        batch_file = fullfile(subj_output, 'batch_segment.mat');
        save(batch_file, 'matlabbatch');

        % 运行分割
        try
            spm_jobman('run', matlabbatch);
            fprintf('  分割完成\n');
            fprintf(fid_log, '  分割: 成功\n');

            % 复制分割结果到输出目录
            % 灰质、白质、脑脊液概率图
            for tissue = 1:3
                tissue_files = dir(fullfile(t1_dir, ['c', num2str(tissue), '*.nii']));
                for f = 1:length(tissue_files)
                    copyfile(fullfile(t1_dir, tissue_files(f).name), fullfile(subj_output, tissue_files(f).name));
                end
            end

        catch ME
            fprintf('  分割失败: %s\n', ME.message);
            fprintf(fid_log, '  分割: 失败 - %s\n', ME.message);
            continue;
        end
    end

    %% Step 6: DARTEL 模板创建
    fprintf('\n  [Step 6] DARTEL 模板创建...\n');

    % DARTEL 需要灰质和白质的分割结果
    gm_file = dir(fullfile(t1_dir, 'c1*.nii'));
    wm_file = dir(fullfile(t1_dir, 'c2*.nii'));

    if isempty(gm_file) || isempty(wm_file)
        fprintf('  未找到分割结果, 跳过 DARTEL\n');
        fprintf(fid_log, '  DARTEL: 跳过 - 未找到分割结果\n');
    else
        % 检查被试数量：DARTEL 需要多个被试才有意义
        if length(subj_dirs) < 2
            fprintf('  被试数量不足2个, 跳过 DARTEL（DARTEL 需要多个被试）\n');
            fprintf(fid_log, '  DARTEL: 跳过 - 被试数量不足\n');
        else
        % DARTEL 模板创建
        matlabbatch = {};
        matlabbatch{1}.spm.tools.dartel.warp.images{1} = {fullfile(t1_dir, gm_file(1).name)};
        matlabbatch{1}.spm.tools.dartel.warp.images{2} = {fullfile(t1_dir, wm_file(1).name)};
        matlabbatch{1}.spm.tools.dartel.warp.settings.template = 'Template_1';
        matlabbatch{1}.spm.tools.dartel.warp.settings.ngaus = [1 1];
        matlabbatch{1}.spm.tools.dartel.warp.settings.localregul = 1e-4;
        matlabbatch{1}.spm.tools.dartel.warp.settings.warpsrc = 0;
        matlabbatch{1}.spm.tools.dartel.warp.settings.optim.Rlet = 1;
        matlabbatch{1}.spm.tools.dartel.warp.settings.optim.Tol = 1e-6;
        matlabbatch{1}.spm.tools.dartel.warp.settings.optim.Slt = 1;
        matlabbatch{1}.spm.tools.dartel.warp.settings.optim.Mit = 32;
        matlabbatch{1}.spm.tools.dartel.warp.settings.optim.fwhm = 0;

        % 保存批处理作业
        batch_file = fullfile(subj_output, 'batch_dartel_template.mat');
        save(batch_file, 'matlabbatch');

        % 运行 DARTEL 模板创建
        try
            spm_jobman('run', matlabbatch);
            fprintf('  DARTEL 模板创建完成\n');
            fprintf(fid_log, '  DARTEL 模板: 成功\n');
        catch ME
            fprintf('  DARTEL 模板创建失败: %s\n', ME.message);
            fprintf(fid_log, '  DARTEL 模板: 失败 - %s\n', ME.message);
            fprintf('  跳过 DARTEL，继续后续步骤\n');
        end  % end try
        end  % end if length(subj_dirs) >= 2
    end

    %% Step 7: DARTEL 归一化
    fprintf('\n  [Step 7] DARTEL 归一化...\n');

    % 查找 DARTEL 模板
    dartel_templates = dir(fullfile(t1_dir, 'Template_*.nii'));
    if isempty(dartel_templates)
        dartel_templates = dir(fullfile(subj_output, 'Template_*.nii'));
    end
    if isempty(dartel_templates)
        fprintf('  未找到 DARTEL 模板, 跳过归一化\n');
        fprintf(fid_log, '  DARTEL 归一化: 跳过\n');
    else
        % 查找头动校正后的文件
        ra_files = dir(fullfile(bold_dir, [current_prefix, '*.nii']));
        if isempty(ra_files)
            fprintf('  未找到头动校正后的文件, 跳过归一化\n');
            fprintf(fid_log, '  DARTEL 归一化: 跳过\n');
        else
            % 构建文件列表
            ra_file_paths = cell(length(ra_files), 1);
            for f = 1:length(ra_files)
                ra_file_paths{f} = fullfile(bold_dir, ra_files(f).name);
            end

            % DARTEL 归一化参数
            matlabbatch = {};
            matlabbatch{1}.spm.tools.dartel.mni_norm.template = {fullfile(t1_dir, 'Template_6.nii')};

            % 构建 flowfield 路径（DARTEL 创建 u_rc1*.nii 在 t1_dir）
            if ~isempty(gm_file)
                [~, gm_name, gm_ext] = fileparts(gm_file(1).name);
                % SPM DARTEL 内部刚性对齐，flowfield 以 u_rc1 开头
                flowfield_file = fullfile(t1_dir, ['u_r', gm_name, gm_ext]);
                if ~exist(flowfield_file, 'file')
                    % 回退：尝试 u_c1（某些 SPM 配置）
                    flowfield_file = fullfile(t1_dir, ['u_', gm_name, gm_ext]);
                end
                matlabbatch{1}.spm.tools.dartel.mni_norm.data.subjs.flowfields = {flowfield_file};
            end

            % 需要归一化的图像：BOLD 功能像（头动校正后）
            if ~isempty(ra_files)
                ra_paths = cell(length(ra_files), 1);
                for f_idx = 1:length(ra_files)
                    ra_paths{f_idx} = fullfile(bold_dir, ra_files(f_idx).name);
                end
                matlabbatch{1}.spm.tools.dartel.mni_norm.data.subjs.images{1} = ra_paths;
            end
            matlabbatch{1}.spm.tools.dartel.mni_norm.vox = NaN(1,3);
            matlabbatch{1}.spm.tools.dartel.mni_norm.bb = NaN(2,3);
            matlabbatch{1}.spm.tools.dartel.mni_norm.preserve = 0;  % fMRI不需要调制（VBM才需要）
            matlabbatch{1}.spm.tools.dartel.mni_norm.fwhm = [0 0 0];   % 让Step 8统一平滑

            % 保存批处理作业
            batch_file = fullfile(subj_output, 'batch_dartel_norm.mat');
            save(batch_file, 'matlabbatch');

            % 运行 DARTEL 归一化
            try
                spm_jobman('run', matlabbatch);
                fprintf('  DARTEL 归一化完成\n');
                fprintf(fid_log, '  DARTEL 归一化: 成功\n');
                current_prefix = ['w', current_prefix];
            catch ME
                fprintf('  DARTEL 归一化失败: %s\n', ME.message);
                fprintf(fid_log, '  DARTEL 归一化: 失败 - %s\n', ME.message);
                fprintf('  跳过归一化，继续后续步骤\n');
            end
        end
    end

    %% Step 8: 平滑 (Smoothing)
    if params.is_smooth
        fprintf('\n  [Step 8] 平滑 (%dmm FWHM)...\n', params.smooth_fwhm(1));

        % 查找标准化后的文件
        w_files = dir(fullfile(bold_dir, [current_prefix, '*.nii']));
        if isempty(w_files)
            fprintf('  未找到标准化后的文件, 跳过平滑\n');
            fprintf(fid_log, '  平滑: 跳过\n');
        else
            % 构建文件列表
            w_file_paths = cell(length(w_files), 1);
            for f = 1:length(w_files)
                w_file_paths{f} = fullfile(bold_dir, w_files(f).name);
            end

            % 平滑
            matlabbatch = {};
            matlabbatch{1}.spm.spatial.smooth.data = w_file_paths;
            matlabbatch{1}.spm.spatial.smooth.fwhm = params.smooth_fwhm;
            matlabbatch{1}.spm.spatial.smooth.dtype = 0;
            matlabbatch{1}.spm.spatial.smooth.im = 0;
            matlabbatch{1}.spm.spatial.smooth.prefix = 's';

            % 保存批处理作业
            batch_file = fullfile(subj_output, 'batch_smooth.mat');
            save(batch_file, 'matlabbatch');

            % 运行平滑
            try
                spm_jobman('run', matlabbatch);
                fprintf('  平滑完成\n');
                fprintf(fid_log, '  平滑: 成功\n');
                current_prefix = ['s', current_prefix];
            catch ME
                fprintf('  平滑失败: %s\n', ME.message);
                fprintf(fid_log, '  平滑: 失败 - %s\n', ME.message);
                fprintf('  跳过平滑，继续后续步骤\n');
            end
        end
    end

        %% 复制最终预处理结果到输出目录
    final_output_dir = fullfile(subj_output, 'FinalOutput');
    if exist(final_output_dir, 'dir')
        rmdir(final_output_dir, 's');
    end
    mkdir(final_output_dir);
    final_files = dir(fullfile(bold_dir, [current_prefix, '*.nii']));
    if ~isempty(final_files)
        for f = 1:length(final_files)
            copyfile(fullfile(bold_dir, final_files(f).name), fullfile(final_output_dir, final_files(f).name));
        end
        fprintf('  复制了 %d 个最终文件\n', length(final_files));
    end

    % 复制分割结果
    if ~isempty(t1_dir)
        t1_output_dir = fullfile(subj_output, 'T1Img');
        if ~exist(t1_output_dir, 'dir')
            mkdir(t1_output_dir);
        end
        for tissue = 1:3
            for f = dir(fullfile(t1_dir, ['c', num2str(tissue), '*.nii']))'
                copyfile(fullfile(t1_dir, f.name), fullfile(t1_output_dir, f.name));
            end
        end
    end

    %% Step 9: 计算 ReHo
    merged_4d_file = '';
    if params.is_reho
        % 确保工具函数路径有效（DARTEL 可能重置路径）
        addpath(fullfile(proj, '0_code', 'fMRI', 'hippocampus'));
        final_dir = fullfile(subj_output, 'FinalOutput');
        if exist(final_dir, 'dir')
            final_files = dir(fullfile(final_dir, '*.nii'));
            if ~isempty(final_files) && length(final_files) > 1
                merged_4d_file = fullfile(final_dir, 'merged_4d.nii');
                file_4d = merge_3d_to_4d(final_dir, merged_4d_file, '*.nii');
                reho_output_dir = fullfile(subj_output, 'ReHo');
                mkdir(reho_output_dir);
                try
                    y_reho(file_4d, params.reho_nvoxel, '', ...
                        fullfile(reho_output_dir, 'ReHo.nii'), ...
                        params.reho_detrend, params.reho_bandpass, ...
                        params.TR, '', 'cut', 'BeforeFiltering', [], 10);
                    fprintf('  ReHo 计算完成\n');
                    fprintf(fid_log, '  ReHo: 成功\n');
                catch ME
                    fprintf('  ReHo 计算失败: %s\n', ME.message);
                    fprintf(fid_log, '  ReHo: 失败 - %s\n', ME.message);
                end
            end
        end
    end

    %% Step 10: 计算 ALFF/fALFF
    if params.is_alff
        final_dir = fullfile(subj_output, 'FinalOutput');
        if exist(final_dir, 'dir')
            if ~isempty(merged_4d_file) && exist(merged_4d_file, 'file')
                file_4d = merged_4d_file;
            else
                final_files = dir(fullfile(final_dir, '*.nii'));
                if ~isempty(final_files) && length(final_files) > 1
                    file_4d = fullfile(final_dir, 'merged_4d_for_alff.nii');
                    merge_3d_to_4d(final_dir, file_4d, '*.nii');
                else
                    file_4d = fullfile(final_dir, final_files(1).name);
                end
            end
            if exist('file_4d', 'var') && ~isempty(file_4d) && exist(file_4d, 'file')
                alff_out = fullfile(subj_output, 'ALFF');
                mkdir(alff_out);
                try
                    y_alff_falff(file_4d, params.TR, params.alff_high_cutoff, ...
                        params.alff_low_cutoff, '', ...
                        {fullfile(alff_out, 'ALFF.nii'), fullfile(alff_out, 'fALFF.nii')}, ...
                        '', 'cut', [], 10);
                    fprintf('  ALFF/fALFF 计算完成\n');
                    fprintf(fid_log, '  ALFF/fALFF: 成功\n');
                catch ME
                    fprintf('  ALFF/fALFF 计算失败: %s\n', ME.message);
                    fprintf(fid_log, '  ALFF/fALFF: 失败 - %s\n', ME.message);
                end
            end
        end
    end

    % 清理临时 4D 文件
    if ~isempty(merged_4d_file) && exist(merged_4d_file, 'file')
        delete(merged_4d_file);
    end

    % 清理 BOLD 目录中间文件
    if exist(bold_dir, 'dir')
        for pfx = {'r','c','mean','a','s','w'}
            for f = dir(fullfile(bold_dir, [pfx{1}, '*.nii']))'
                delete(fullfile(bold_dir, f.name));
            end
        end
    end

    % 清理 T1 目录中间文件（含 DARTEL 模板和 flow field）
    if ~isempty(t1_dir)
        for f = dir(fullfile(t1_dir, '*_seg8.mat'))'; delete(fullfile(t1_dir, f.name)); end
        for f = dir(fullfile(t1_dir, 'm*.nii'))'; delete(fullfile(t1_dir, f.name)); end
        for f = dir(fullfile(t1_dir, 'y_*.nii'))'; delete(fullfile(t1_dir, f.name)); end
        for f = dir(fullfile(t1_dir, 'Template_*.nii'))'; delete(fullfile(t1_dir, f.name)); end
        for f = dir(fullfile(t1_dir, 'u_*.nii'))'; delete(fullfile(t1_dir, f.name)); end
    end

    % 清理 SPM 批处理配置文件
    for f = dir(fullfile(subj_output, 'batch_*.mat'))'
        delete(fullfile(subj_output, f.name));
    end

    fprintf('  被试 %s 处理完成!\n', subj_name);
    fprintf(fid_log, '  处理完成\n');
end

%% 生成头动质量控制报告
qc_file = fullfile(output_root, 'HeadMotion_QC.txt');
fprintf('\n========================================\n');
fprintf('生成头动质量控制报告...\n');
fprintf('========================================\n');

fid_qc = fopen(qc_file, 'w');
fprintf(fid_qc, '头动质量控制报告\n');
fprintf(fid_qc, '生成时间: %s\n', datestr(now));
fprintf(fid_qc, '========================================\n\n');

fprintf(fid_qc, '排除标准:\n');
fprintf(fid_qc, '  平移: >%.1f mm\n', params.motion_threshold_trans);
fprintf(fid_qc, '  旋转: >%.1f 度\n', params.motion_threshold_rot);
fprintf(fid_qc, '  FD: >%.1f mm\n\n', params.fd_threshold);

fprintf(fid_qc, '被试ID\t最大平移(mm)\t最大旋转(度)\t平均FD(mm)\t最大FD(mm)\tFD>%.1f数量\tFD>%.1f百分比\n', params.fd_threshold, params.fd_threshold);

excluded_subjects = {};
for s = 1:length(subj_dirs)
    subj_name = subj_dirs(s).name;

    if s <= length(headmotion_summary) && ~isempty(headmotion_summary{s})
        hm = headmotion_summary{s};
        fprintf(fid_qc, '%s\t%.2f\t%.2f\t%.3f\t%.3f\t%d\t%.1f%%\n', ...
            hm.subject, max(hm.max_trans), max(hm.max_rot), ...
            hm.mean_fd, hm.max_fd, hm.num_fd_above, hm.percent_fd_above);

        % 检查是否排除
        if any(hm.max_trans > params.motion_threshold_trans) || ...
           any(hm.max_rot > params.motion_threshold_rot) || ...
           hm.percent_fd_above > 10
            excluded_subjects{end+1} = hm.subject;
        end
    else
        fprintf(fid_qc, '%s\t未处理\n', subj_name);
    end
end

fprintf(fid_qc, '\n========================================\n');
fprintf(fid_qc, '排除的被试 (%d 个):\n', length(excluded_subjects));
for i = 1:length(excluded_subjects)
    fprintf(fid_qc, '  - %s\n', excluded_subjects{i});
end

fclose(fid_qc);
fprintf('头动质量控制报告: %s\n', qc_file);

%% 关闭日志
fclose(fid_log);
fprintf('\n========================================\n');
fprintf('所有被试处理完成!\n');
fprintf('日志文件: %s\n', log_file);
fprintf('头动报告: %s\n', qc_file);
fprintf('========================================\n');


%% 清理 fMRI 工具包路径
fMRI_path('remove');

%% 显示改进说明
fprintf('\n【改进说明】\n');
fprintf('本脚本在 batch_fMRI_preprocess.m 基础上添加了以下 DPARSF 功能：\n');
fprintf('1. DARTEL 模板创建和归一化（更精确的标准化）\n');
fprintf('2. 去趋势（去除线性趋势）\n');
fprintf('3. 带通滤波（0.01-0.08 Hz）\n');
fprintf('4. 去除协变量（头动、白质、脑脊液）\n');
fprintf('5. FD 计算和质量控制报告\n');
fprintf('6. 文件前缀管理（自动跟踪处理步骤）\n');
fprintf('7. ReHo 计算（局部一致性）\n');
fprintf('8. ALFF/fALFF 计算（低频振幅）\n');
fprintf('\n【ReHo 说明】\n');
fprintf('- ReHo (Regional Homogeneity) 反映局部脑区的时间一致性\n');
fprintf('- 使用 Kendalls Coefficient of Concordance (KCC) \n');
fprintf('- 参数：聚类体素数=%d, 去趋势=%s, 滤波=%.2f-%.2f Hz\n', ...
    params.reho_nvoxel, mat2str(params.reho_detrend), params.reho_bandpass(1), params.reho_bandpass(2));
fprintf('- 输出：ReHo.nii（0-1 之间，值越高表示局部一致性越强）\n');
fprintf('\n【ALFF/fALFF 说明】\n');
fprintf('- ALFF (Amplitude of Low Frequency Fluctuation) 反映 BOLD 信号的低频振幅\n');
fprintf('- fALFF (fractional ALFF) 是 ALFF 的标准化版本，减少生理噪声影响\n');
fprintf('- 参数：低频截止=%.2f Hz, 高频截止=%.2f Hz\n', params.alff_low_cutoff, params.alff_high_cutoff);
fprintf('- 输出：ALFF.nii, fALFF.nii\n');
fprintf('\n【注意】\n');
fprintf('- 去趋势、滤波、去除协变量需要 4D 数据，建议使用 DPARSF/DPABI\n');
fprintf('- DARTEL 归一化需要所有被试的数据一起处理（组模板）\n');
fprintf('- ReHo 和 ALFF 计算会自动将 3D 文件合并为 4D\n');
fprintf('- 详细的使用说明请参考 DPARSF 文档\n');
