%% a71_edge_permutation.m
% FC edge 矩阵置换检验 (22x22)
% 逐边缘 t 检验 + max-statistic 全矩阵 FWE 校正
% 输入: a5 产出的 EdgeFiles/<subj>_<grp>_edge.edge

addpath(fullfile(fileparts(mfilename('fullpath')), 'utils'));
proj = project_root();
fMRI_path('add');

result_root = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc');
edge_dir = fullfile(result_root, 'FC_Analysis', 'EdgeFiles');
out_root = fullfile(proj, 'result', 'fMRI', 'intermediate', 'FC_EdgeStats');
if ~exist(out_root, 'dir'); mkdir(out_root); end

%% 被试列表（自动扫描 EdgeFiles）
fprintf('扫描 EdgeFiles...\n');
f_list = dir(fullfile(edge_dir, '*_edge.edge'));
% 去重: 只保留个体被试（排除 *_mean_edge.edge）
subj_edge = {};
for i = 1:length(f_list)
    if contains(f_list(i).name, '_mean_'); continue; end
    subj_edge{end+1} = fullfile(edge_dir, f_list(i).name);
end
fprintf('  找到 %d 个被试\n', length(subj_edge));
if length(subj_edge) < 4; error('被试不足'); end

%% 分组（从文件名提取: *_MDD_edge.edge or *_BD_edge.edge）
group_map = containers.Map();
group_map('MDD') = 1;  group_map('BD') = 2;

subj_grp = [];
edge_all = [];
valid_idx = [];
for i = 1:length(subj_edge)
    [~, name] = fileparts(subj_edge{i});
    toks = regexp(name, '.*_(\w+)_edge', 'tokens');
    if isempty(toks); continue; end
    grp_name = toks{1}{1};
    if ~group_map.isKey(grp_name); continue; end
    Z = load(subj_edge{i});
    if any(size(Z) ~= 22); fprintf('  跳过 %s: 尺寸非 22x22\n', name); continue; end
    edge_all = cat(3, edge_all, Z);
    subj_grp(end+1) = group_map(grp_name);
    valid_idx(end+1) = i;
end
n_subj = size(edge_all, 3);
n1 = sum(subj_grp == 1); n2 = sum(subj_grp == 2);
fprintf('  MDD: %d, BD: %d\n', n1, n2);
if n1 < 2 || n2 < 2; error('每組至少需要 2 个被试'); end

%% 提取上三角索引
mask_upper = triu(true(22), 1);
n_edges = sum(mask_upper(:));

% 逐边缘计算观测 t 值 + Cohen's d
obs_t = zeros(22);
obs_p = zeros(22);
obs_d = zeros(22);
for i = 1:22
    for j = i+1:22
        x = squeeze(edge_all(i,j,:));
        x1 = x(subj_grp == 1);
        x2 = x(subj_grp == 2);
        [h, p, ci, stats] = ttest2(x1, x2);
        m1 = mean(x1); m2 = mean(x2);
        s1 = std(x1); s2 = std(x2);
        pooled_sd = sqrt(((n1-1)*s1^2 + (n2-1)*s2^2) / (n1+n2-2));
        obs_t(i,j) = stats.tstat; obs_t(j,i) = stats.tstat;
        obs_p(i,j) = p; obs_p(j,i) = p;
        obs_d(i,j) = (m1 - m2) / pooled_sd; obs_d(j,i) = obs_d(i,j);
    end
end

%% 置换检验
n_perm = 5000;
max_t_null = zeros(n_perm, 1);
fprintf('置换检验 %d 次...\n', n_perm);

for perm = 1:n_perm
    % 打乱分组标签
    idx = randperm(n_subj);
    grp_perm = subj_grp(idx);

    % 计算当前置换的最大 |t| 值
    t_perm_max = 0;
    for i = 1:22
        for j = i+1:22
            x = squeeze(edge_all(i,j,:));
            x1 = x(grp_perm == 1);
            x2 = x(grp_perm == 2);
            [~, ~, ~, stats] = ttest2(x1, x2);
            t_perm_max = max(t_perm_max, abs(stats.tstat));
        end
    end
    max_t_null(perm) = t_perm_max;
    if mod(perm, 500) == 0; fprintf('  %d / %d\n', perm, n_perm); end
end

%% FWE 校正 p 值
p_fwe = zeros(22);
for i = 1:22
    for j = i+1:22
        p_fwe(i,j) = mean(max_t_null >= abs(obs_t(i,j)));
        p_fwe(j,i) = p_fwe(i,j);
    end
end

%% 保存结果
save(fullfile(out_root, 'edge_permutation.mat'), 'obs_t', 'obs_p', 'obs_d', 'p_fwe', 'max_t_null', ...
     'subj_grp', 'n1', 'n2', 'n_perm', 'edge_all');

% CSV
seeds = {'DLPFC_L','DLPFC_R','rACC','sgACC','Thalamus_L','Thalamus_R',...
         'Amygdala_L','Amygdala_R','Insula_L','Insula_R',...
         'Hippocampus_L','Hippocampus_R','mPFC','OFC_L','OFC_R',...
         'Precuneus','Auditory_L','Auditory_R','Caudate_L','Caudate_R',...
         'PCC','NAcc_L'};

fid = fopen(fullfile(out_root, 'edge_permutation_stats.csv'), 'w');
fprintf(fid, 'Edge,T_obs,p_uncorrected,p_FWE(max-stat),Cohen_d,MDD_mean,BD_mean\n');
count = 0;
for i = 1:22
    for j = i+1:22
        count = count + 1;
        x = squeeze(edge_all(i,j,:));
        mdd_m = mean(x(subj_grp == 1));
        bd_m  = mean(x(subj_grp == 2));
        fprintf(fid, '%s-%s,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f\n', ...
            seeds{i}, seeds{j}, obs_t(i,j), obs_p(i,j), p_fwe(i,j), obs_d(i,j), mdd_m, bd_m);
    end
end
fclose(fid);
fprintf('\n完成! %d edges, p_FWE via %d permutations\n', count, n_perm);
fprintf('输出: %s\n', out_root);

fMRI_path('remove');
