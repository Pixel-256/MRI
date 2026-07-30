%% a_hip_anova2.m — 海马 TI刺激 2×2 混合方差分析
%
% 设计:
%   全部 MDD 患者，随机真刺激(Real) vs 假刺激(Sham)
%   组内: 时间 (前测/后测)
%   组间: 刺激 (真/假)
%   关键效应: 组别 × 时间 交互作用
%
% 指标来源:
%   ALFF/fALFF/ReHo       → a_hip_reho_falff
%   Hippocampal-mPFC FC   → a_hip_fc
%   Hippocampal Ne/DC     → a_hip_graph_theory
%   Hippocampal DMN Z     → a_hip_ica
%   HAMD/MADRS改善率      → 临床数据

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'utils'));
fMRI_path('add');
proj = project_root();
hip_int = fullfile(proj, 'result', 'fMRI', 'hippocampus');
hip_out = fullfile(hip_int, 'ANOVA2');
if ~exist(hip_out, 'dir'); mkdir(hip_out); end

si = a_hip_subject_info();
n_subj = si.n_subj;  % 6 人
pre = si.pre_idx;    % 前测索引 (1,3,5,7,9,11)
post = si.post_idx;  % 后测索引 (2,4,6,8,10,12)
real = si.real_idx;  % 真刺激索引
sham = si.sham_idx;  % 假刺激索引

% 分组向量（每名被试一个值）
grp_real = [true(1,length(real)/2) false(1,length(sham)/2)]';  % [1;0;1;0;1;0]
% 实际上每对 pre/post 属于同一组
grp = false(n_subj, 1);
grp(1:2:end) = ismember(pre, real);
grp(2:2:end) = ismember(post, real);
% 简化: 每对第一个元素的组别
s_real = ismember(pre, real);  % 6×1 logical

fprintf('\n========== 海马 2×2 ANOVA ==========\n');
fprintf('设计: 2(真/假刺激) × 2(前/后测) 混合设计\n');
fprintf('被试: %d 人 × 2 次 = %d run\n', n_subj, si.n_run);
fprintf('真刺激: %d 人, 假刺激: %d 人\n', sum(s_real), sum(~s_real));

%% ====== 1. 逐个指标提取 ======
metrics = {};  % {name, pre_vals, post_vals}
% TODO: 从各 pipeline 产出中提取海马指标

%% ====== 2. 混合 ANOVA ======
fprintf('\n----- 混合 ANOVA -----\n');
for m = 1:length(metrics)
    name = metrics{m}{1};
    pre_v = metrics{m}{2};  % 6×1
    post_v = metrics{m}{3}; % 6×1
    delta = post_v - pre_v;

    % 独立样本 t 检验（Δ: Real vs Sham）
    [~, p_t, ~, stats] = ttest2(delta(s_real), delta(~s_real));

    % 2×2 混合 ANOVA
    % 长格式: [subject, pre, post, group]
    y = [pre_v; post_v];
    subj_id = repmat((1:n_subj)', 2, 1);
    time_f = [zeros(n_subj,1); ones(n_subj,1)];  % 0=pre, 1=post
    grp_f = [s_real; s_real];  % 0=sham, 1=real

    [p_anova, tbl, stats_anova] = anovan(y, {grp_f, time_f, subj_id}, ...
        'random', 3, 'nested', [0 0 0; 0 0 0; 0 0 1], ...
        'varnames', {'Stimulus','Time','Subject'}, ...
        'model', [1 0 0; 0 1 0; 1 1 0]);  % main + interaction

    fprintf('  %s: Group×Time p=%.4f, Δ t=%.3f p=%.4f\n', ...
        name, p_anova(3), stats.tstat, p_t);
end

fprintf('\n✅ 完成! 输出: %s\n', hip_out);
fMRI_path('remove');
