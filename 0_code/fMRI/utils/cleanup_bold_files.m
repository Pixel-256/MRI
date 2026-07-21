%% cleanup_bold_files.m
% 清理 BOLD 目录中的预处理文件
% 只保留原始的 600 个时间点文件
% 日期：2026-07-14

%% 参数设置
clc; clear; close all;

% NIfTI 数据根目录
proj = project_root();
result_root = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc');
nifti_root = fullfile(result_root, 'NIfTI');

% 目标被试
target_subject = 'Cheng_Qin_Ting_P4304019_29211';
target_bold_dir = '005_Ax_BOLD';

% 预处理文件前缀
prefixes_to_delete = {'a', 'r', 'ra', 'wra', 'wr', 'w', 'cra', 'cr', 'c'};

%% 清理文件
bold_dir = fullfile(nifti_root, target_subject, target_bold_dir);

if ~exist(bold_dir, 'dir')
    error('目录不存在: %s', bold_dir);
end

fprintf('清理目录: %s\n', bold_dir);

% 获取所有文件
all_files = dir(fullfile(bold_dir, '*.nii'));
fprintf('当前文件数量: %d\n', length(all_files));

% 分类文件
original_files = {};
processed_files = {};

for f = 1:length(all_files)
    fname = all_files(f).name;

    % 检查是否是预处理文件
    is_processed = false;
    for p = 1:length(prefixes_to_delete)
        if startsWith(fname, prefixes_to_delete{p})
            is_processed = true;
            break;
        end
    end

    if is_processed
        processed_files{end+1} = fname;
    else
        original_files{end+1} = fname;
    end
end

fprintf('原始文件数: %d\n', length(original_files));
fprintf('预处理文件数: %d\n', length(processed_files));

% 删除预处理文件
if ~isempty(processed_files)
    fprintf('\n删除 %d 个预处理文件...\n', length(processed_files));

    for f = 1:length(processed_files)
        file_path = fullfile(bold_dir, processed_files{f});
        delete(file_path);

        if mod(f, 100) == 0 || f == length(processed_files)
            fprintf('  已删除 %d/%d\n', f, length(processed_files));
        end
    end

    fprintf('清理完成!\n');
else
    fprintf('无需清理\n');
end

% 验证清理结果
final_files = dir(fullfile(bold_dir, '*.nii'));
fprintf('\n清理后文件数量: %d\n', length(final_files));

% 显示原始文件列表
fprintf('\n原始文件列表（前 10 个）:\n');
for f = 1:min(10, length(final_files))
    fprintf('  %s\n', final_files(f).name);
end

fprintf('\n清理完成!\n');
