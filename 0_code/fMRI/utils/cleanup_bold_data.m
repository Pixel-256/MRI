%% cleanup_bold_data.m
% 清理 BOLD 数据目录中的预处理文件
% 只保留原始的 600 个时间点文件
% 项目：MDD vs BD 青少年 fMRI 研究
% 日期：2026-07-13

%% 参数设置
clc; clear; close all;

% NIfTI 数据根目录
proj = project_root();
result_root = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc');
nifti_root = fullfile(result_root, 'NIfTI');

% 目标 BOLD 文件数量
target_bold_count = 600;

% 需要清理的被试（文件数量异常）
subjects_to_clean = {
    'Cheng_Qin_Ting_P4304019_29211'
    'Duan_Xiao_Ya_P4345088_31152'
};

%% 批处理清理
for s = 1:length(subjects_to_clean)
    subj_name = subjects_to_clean{s};
    subj_dir = fullfile(nifti_root, subj_name);

    fprintf('\n========================================\n');
    fprintf('清理被试 %d/%d: %s\n', s, length(subjects_to_clean), subj_name);
    fprintf('========================================\n');

    % 查找 Ax_BOLD 目录
    all_dirs = dir(subj_dir);
    all_dirs = all_dirs([all_dirs.isdir]);
    all_dirs = all_dirs(~ismember({all_dirs.name}, {'.', '..'}));

    bold_dirs = {};
    for d = 1:length(all_dirs)
        dir_name = all_dirs(d).name;
        if contains(dir_name, 'Ax_BOLD', 'IgnoreCase', true)
            bold_dirs{end+1} = fullfile(subj_dir, dir_name);
        end
    end

    if isempty(bold_dirs)
        fprintf('  未找到 Ax_BOLD 目录, 跳过\n');
        continue;
    end

    % 处理每个 BOLD 目录
    for b = 1:length(bold_dirs)
        bold_dir = bold_dirs{b};
        fprintf('\n--- 处理目录: %s ---\n', bold_dir);

        % 获取所有 NIfTI 文件
        nii_files = dir(fullfile(bold_dir, '*.nii'));
        fprintf('  当前文件数: %d\n', length(nii_files));

        if length(nii_files) <= target_bold_count
            fprintf('  文件数正常, 跳过\n');
            continue;
        end

        % 分类文件：原始文件 vs 预处理文件
        original_files = {};
        processed_files = {};

        for f = 1:length(nii_files)
            fname = nii_files(f).name;

            % 检查是否是预处理文件（以特定前缀开头）
            if startsWith(fname, 'rr') || ...      % 头动校正+层校正
               startsWith(fname, 'a') || ...       % 层校正
               startsWith(fname, 'ra') || ...      % 头动校正
               startsWith(fname, 'wa') || ...      % 标准化
               startsWith(fname, 'sw') || ...      % 平滑
               startsWith(fname, 'mean') || ...    % 平均图像
               startsWith(fname, 'c') || ...       % 配准
               startsWith(fname, 'y_') || ...      % 变形场
               startsWith(fname, 'rp_') || ...     % 头动参数
               contains(fname, '_mask') || ...     % 掩膜
               contains(fname, '_seg')             % 分割
                processed_files{end+1} = fname;
            else
                original_files{end+1} = fname;
            end
        end

        fprintf('  原始文件数: %d\n', length(original_files));
        fprintf('  预处理文件数: %d\n', length(processed_files));

        % 如果预处理文件过多，删除它们
        if ~isempty(processed_files)
            fprintf('  删除 %d 个预处理文件...\n', length(processed_files));

            for f = 1:length(processed_files)
                file_path = fullfile(bold_dir, processed_files{f});
                try
                    delete(file_path);
                    if mod(f, 100) == 0
                        fprintf('    已删除 %d/%d\n', f, length(processed_files));
                    end
                catch ME
                    fprintf('    删除失败: %s - %s\n', processed_files{f}, ME.message);
                end
            end

            fprintf('  清理完成! 剩余文件数: %d\n', length(original_files));
        else
            fprintf('  无需清理\n');
        end

        % 检查原始文件数量
        if length(original_files) > target_bold_count
            fprintf('  警告: 原始文件数 (%d) 超过目标 (%d)\n', ...
                length(original_files), target_bold_count);
            fprintf('  可能包含多个序列, 请手动检查\n');
        end
    end
end

%% 显示清理后的统计信息
fprintf('\n\n========================================\n');
fprintf('清理后统计\n');
fprintf('========================================\n');

subj_dirs = dir(nifti_root);
subj_dirs = subj_dirs([subj_dirs.isdir]);
subj_dirs = subj_dirs(~ismember({subj_dirs.name}, {'.', '..'}));

for s = 1:length(subj_dirs)
    subj_name = subj_dirs(s).name;
    subj_dir = fullfile(nifti_root, subj_name);

    % 查找 Ax_BOLD 目录
    all_dirs = dir(subj_dir);
    all_dirs = all_dirs([all_dirs.isdir]);
    all_dirs = all_dirs(~ismember({all_dirs.name}, {'.', '..'}));

    bold_dirs = {};
    for d = 1:length(all_dirs)
        dir_name = all_dirs(d).name;
        if contains(dir_name, 'Ax_BOLD', 'IgnoreCase', true)
            bold_dirs{end+1} = fullfile(subj_dir, dir_name);
        end
    end

    if ~isempty(bold_dirs)
        % 选择文件最多的 BOLD 目录
        max_count = 0;
        max_dir = '';
        for b = 1:length(bold_dirs)
            nii_count = length(dir(fullfile(bold_dirs{b}, '*.nii')));
            if nii_count > max_count
                max_count = nii_count;
                max_dir = bold_dirs{b};
            end
        end

        % 检查是否有 T1
        has_t1 = false;
        for d = 1:length(all_dirs)
            dir_name = all_dirs(d).name;
            if contains(dir_name, 'T1', 'IgnoreCase', true) || ...
               contains(dir_name, 'BRAVO', 'IgnoreCase', true)
                has_t1 = true;
                break;
            end
        end

        if has_t1
            t1_str = '有';
        else
            t1_str = '无';
        end
        fprintf('%s: T1=%s, BOLD=%d 文件\n', subj_name, t1_str, max_count);
    end
end

fprintf('\n清理完成!\n');
fprintf('注意: 请检查清理后的数据，确保保留了正确的 600 个时间点\n');
