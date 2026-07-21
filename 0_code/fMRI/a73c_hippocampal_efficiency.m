%% a73c_hippocampal_efficiency.m
% 图论 — 海马节点效率分析
%
% 从已计算的图论指标中提取海马（AAL 37-38）的节点效率（Ne）和
% 度中心度（DC），做 MDD vs BD 组间比较。
%
% 输入: a73a 产出的 GraphMetrics.mat
% 输出: result/fMRI/GraphTheory/Stats/ + Figures/

fMRI_path('add');

gt_root = 'D:\MRI\result\fMRI\intermediate\FC_GraphTheory';
stats_out = 'D:\MRI\result\fMRI\GraphTheory\Hippocampal';
fig_out   = 'D:\MRI\result\fMRI\GraphTheory\Hippocampal';
if ~exist(stats_out, 'dir'); mkdir(stats_out); end

load(fullfile(gt_root, 'GraphMetrics.mat'), 'nodal_auc', 'nodal_metrics', 'sparsity_range', 'valid_subj', 'global_metrics');

% 被试分组（4 名：2 MDD + 2 BD）
subjects = {'Huang_Ji','Qian_Jin_Hao','Xiong_Yi_Qi','Zhang_Yan'};
groups   = {'MDD','MDD','BD','BD'};
mdd_idx  = find(strcmp(groups,'MDD'));
bd_idx   = find(strcmp(groups,'BD'));

% AAL-90 海马索引：37=Hippocampus_L, 38=Hippocampus_R
hip_idx = [37, 38];  % L, R

%% ====== 提取海马节点指标 ======
fprintf('===== 海马节点效率分析 =====\n');

% 节点效率 (Ne) — AUC 值
ne_all = nodal_auc.Ne_i;  % 90 nodes × 4 subjects
hip_ne_L = ne_all(37, :);  % 1×4
hip_ne_R = ne_all(38, :);
hip_ne_mean = (hip_ne_L + hip_ne_R) / 2;

% 度中心度 (DC) — AUC 值
dc_all = nodal_auc.DC_i;
hip_dc_L = dc_all(37, :);
hip_dc_R = dc_all(38, :);
hip_dc_mean = (hip_dc_L + hip_dc_R) / 2;

%% ====== 组间比较 ======
fprintf('\n--- 海马节点效率 (Ne) AUC ---\n');
mdd_ne = hip_ne_mean(mdd_idx);
bd_ne  = hip_ne_mean(bd_idx);
[~, p_ne, ~, s_ne] = ttest2(mdd_ne, bd_ne);
d_ne = (mean(mdd_ne)-mean(bd_ne)) / max(sqrt(((2-1)*var(mdd_ne)+(2-1)*var(bd_ne))/2), eps);
fprintf('  MDD: %.4f ± %.4f\n', mean(mdd_ne), std(mdd_ne));
fprintf('  BD:  %.4f ± %.4f\n', mean(bd_ne), std(bd_ne));
fprintf('  t=%.4f, p=%.4f, d=%.4f\n', s_ne.tstat, p_ne, d_ne);

fprintf('\n--- 左侧海马 Ne ---\n');
mdd_l = hip_ne_L(mdd_idx); bd_l = hip_ne_L(bd_idx);
[~, pl, ~, sl] = ttest2(mdd_l, bd_l);
fprintf('  MDD: %.4f ± %.4f | BD: %.4f ± %.4f | t=%.4f, p=%.4f\n', ...
    mean(mdd_l), std(mdd_l), mean(bd_l), std(bd_l), sl.tstat, pl);

fprintf('\n--- 右侧海马 Ne ---\n');
mdd_r = hip_ne_R(mdd_idx); bd_r = hip_ne_R(bd_idx);
[~, pr, ~, sr] = ttest2(mdd_r, bd_r);
fprintf('  MDD: %.4f ± %.4f | BD: %.4f ± %.4f | t=%.4f, p=%.4f\n', ...
    mean(mdd_r), std(mdd_r), mean(bd_r), std(bd_r), sr.tstat, pr);

fprintf('\n--- 海马度中心度 (DC) AUC ---\n');
mdd_dc = hip_dc_mean(mdd_idx);
bd_dc  = hip_dc_mean(bd_idx);
[~, p_dc, ~, s_dc] = ttest2(mdd_dc, bd_dc);
d_dc = (mean(mdd_dc)-mean(bd_dc))/max(sqrt(((2-1)*var(mdd_dc)+(2-1)*var(bd_dc))/2), eps);
fprintf('  MDD: %.4f ± %.4f\n', mean(mdd_dc), std(mdd_dc));
fprintf('  BD:  %.4f ± %.4f\n', mean(bd_dc), std(bd_dc));
fprintf('  t=%.4f, p=%.4f, d=%.4f\n', s_dc.tstat, p_dc, d_dc);

%% ====== 可视化：海马效率稀疏度曲线 ======
fprintf('\n===== 海马效率稀疏度曲线 =====\n');
% 提取每个稀疏度水平下的海马均值效率
% nodal_metrics.Ne_i: 90 nodes × 4 subjects × 18 sparsity
ne_hip_L = squeeze(nodal_metrics.Ne_i(37, :, :))';  % 18×4
ne_hip_R = squeeze(nodal_metrics.Ne_i(38, :, :))';  % 18×4
hip_ne_curve = (ne_hip_L + ne_hip_R) / 2;  % 18×4

figure('Position',[100 100 500 400],'Visible','off');
clr = [0.2 0.4 0.8; 0.8 0.2 0.2];
mm = mean(hip_ne_curve(:, mdd_idx), 2);
bm = mean(hip_ne_curve(:, bd_idx), 2);
ms = std(hip_ne_curve(:, mdd_idx), 0, 2)/sqrt(2);
bs = std(hip_ne_curve(:, bd_idx), 0, 2)/sqrt(2);
fill([sparsity_range fliplr(sparsity_range)], [mm+ms; flipud(mm-ms)]', clr(1,:), 'FaceAlpha',0.2, 'EdgeColor','none'); hold on;
fill([sparsity_range fliplr(sparsity_range)], [bm+bs; flipud(bm-bs)]', clr(2,:), 'FaceAlpha',0.2, 'EdgeColor','none');
plot(sparsity_range, mm, 'o-', 'Color', clr(1,:), 'LineWidth', 2, 'MarkerSize', 4);
plot(sparsity_range, bm, 's-', 'Color', clr(2,:), 'LineWidth', 2, 'MarkerSize', 4);
xlabel('Sparsity'); ylabel('Hippocampal Nodal Efficiency');
box off; set(gca, 'TickLength', [0 0]);
h1 = plot(nan,nan,'o-','Color',clr(1,:)); h2 = plot(nan,nan,'s-','Color',clr(2,:));
legend([h1 h2], {'MDD','BD'}, 'Location','best');
print(gcf, fullfile(fig_out, 'Sparsity_Hippocampal_Ne.png'), '-dpng', '-r200');
close(gcf);
fprintf('  Sparsity_Hippocampal_Ne.png\n');

%% ====== 柱状图：海马 Ne AUC ======
figure('Position',[100 100 400 350],'Visible','off');
x = [1 2];
bar(x, [mean(mdd_ne), mean(bd_ne)], 0.5, 'FaceColor', 'flat', ...
    'EdgeColor', 'k', 'LineWidth', 1);
hold on;
% for i = 1:2
%     plot(1+randn*0.05, mdd_ne(i), 'o', 'Color', clr(1,:), 'MarkerSize', 6);
%     plot(2+randn*0.05, bd_ne(i), 'o', 'Color', clr(2,:), 'MarkerSize', 6);
% end
errorbar(x, [mean(mdd_ne), mean(bd_ne)], [std(mdd_ne)/sqrt(2), std(bd_ne)/sqrt(2)], ...
    'k', 'LineStyle', 'none', 'LineWidth', 1);
if p_ne < 0.05
    ym = max([mdd_ne; bd_ne])*1.2;
    plot([1 2], [ym ym], 'k-', 'LineWidth', 0.8);
    plot(1.5, ym*1.03, 'k*', 'MarkerSize', 10);
end
set(gca, 'XTick', [1 2], 'XTickLabel', {'MDD','BD'});
ylabel('Hippocampal Ne (AUC)');
title('Hippocampal Nodal Efficiency'); box off;
set(gca, 'TickLength', [0 0]);
print(gcf, fullfile(fig_out, 'Hippocampal_Ne_AUC.png'), '-dpng', '-r200');
close(gcf);
fprintf('  Hippocampal_Ne_AUC.png\n');

%% ====== 保存 CSV ======
T = table(subjects', groups', hip_ne_L', hip_ne_R', hip_ne_mean', hip_dc_L', hip_dc_R', hip_dc_mean', ...
    'VariableNames', {'Subject','Group','Hippocampal_Ne_L','Hippocampal_Ne_R','Hippocampal_Ne_Mean',...
                      'Hippocampal_DC_L','Hippocampal_DC_R','Hippocampal_DC_Mean'});
writetable(T, fullfile(stats_out, 'Hippocampal_nodal_efficiency.csv'));

fid = fopen(fullfile(stats_out, 'Hippocampal_nodal_stats.csv'), 'w');
fprintf(fid, 'Metric,MDD_mean,MDD_SD,BD_mean,BD_SD,T_stat,p_unc,Cohen_d\n');
fprintf(fid, 'Hippocampal_Ne_AUC,%.6f,%.6f,%.6f,%.6f,%.4f,%.6f,%.4f\n', ...
    mean(mdd_ne), std(mdd_ne), mean(bd_ne), std(bd_ne), s_ne.tstat, p_ne, d_ne);
fprintf(fid, 'Hippocampal_DC_AUC,%.6f,%.6f,%.6f,%.6f,%.4f,%.6f,%.4f\n', ...
    mean(mdd_dc), std(mdd_dc), mean(bd_dc), std(bd_dc), s_dc.tstat, p_dc, d_dc);
fclose(fid);

fprintf('\n✅ a73c 海马节点效率分析完成！\n');
