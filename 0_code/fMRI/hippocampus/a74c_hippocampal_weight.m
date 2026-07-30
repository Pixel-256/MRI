%% a74c_hippocampal_weight.m
% 海马在 DMN 成分中的权重分析
%
% 目的：提取各组被试海马节点在 DMN 成分中的 Z 权重，
%       比较 MDD vs BD 的海马-DMN 贡献差异
%
% 输入: a74 产出的 MDD_BD_ICA_results.mat
%       resampled AAL 图谱（从 a73a 中间数据复用）
% 输出: result/fMRI/ICA/Stats/
%       result/fMRI/ICA/Figures/

fMRI_path('add');
proj = project_root();
spm('defaults','FMRI');

ica_root    = fullfile(proj, 'result', 'fMRI', 'intermediate', 'ICA');
stats_out   = fullfile(proj, 'result', 'fMRI', 'ICA', 'Hippocampal');
fig_out     = fullfile(proj, 'result', 'fMRI', 'ICA', 'Hippocampal');
fc_root     = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc', 'FC_Analysis');
gt_root     = fullfile(proj, 'result', 'fMRI', 'intermediate', 'FC_GraphTheory');

load(fullfile(ica_root, 'MDD_BD_ICA_results.mat'), ...
    'comp_3d','subj_tc','fnc_all','fnc_mdd','fnc_bd','fnc_diff',...
    'comp_label','dmn_corr','lf_ratio','subjects','groups');

%% ====== 1. 准备海马 ROI 掩膜 ======
fprintf('===== 1. 海马 ROI 掩膜 =====\n');

% 加载 AAL 图谱
aal_orig = fullfile(proj, 'toolbox', 'fMRI常用工具包', 'fMRI常用工具包', ...
    'DPABI_V4.2_190919', 'Templates', 'AAL_61x73x61_YCG.nii');
if ~exist(aal_orig, 'file')
    aal_orig = fullfile(proj, 'toolbox', 'fMRI常用工具包', 'fMRI常用工具包', ...
        'DPABI_V4.2_190919', 'Templates', 'aal.nii');
end
assert(exist(aal_orig, 'file') == 2, 'AAL 模板未找到');

% 以成分图为参考重采样
aal_file = fullfile(ica_root, 'AAL_resampled_hip.nii');
if ~exist(aal_file, 'file')
    ref = fullfile(ica_root, 'MDD_BD_ICA_agg__component_ica_.nii');
    if ~exist(ref, 'file'); error('成分模板参考图未找到'); end
    clear matlabbatch
    matlabbatch{1}.spm.spatial.coreg.write.ref = {ref};
    matlabbatch{1}.spm.spatial.coreg.write.source = {aal_orig};
    matlabbatch{1}.spm.spatial.coreg.write.roptions.interp = 0;
    matlabbatch{1}.spm.spatial.coreg.write.roptions.wrap = [0 0 0];
    matlabbatch{1}.spm.spatial.coreg.write.roptions.mask = 0;
    matlabbatch{1}.spm.spatial.coreg.write.roptions.prefix = 'r';
    spm_jobman('run', matlabbatch);
    [p, n, e] = fileparts(aal_orig);
    movefile(fullfile(p, ['r' n e]), aal_file, 'f');
    if ~exist(aal_file, 'file'); error('AAL 重采样失败'); end
end

Vaal = spm_vol(aal_file);
aal_img = spm_read_vols(Vaal);

% AAL-90 海马索引：37=Hippocampus_L, 38=Hippocampus_R
hip_l = aal_img == 37;
hip_r = aal_img == 38;
hip_bilat = hip_l | hip_r;

% 确认海马体素数
n_vox_hip = sum(hip_bilat(:));
n_vox_l   = sum(hip_l(:));
n_vox_r   = sum(hip_r(:));
fprintf('  海马体素: L=%d, R=%d, Total=%d\n', n_vox_l, n_vox_r, n_vox_hip);

%% ====== 2. 识别 DMN 成分 ======
fprintf('===== 2. DMN 成分识别 =====\n');

% 综合得分排序（DMN 模板相关 + 低频功率）
[~, rank_lf] = sort(lf_ratio, 'descend');
dmn_score = abs(dmn_corr) + lf_ratio * 0.3;
[~, rank_dmn] = sort(dmn_score, 'descend');

% 取最高得分的成分作为 DMN
dmn_comp = rank_dmn(1);
fprintf('  DMN 候选成分: IC%02d (DMN_corr=%.3f, LF=%.3f)\n', ...
    dmn_comp, dmn_corr(dmn_comp), lf_ratio(dmn_comp));

% 同时也取次高分作为备选
dmn_comp2 = rank_dmn(2);
fprintf('  DMN 备选成分: IC%02d (DMN_corr=%.3f, LF=%.3f)\n', ...
    dmn_comp2, dmn_corr(dmn_comp2), lf_ratio(dmn_comp2));

%% ====== 3. 提取海马权重（使用个体成分图） ======
fprintf('===== 3. 提取海马-DMN 权重（个体成分图） =====\n');

% 从 GIFT 输出加载每个被试的个体成分图
n_subj = length(subjects);
hip_weight  = zeros(n_subj, 1);
hip_weight2 = zeros(n_subj, 1);
hip_weight_l = zeros(n_subj, 1);
hip_weight_r = zeros(n_subj, 1);

for s = 1:n_subj
    % 个体成分图文件
    f = fullfile(ica_root, sprintf('MDD_BD_ICA_sub%03d_component_ica_s1_.nii', s));
    if ~exist(f, 'file')
        % 回退到组水平成分图
        warning('个体成分图不存在: %s，使用组水平图', f);
        comp_map  = comp_3d(:,:,:,dmn_comp);
        comp_map2 = comp_3d(:,:,:,dmn_comp2);
    else
        Vsub = spm_vol(f);
        subj_comps = zeros(Vsub(1).dim(1), Vsub(1).dim(2), Vsub(1).dim(3), length(Vsub));
        for c = 1:length(Vsub)
            subj_comps(:,:,:,c) = spm_read_vols(Vsub(c));
        end
        comp_map  = subj_comps(:,:,:,dmn_comp);
        comp_map2 = subj_comps(:,:,:,dmn_comp2);
    end

    % 海马 ROI 内的 Z 值
    hip_vals   = comp_map(hip_bilat);
    hip_vals_l = comp_map(hip_l);
    hip_vals_r = comp_map(hip_r);
    hip_vals2  = comp_map2(hip_bilat);

    % 取均值（有符号，反映海马在 DMN 中的贡献方向和强度）
    hip_weight(s)   = mean(hip_vals);
    hip_weight2(s)  = mean(hip_vals2);
    hip_weight_l(s) = mean(hip_vals_l);
    hip_weight_r(s) = mean(hip_vals_r);

    fprintf('  %s (IC%02d): 海马Z=%.4f  IC%02d: 海马Z=%.4f\n', ...
        subjects{s}, dmn_comp, hip_weight(s), dmn_comp2, hip_weight2(s));
end

%% ====== 4. 组间比较（MDD vs BD） ======
fprintf('===== 4. 组间比较 =====\n');

mdd_idx = find(strcmp(groups, 'MDD'));
bd_idx  = find(strcmp(groups, 'BD'));
n_mdd = length(mdd_idx);
n_bd  = length(bd_idx);

% 分组统计
mdd_w = hip_weight(mdd_idx);
bd_w  = hip_weight(bd_idx);
mdd_mean = mean(mdd_w);
bd_mean  = mean(bd_w);

% t 检验
[~, p_unc, ~, stats] = ttest2(mdd_w, bd_w);
t_val = stats.tstat;

% Cohen's d
pooled_std = sqrt(((n_mdd-1)*var(mdd_w) + (n_bd-1)*var(bd_w))/(n_mdd+n_bd-2));
cohen_d = (mdd_mean - bd_mean) / max(pooled_std, eps);

fprintf('\n  海马-DMN Z权重:\n');
fprintf('    MDD: %.4f ± %.4f  (n=%d)\n', mdd_mean, std(mdd_w), n_mdd);
fprintf('    BD:  %.4f ± %.4f  (n=%d)\n', bd_mean, std(bd_w), n_bd);
fprintf('    Diff: %.4f\n', mdd_mean - bd_mean);
fprintf('    t = %.4f, p(unc) = %.4f, d = %.4f\n', t_val, p_unc, cohen_d);

% 左右海马分别
mdd_l = hip_weight_l(mdd_idx); bd_l = hip_weight_l(bd_idx);
mdd_r = hip_weight_r(mdd_idx); bd_r = hip_weight_r(bd_idx);
[~, pl, ~, sl] = ttest2(mdd_l, bd_l);
[~, pr, ~, sr] = ttest2(mdd_r, bd_r);

fprintf('\n  左侧海马Z:\n');
fprintf('    MDD: %.4f ± %.4f  |  BD: %.4f ± %.4f  |  t=%.4f, p=%.4f\n', ...
    mean(mdd_l), std(mdd_l), mean(bd_l), std(bd_l), sl.tstat, pl);
fprintf('  右侧海马Z:\n');
fprintf('    MDD: %.4f ± %.4f  |  BD: %.4f ± %.4f  |  t=%.4f, p=%.4f\n', ...
    mean(mdd_r), std(mdd_r), mean(bd_r), std(bd_r), sr.tstat, pr);

%% ====== 5. 柱状图 ======
fprintf('===== 5. 柱状图 =====\n');

figure('Position',[100 100 500 400],'Visible','off');
x = [1 2];
bar(x, [mdd_mean, bd_mean], 0.5, 'FaceColor', 'flat', ...
    'EdgeColor', 'k', 'LineWidth', 1);
hold on;
% 散点
for i = 1:n_mdd
    plot(1 + randn*0.05, mdd_w(i), 'o', 'Color', [0.2 0.4 0.8], 'MarkerSize', 6);
end
for i = 1:n_bd
    plot(2 + randn*0.05, bd_w(i), 'o', 'Color', [0.8 0.2 0.2], 'MarkerSize', 6);
end
% 误差条
errorbar(x, [mdd_mean, bd_mean], [std(mdd_w)/sqrt(n_mdd), std(bd_w)/sqrt(n_bd)], ...
    'k', 'LineStyle', 'none', 'LineWidth', 1);
% 显著性
if p_unc < 0.05
    ymax = max([mdd_w; bd_w]) * 1.2;
    plot([1 2], [ymax ymax], 'k-', 'LineWidth', 0.8);
    plot(1.5, ymax*1.03, 'k*', 'MarkerSize', 10);
end
set(gca, 'XTick', [1 2], 'XTickLabel', {'MDD', 'BD'});
ylabel('Hippocampal Z-weight in DMN');
title(sprintf('Hippocampal-DMN Contribution (IC%02d)', dmn_comp));
box off; set(gca, 'TickLength', [0 0]);
print(gcf, fullfile(fig_out, 'Hippocampal_DMN_weight.png'), '-dpng', '-r200');
close(gcf);
fprintf('  Hippocampal_DMN_weight.png\n');

%% ====== 6. 保存结果 ======
fprintf('===== 6. 保存结果 =====\n');

% CSV
T = table(subjects', groups', hip_weight, hip_weight2, hip_weight_l, hip_weight_r, ...
    'VariableNames', {'Subject', 'Group', 'Hippocampal_Z_DMN', 'Hippocampal_Z_DMN2', ...
                       'Hippocampal_Z_L', 'Hippocampal_Z_R'});
writetable(T, fullfile(stats_out, 'ICA_hippocampal_DMN_weight.csv'));
fprintf('  CSV: ICA_hippocampal_DMN_weight.csv\n');

% 组统计 CSV
fid = fopen(fullfile(stats_out, 'ICA_hippocampal_DMN_stats.csv'), 'w');
fprintf(fid, 'Metric,MDD_mean,MDD_SD,BD_mean,BD_SD,T_stat,p_unc,Cohen_d\n');
fprintf(fid, 'Hippocampal_Z_DMN,%.4f,%.4f,%.4f,%.4f,%.4f,%.6f,%.4f\n', ...
    mdd_mean, std(mdd_w), bd_mean, std(bd_w), t_val, p_unc, cohen_d);
fprintf(fid, 'Hippocampal_Z_L,%.4f,%.4f,%.4f,%.4f,%.4f,%.6f,%.4f\n', ...
    mean(mdd_l), std(mdd_l), mean(bd_l), std(bd_l), sl.tstat, pl, (mean(mdd_l)-mean(bd_l))/max(pooled_std,eps));
fprintf(fid, 'Hippocampal_Z_R,%.4f,%.4f,%.4f,%.4f,%.4f,%.6f,%.4f\n', ...
    mean(mdd_r), std(mdd_r), mean(bd_r), std(bd_r), sr.tstat, pr, (mean(mdd_r)-mean(bd_r))/max(pooled_std,eps));
fclose(fid);
fprintf('  CSV: ICA_hippocampal_DMN_stats.csv\n');

% 保存 MAT（供后续 2×2 ANOVA 调用）
save(fullfile(ica_root, 'Hippocampal_weight.mat'), ...
    'hip_weight','hip_weight_l','hip_weight_r','dmn_comp','dmn_comp2',...
    'hip_bilat','hip_l','hip_r','subjects','groups','mdd_idx','bd_idx');

fprintf('\n✅ a74c 海马权重分析完成！\n');
