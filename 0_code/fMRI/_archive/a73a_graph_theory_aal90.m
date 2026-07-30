%% a73a_graph_theory_aal90.m
% 图论网络拓扑分析 — AAL-90 全脑功能连接（计算 + 统计）
%  用 DPABI y_ExtractROISignal + AAL 图谱提取时间序列
%  构建 90×90 功能连接矩阵，计算图论指标
%  组间比较：MDD vs BD（置换检验 + FWE）
%
% 依赖: SPM12, DPABI Subfunctions, BCT, graph_theory_metrics_bct (utils)
%
% 输出:
%   FC_GraphTheory/GraphTheory_global_stats.csv  — 全局指标
%   FC_GraphTheory/GraphTheory_nodal_stats.csv   — 节点指标
%   FC_GraphTheory/GraphMetrics.mat              — 元数据（供 a73b 出图）

addpath(fullfile(fileparts(mfilename('fullpath')), 'utils'));
proj = project_root();
fMRI_path('add');

%% ====== 路径设置 ======
result_root = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc');
preproc_v2  = fullfile(result_root, 'preprocessed_v2');
fc_dir      = fullfile(result_root, 'FC_Analysis');
out_root    = fullfile(proj, 'result', 'fMRI', 'intermediate', 'FC_GraphTheory');
fig_dir     = fullfile(out_root, 'Figures');
if ~exist(out_root, 'dir'); mkdir(out_root); end
if ~exist(fig_dir,  'dir'); mkdir(fig_dir);  end

% BCT
addpath(fullfile(proj, 'toolbox', 'fMRI常用工具包', 'BCT'));

% DPABI 子函数
dpabi_sub = fullfile(proj, 'toolbox', 'fMRI常用工具包', 'fMRI常用工具包', ...
                     'DPABI_V4.2_190919', 'DPARSF', 'Subfunctions');
addpath(genpath(dpabi_sub));

% AAL 图谱
aal_file = fullfile(proj, 'toolbox', 'fMRI常用工具包', 'fMRI常用工具包', ...
                    'DPABI_V4.2_190919', 'Templates', 'AAL_61x73x61_YCG.nii');

%% ====== 被试信息 ======
subjects = subject_info('subjects')';
group_label = subject_info('group_label');
n_subj = length(subjects);

%% ====== 图谱重采样匹配 BOLD 空间 ======
fprintf('\n===== 重采样 AAL 图谱到 BOLD 空间 =====\n');
ref_bold = fullfile(fc_dir, subjects{1}, 'resampled_3mm.nii');
ref_vol  = spm_vol(ref_bold);
aal_resampled = fullfile(out_root, 'AAL_resampled.nii');

need_resample = true;
if exist(aal_resampled, 'file')
    V_check = spm_vol(aal_resampled);
    expected_dim = ref_vol(1).dim;
    if isequal(V_check.dim(1:3), expected_dim(1:3))
        need_resample = false;
        fprintf('  已有重采样 AAL (尺寸匹配): %s\n', aal_resampled);
    else
        fprintf('  旧重采样 AAL 尺寸 %s, 需要 %s → 重新生成\n', ...
            mat2str(V_check.dim(1:3)), mat2str(expected_dim(1:3)));
        delete(aal_resampled);
    end
end
if need_resample
    matlabbatch = [];
    matlabbatch{1}.spm.spatial.coreg.write.ref = {[ref_bold ',1']};
    matlabbatch{1}.spm.spatial.coreg.write.source = {aal_file};
    matlabbatch{1}.spm.spatial.coreg.write.roptions.interp = 0;
    matlabbatch{1}.spm.spatial.coreg.write.roptions.wrap = [0 0 0];
    matlabbatch{1}.spm.spatial.coreg.write.roptions.mask = 0;
    matlabbatch{1}.spm.spatial.coreg.write.roptions.prefix = 'r';
    spm_jobman('run', matlabbatch);
    [p, f, e] = fileparts(aal_file);
    movefile(fullfile(p, ['r' f e]), aal_resampled);
    fprintf('  AAL 重采样完成: %s\n', aal_resampled);
else
    fprintf('  已有重采样 AAL: %s\n', aal_resampled);
end

V_aal = spm_vol(aal_resampled);
aal_img = spm_read_vols(V_aal);
aal_labels = unique(aal_img(:));
aal_labels = aal_labels(aal_labels > 0);
aal_90 = aal_labels(aal_labels <= 90);
fprintf('AAL-90: %d 个脑区 (标签 1-%d)\n', length(aal_90), max(aal_90));

% AAL-90 标签名
aal_names = cell(90, 1);
pfx = {'Precentral','Frontal_Sup','Frontal_Sup_Orb','Frontal_Mid','Frontal_Mid_Orb',...
       'Frontal_Inf_Oper','Frontal_Inf_Tri','Frontal_Inf_Orb','Rolandic_Oper','Supp_Motor_Area',...
       'Olfactory','Frontal_Sup_Medial','Frontal_Mid_Orb','Rectus','Insula',...
       'Cingulum_Ant','Cingulum_Mid','Cingulum_Post','Hippocampus','ParaHippocampal',...
       'Amygdala','Calcarine','Cuneus','Lingual','Occipital_Sup',...
       'Occipital_Mid','Occipital_Inf','Fusiform','Postcentral','Parietal_Sup',...
       'Parietal_Inf','SupraMarginal','Angular','Precuneus','Paracentral_Lobule',...
       'Caudate','Putamen','Pallidum','Thalamus','Heschl',...
       'Temporal_Sup','Temporal_Pole_Sup','Temporal_Mid','Temporal_Pole_Mid','Temporal_Inf'};
for i = 1:45; aal_names{2*i-1} = [pfx{i} '_L']; aal_names{2*i} = [pfx{i} '_R']; end

% 脑掩模
mask_file = fullfile(result_root, 'brain_mask_3mm.nii');

%% ====== 提取 ROI 时间序列 ======
time_series_file = fullfile(out_root, 'ROI_TimeSeries.mat');
if ~exist(time_series_file, 'file')
    fprintf('\n===== 提取 AAL-90 时间序列 =====\n');
    all_ts = cell(n_subj, 1);
    for s = 1:n_subj
        subj = subjects{s};
        bold_file = fullfile(fc_dir, subj, 'resampled_3mm.nii');
        if ~exist(bold_file, 'file')
            fprintf('  跳过: %s (缺 BOLD)\n', subj); all_ts{s} = []; continue;
        end
        fprintf('  [%d/%d] %s\n', s, n_subj, subj);
        % 检查 BOLD 尺寸是否匹配 mask（Duan 的空间不同，需跳过）
        Vbold = spm_vol(bold_file);
        Vmask = spm_vol(mask_file);
        if ~isequal(Vbold(1).dim(1:3), Vmask.dim(1:3))
            fprintf('    ⏭ BOLD 尺寸 [%s] ≠ mask [%s]，跳过\n', ...
                sprintf('%d ', Vbold(1).dim(1:3)), sprintf('%d ', Vmask.dim(1:3)));
            all_ts{s} = []; continue;
        end
        [ROISignals] = y_ExtractROISignal(...
            bold_file, ...
            {aal_resampled}, ...
            fullfile(out_root, [subj '_ROISignals.mat']), ...
            mask_file, ...
            1, ...                    % IsMultipleLabel
            1, ...                    % IsNeedDetrend
            [0.01 0.08], ...          % Band
            0.9, ...                  % TR
            [], '', '', []);          % no scrubbing
        if ~isempty(ROISignals)
            all_ts{s} = ROISignals(:, 1:90);
            fprintf('    ✓ (%d 时间点 × 90 ROI)\n', size(all_ts{s}, 1));
        else
            fprintf('    ✗ 提取失败\n'); all_ts{s} = [];
        end
    end
    save(time_series_file, 'all_ts', 'subjects', 'group_label', 'aal_names');
else
    load(time_series_file, 'all_ts', 'subjects', 'group_label', 'aal_names');
    fprintf('已加载时间序列: %s\n', time_series_file);
end

%% ====== 构建 90×90 功能连接矩阵 ======
corr_file = fullfile(out_root, 'CorrelationMatrices.mat');
if ~exist(corr_file, 'file')
    fprintf('\n===== 构建功能连接矩阵 =====\n');
    corr_mats = zeros(90, 90, n_subj);
    valid_subj = true(n_subj, 1);
    for s = 1:n_subj
        if isempty(all_ts{s}); valid_subj(s) = false; continue; end
        R = corr(all_ts{s});
        corr_mats(:, :, s) = atanh(R);
        fprintf('  [%d/%d] %s\n', s, n_subj, subjects{s});
    end
    save(corr_file, 'corr_mats', 'valid_subj', 'subjects', 'group_label');
else
    load(corr_file, 'corr_mats', 'valid_subj');
    fprintf('已加载连接矩阵: %s\n', corr_file);
end

%% ====== 图论指标计算 ======
sparsity_range = 0.05:0.02:0.40;
n_sparsity = length(sparsity_range);

metrics_file = fullfile(out_root, 'GraphMetrics.mat');
if ~exist(metrics_file, 'file')
    fprintf('\n===== 计算图论指标 =====\n');
    global_metrics = struct();
    global_metrics.C = zeros(n_subj, n_sparsity);
    global_metrics.L = zeros(n_subj, n_sparsity);
    global_metrics.Eg = zeros(n_subj, n_sparsity);
    global_metrics.Eloc = zeros(n_subj, n_sparsity);
    global_metrics.DC = zeros(n_subj, n_sparsity);
    global_metrics.sigma = zeros(n_subj, n_sparsity);

    nodal_metrics = struct();
    nodal_metrics.C_i = zeros(90, n_subj, n_sparsity);
    nodal_metrics.Ne_i = zeros(90, n_subj, n_sparsity);
    nodal_metrics.Eloc_i = zeros(90, n_subj, n_sparsity);
    nodal_metrics.DC_i = zeros(90, n_subj, n_sparsity);

    for si = 1:n_sparsity
        sp = sparsity_range(si);
        fprintf('  Sparsity = %.2f (%d/%d)\n', sp, si, n_sparsity);
        for s = 1:n_subj
            if ~valid_subj(s); continue; end
            Z = corr_mats(:, :, s);
            R = tanh(Z); R(1:91:end) = 0; R(R < 0) = 0;
            M = graph_theory_metrics_bct(R, 'Sparsity', sp, 'NRandom', 15, 'NegativeEdges', 'zero');
            global_metrics.C(s, si) = M.C;
            global_metrics.L(s, si) = M.L;
            global_metrics.Eg(s, si) = M.Eg;
            global_metrics.Eloc(s, si) = M.Eloc;
            global_metrics.DC(s, si) = M.DC;
            global_metrics.sigma(s, si) = M.sigma;
            nodal_metrics.C_i(:, s, si) = M.C_i;
            nodal_metrics.Ne_i(:, s, si) = M.Ne;
            nodal_metrics.Eloc_i(:, s, si) = M.Eloc_i;
            nodal_metrics.DC_i(:, s, si) = M.DC_i;
        end
    end

    fprintf('\n===== 计算 AUC =====\n');
    global_auc = struct(); nodal_auc = struct();
    gf = {'C','L','Eg','Eloc','DC','sigma'};
    nf = {'C_i','Ne_i','Eloc_i','DC_i'};
    for f = 1:length(gf); global_auc.(gf{f}) = trapz(sparsity_range, global_metrics.(gf{f}), 2); end
    for f = 1:length(nf); nodal_auc.(nf{f}) = squeeze(trapz(sparsity_range, nodal_metrics.(nf{f}), 3)); end
    save(metrics_file, 'global_metrics', 'nodal_metrics', 'global_auc', 'nodal_auc', ...
         'sparsity_range', 'valid_subj');
    fprintf('图论指标已保存: %s\n', metrics_file);
else
    load(metrics_file, 'global_metrics', 'nodal_metrics', 'global_auc', 'nodal_auc', ...
         'sparsity_range', 'valid_subj');
    fprintf('已加载图论指标: %s\n', metrics_file);
end

%% ====== 组间比较 ======
fprintf('\n===== 组间比较: MDD vs BD =====\n');
idx_mdd = find(group_label == 1); idx_bd = find(group_label == 2);
n_mdd = length(idx_mdd); n_bd = length(idx_bd);

% 全局指标
out_csv_global = fullfile(out_root, 'GraphTheory_global_stats.csv');
fid = fopen(out_csv_global, 'w');
fprintf(fid, 'Metric,MDD_mean,MDD_std,BD_mean,BD_std,T_obs,p_uncorrected,Cohen_d\n');
gf = {'C','L','Eg','Eloc','DC','sigma'};
gl = {'Clustering(C)','PathLength(L)','GlobalEfficiency(Eg)','LocalEfficiency(Eloc)','DegreeCentrality(DC)','SmallWorldness(sigma)'};
for f = 1:length(gf)
    fn = gf{f};
    mdd_v = global_auc.(fn)(idx_mdd); bd_v = global_auc.(fn)(idx_bd);
    mm = mean(mdd_v, 'omitnan'); bm = mean(bd_v, 'omitnan');
    ms = std(mdd_v, 'omitnan'); bs = std(bd_v, 'omitnan');
    [h, p, ci, stats] = ttest2(mdd_v, bd_v);
    d = cohens_d(mdd_v, bd_v);
    fprintf(fid, '%s,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f\n', gl{f}, mm, ms, bm, bs, stats.tstat, p, d);
    fprintf('  %s: t=%.3f, p=%.4f, d=%.3f\n', gl{f}, stats.tstat, p, d);
end
fclose(fid);
fprintf('  全局统计表 → %s\n', out_csv_global);

% 节点指标 + 置换检验
nf = {'C_i','Ne_i','Eloc_i','DC_i'};
nl = {'Clustering(C_i)','NodalEfficiency(Ne)','LocalEfficiency(Eloc_i)','DegreeCentrality(DC_i)'};
out_csv_nodal = fullfile(out_root, 'GraphTheory_nodal_stats.csv');
fid = fopen(out_csv_nodal, 'w');
fprintf(fid, 'ROI,Metric,MDD_mean,BD_mean,T_obs,p_uncorrected,p_FWE(max-stat),Cohen_d\n');
n_perm = 5000;
for fi = 1:length(nf)
    fn = nf{fi}; label = nl{fi};
    d = nodal_auc.(fn);
    t_obs_vec = zeros(90, 1); p_vec = zeros(90, 1); d_vec = zeros(90, 1);
    for roi = 1:90
        vm = d(roi, idx_mdd); vb = d(roi, idx_bd);
        if all(isnan(vm)) || all(isnan(vb)); continue; end
        [h, p, ci, stats] = ttest2(vm, vb);
        t_obs_vec(roi) = stats.tstat; p_vec(roi) = p; d_vec(roi) = cohens_d(vm, vb);
    end
    % 最大统计量置换
    null_max_t = zeros(n_perm, 1);
    all_data = d(:, :)';
    for perm = 1:n_perm
        shuffled = group_label(randperm(n_subj));
        ip1 = find(shuffled == 1); ip2 = find(shuffled == 2);
        tp = zeros(90, 1);
        for roi = 1:90
            a = all_data(ip1, roi); b = all_data(ip2, roi);
            if all(isnan(a)) || all(isnan(b)); continue; end
            [~, ~, ~, st] = ttest2(a, b);
            tp(roi) = abs(st.tstat);
        end
        null_max_t(perm) = max(tp(isfinite(tp)));
    end
    p_fwe = zeros(90, 1);
    for roi = 1:90
        if isnan(t_obs_vec(roi)) || isinf(t_obs_vec(roi))
            p_fwe(roi) = 1;
        else
            p_fwe(roi) = mean(null_max_t >= abs(t_obs_vec(roi)));
        end
    end
    for roi = 1:90
        fprintf(fid, '%s,%s,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f\n', ...
            aal_names{roi}, label, mean(d(roi, idx_mdd), 'omitnan'), ...
            mean(d(roi, idx_bd), 'omitnan'), t_obs_vec(roi), p_vec(roi), p_fwe(roi), d_vec(roi));
    end
    sig_rois = find(p_fwe < 0.05);
    if ~isempty(sig_rois)
        fprintf('  %s — 显著节点:\n', label);
        for r = 1:length(sig_rois)
            fprintf('    %s: t=%.3f, p_FWE=%.4f, d=%.3f\n', ...
                aal_names{sig_rois(r)}, t_obs_vec(sig_rois(r)), p_fwe(sig_rois(r)), d_vec(sig_rois(r)));
        end
    else
        fprintf('  %s — 无显著节点 (FWE校正)\n', label);
    end
end
fclose(fid);
fprintf('  节点统计表 → %s\n', out_csv_nodal);

%% ====== 导出 CSV 到 Stats/ ======
stats_dir = fullfile(proj, 'result', 'fMRI', 'GraphTheory', 'Stats');
copyfile(out_csv_global, fullfile(stats_dir, 'GraphTheory_global_stats.csv'));
copyfile(out_csv_nodal,  fullfile(stats_dir, 'GraphTheory_nodal_stats.csv'));
fprintf('\n统计表 → %s\n', stats_dir);

fprintf('\n✅ a73a 计算完成！结果: %s\n', out_root);
fMRI_path('remove');

%% ====== 辅助函数 ======
function d = cohens_d(x, y)
    n1 = sum(~isnan(x)); n2 = sum(~isnan(y));
    s1 = nanstd(x); s2 = nanstd(y);
    s_pooled = sqrt(((n1-1)*s1^2 + (n2-1)*s2^2) / (n1 + n2 - 2));
    if s_pooled == 0; d = 0; else; d = (nanmean(x) - nanmean(y)) / s_pooled; end
end
