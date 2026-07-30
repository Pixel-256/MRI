%% extract_edge_matrix.m
% 从 y_SCA 输出的 ROI 时间序列提取种子间连接矩阵 → .edge 文件
% 供 BrainNet Viewer 球棍图使用

addpath(fullfile(fileparts(mfilename('fullpath')), 'utils'));
fMRI_path('add');

proj = project_root();
result_root = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc');
fc_root = fullfile(result_root, 'FC_Analysis');
edge_dir = fullfile(fc_root, 'EdgeFiles');
if ~exist(edge_dir, 'dir'); mkdir(edge_dir); end

seeds = {'DLPFC_L','DLPFC_R','rACC','sgACC','Thalamus_L','Thalamus_R',...
         'Amygdala_L','Amygdala_R','Insula_L','Insula_R',...
         'Hippocampus_L','Hippocampus_R','mPFC','OFC_L','OFC_R',...
         'Precuneus','Auditory_L','Auditory_R','Caudate_L','Caudate_R',...
         'PCC','NAcc_L'};
n_seeds = length(seeds);

% 种子点 MNI 坐标 (mm) — 与 a3 一致
seeds_coord = [
    -42 34 28;   42 34 28;   0 36 16;    0 30 -10;
    -14 -18 8;   14 -18 8;  -24 -4 -20;  24 -4 -20;
    -38 10 -6;   38 10 -6;  -30 -22 -12; 30 -22 -12;
    0 52 -6;    -28 40 -14; 28 40 -14;   0 -54 28;
    -44 -24 8;   44 -24 8;  -12 8 8;     12 8 8;
    0 -52 28;   -12 10 -8
];

s_info = subject_info();
subjects = s_info.subjects;
group_map = containers.Map();
for si = 1:length(subjects)
    group_map(subjects{si}) = s_info.groups{si};
end

fprintf('提取种子间连接矩阵...\n\n');

for s = 1:length(subjects)
    subj = subjects{s};
    grp = group_map(subj);

    % 从 FC_*.nii 图提取种子间 Fisher Z 矩阵
    % 每个 FC_<seed_i>.nii 在坐标 <seed_j> 处的值 = zFC(seed_i, seed_j)
    % 比读取 ROI 时间序列更可靠（避免 y_SCA 过滤导致的零方差）
    Z = zeros(n_seeds, n_seeds);
    n_valid = 0;
    for si = 1:n_seeds
        fc_file = fullfile(fc_root, subj, ['FC_' seeds{si} '.nii']);
        if ~exist(fc_file, 'file'); continue; end
        V = spm_vol(fc_file);
        dat = spm_read_vols(V);
        n_valid = n_valid + 1;
        for sj = 1:n_seeds
            if si == sj; Z(si, sj) = 0; continue; end
            % 种子点 j 的 MNI 坐标 → 体素索引
            coord = seeds_coord(sj, :);
            vx = V.mat \ [coord 1]'; vx = round(vx(1:3));
            if all(vx >= 1) && vx(1) <= V.dim(1) && vx(2) <= V.dim(2) && vx(3) <= V.dim(3)
                Z(si, sj) = dat(vx(1), vx(2), vx(3));
            end
        end
    end
    if n_valid < 2; continue; end

    % 取上三角均值作为参考
    upper = triu(Z, 1);
    mean_z = mean(upper(abs(upper) > 0));
    if isnan(mean_z) || isinf(mean_z); mean_z = 0; end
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
