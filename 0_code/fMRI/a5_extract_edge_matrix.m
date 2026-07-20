%% extract_edge_matrix.m
% 从 y_SCA 输出的 ROI 时间序列提取种子间连接矩阵 → .edge 文件
% 供 BrainNet Viewer 球棍图使用

addpath(fullfile(fileparts(mfilename('fullpath')), 'utils'));
fMRI_path('add');

result_root = 'D:\MRI\result\fMRI\intermediate\preproc';
fc_root = fullfile(result_root, 'FC_Analysis');
edge_dir = fullfile(fc_root, 'EdgeFiles');
if ~exist(edge_dir, 'dir'); mkdir(edge_dir); end

seeds = {'DLPFC_L','DLPFC_R','rACC','sgACC','Thalamus_L','Thalamus_R',...
         'Amygdala_L','Amygdala_R','Insula_L','Insula_R',...
         'Hippocampus_L','Hippocampus_R','mPFC','OFC_L','OFC_R',...
         'Precuneus','Auditory_L','Auditory_R','Caudate_L','Caudate_R',...
         'PCC','NAcc_L'};
n_seeds = length(seeds);

subjects = {
    'Huang_Ji_P4312926_29631'
    'Qian_Jin_Hao_P4354519_31578'
    'Xiong_Yi_Qi_P4355644_31630'
    'Zhang_Yan_P4314215_29685'
};

group_map = containers.Map();
group_map('Huang_Ji_P4312926_29631') = 'MDD';
group_map('Qian_Jin_Hao_P4354519_31578') = 'MDD';
group_map('Xiong_Yi_Qi_P4355644_31630') = 'BD';
group_map('Zhang_Yan_P4314215_29685') = 'BD';

fprintf('提取种子间连接矩阵...\n\n');

for s = 1:length(subjects)
    subj = subjects{s};
    grp = group_map(subj);

    % 读取所有种子点的时间序列
    ts = [];  % [n_timepoints, n_seeds]
    valid = true;
    for si = 1:n_seeds
        roi_file = fullfile(fc_root, subj, ['ROI_FC_' seeds{si} '.txt']);
        if ~exist(roi_file, 'file')
            fprintf('  ⚠ %s: %s 无时间序列\n', subj, seeds{si});
            valid = false;
            break;
        end
        data = load(roi_file);
        ts = [ts, data(:)];  %#ok<AGROW>
    end
    if ~valid || isempty(ts); continue; end

    % Pearson 相关 → Fisher Z 变换
    R = corrcoef(ts);           % 7×7 相关矩阵
    Z = atanh(R);                % Fisher Z 变换
    Z(1:n_seeds+1:end) = 0;     % 对角线 atanh(1)=Inf → 置零

    % 取上三角（不含对角线）均值作为参考
    upper = triu(Z, 1);
    mean_z = mean(upper(abs(upper) > 0));
    fprintf('  %s [%s] 平均种子间连接: z=%.3f\n', subj, grp, mean_z);

    % 写入 .edge 文件（完整矩阵，BrainNet 会自动处理上三角）
    edge_file = fullfile(edge_dir, [subj '_' grp '_edge.edge']);
    dlmwrite(edge_file, Z, 'delimiter', '\t', 'precision', '%.6f');
    fprintf('    -> %s\n', edge_file);

    % 也输出一个二值化版本（|z| > 0.1 为连接）
    binary_file = fullfile(edge_dir, [subj '_' grp '_edge_binary.edge']);
    B = double(abs(Z) > 0.1);
    dlmwrite(binary_file, B, 'delimiter', '\t', 'precision', '%d');
    fprintf('    -> %s (二值化, |z|>0.1)\n', binary_file);
end

%% 组平均 edge
fprintf('\n组平均 edge...\n');
mdd_subjs = {};
bd_subjs = {};
for s = 1:length(subjects)
    if strcmp(group_map(subjects{s}), 'MDD')
        mdd_subjs{end+1} = subjects{s};
    else
        bd_subjs{end+1} = subjects{s};
    end
end

% MDD 平均
mdd_z = zeros(n_seeds, n_seeds);
count = 0;
for s = 1:length(mdd_subjs)
    f = fullfile(edge_dir, [mdd_subjs{s} '_MDD_edge.edge']);
    if exist(f, 'file')
        mdd_z = mdd_z + load(f);
        count = count + 1;
    end
end
if count > 0
    mdd_z = mdd_z / count;
    dlmwrite(fullfile(edge_dir, 'MDD_mean_edge.edge'), mdd_z, ...
             'delimiter', '\t', 'precision', '%.6f');
    upper = triu(mdd_z, 1);
    fprintf('  MDD mean (n=%d): avg z=%.3f\n', count, mean(upper(upper~=0)));
end

% BD 平均
bd_z = zeros(n_seeds, n_seeds);
count = 0;
for s = 1:length(bd_subjs)
    f = fullfile(edge_dir, [bd_subjs{s} '_BD_edge.edge']);
    if exist(f, 'file')
        bd_z = bd_z + load(f);
        count = count + 1;
    end
end
if count > 0
    bd_z = bd_z / count;
    dlmwrite(fullfile(edge_dir, 'BD_mean_edge.edge'), bd_z, ...
             'delimiter', '\t', 'precision', '%.6f');
    upper = triu(bd_z, 1);
    fprintf('  BD mean (n=%d): avg z=%.3f\n', count, mean(upper(upper~=0)));
end

fprintf('\n完成！Edge 文件: %s\n', edge_dir);
fMRI_path('remove');
