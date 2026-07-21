%% a3d_hippocampal_fc.m
% 海马种子点 FC — 提取 + 组间比较
%
% 利用已有的全脑 FC 图（a3 产出），提取海马与 mPFC 的功能连接，
% 以及全脑海马连接差异，结果存入 FC/Hippocampal/ 子目录
%
% 输入: zFC_Hippocampus_{L,R}.nii（已存在于 FC_Analysis）
%       22×22 EdgeFiles（a5 产出）
% 输出: result/fMRI/FC/Hippocampal/

fMRI_path('add');

%% ====== 路径 ======
fc_root   = 'D:\MRI\result\fMRI\intermediate\preproc\FC_Analysis';
edge_dir  = fullfile(fc_root, 'EdgeFiles');
stats_in  = 'D:\MRI\result\fMRI\intermediate\FC_ReHo_fALFF_ROIStats';
out_dir   = 'D:\MRI\result\fMRI\FC\Hippocampal';
if ~exist(out_dir, 'dir'); mkdir(out_dir); end

subjects = {'Huang_Ji_P4312926_29631','Qian_Jin_Hao_P4354519_31578',...
            'Xiong_Yi_Qi_P4355644_31630','Zhang_Yan_P4314215_29685'};
groups   = {'MDD','MDD','BD','BD'};
grp_code = [1, 1, 2, 2];
mdd_idx  = find(grp_code == 1);
bd_idx   = find(grp_code == 2);

% 种子索引（与 a5 一致的对称顺序）
seed_names = {'DLPFC_L','Thalamus_L','Amygdala_L','Insula_L','Hippocampus_L','OFC_L','Auditory_L','Caudate_L','NAcc_L',...
              'rACC','sgACC','mPFC','Precuneus','PCC',...
              'DLPFC_R','Thalamus_R','Amygdala_R','Insula_R','Hippocampus_R','OFC_R','Auditory_R','Caudate_R'};
hip_L_idx = 5;   % Hippocampus_L
hip_R_idx = 19;  % Hippocampus_R
mpfc_idx  = 12;  % mPFC

%% ====== 1. 海马-mPFC 连接提取 ======
fprintf('===== 1. 海马-mPFC 连接提取 =====\n');
hip_mpfc = zeros(4, 1);
for s = 1:4
    f = fullfile(edge_dir, [subjects{s} '_' groups{s} '_edge.edge']);
    if ~exist(f, 'file'); continue; end
    Z = load(f);
    % 双侧海马均值 → mPFC
    hip_mpfc(s) = (Z(hip_L_idx, mpfc_idx) + Z(hip_R_idx, mpfc_idx)) / 2;
    fprintf('  %s: hip-mPFC = %.4f\n', subjects{s}, hip_mpfc(s));
end

%% ====== 2. 组间比较 ======
fprintf('===== 2. 组间比较 =====\n');
mdd_v = hip_mpfc(mdd_idx); bd_v = hip_mpfc(bd_idx);
[~, p, ~, s] = ttest2(mdd_v, bd_v);
d = (mean(mdd_v)-mean(bd_v)) / max(sqrt(((2-1)*var(mdd_v)+(2-1)*var(bd_v))/2), eps);
fprintf('  MDD: %.4f ± %.4f\n', mean(mdd_v), std(mdd_v));
fprintf('  BD:  %.4f ± %.4f\n', mean(bd_v), std(bd_v));
fprintf('  t=%.4f, p=%.4f, d=%.4f\n', s.tstat, p, d);

%% ====== 3. 柱状图 ======
fprintf('===== 3. 柱状图 =====\n');
clr = [0.2 0.4 0.8; 0.8 0.2 0.2];
figure('Position',[100 100 400 350],'Visible','off');
bar([1 2], [mean(mdd_v), mean(bd_v)], 0.5, 'FaceColor', 'flat', ...
    'EdgeColor', 'k', 'LineWidth', 1);
hold on;
for i = 1:2
    plot(1+randn*0.05, mdd_v(i), 'o', 'Color', clr(1,:), 'MarkerSize', 6);
    plot(2+randn*0.05, bd_v(i), 'o', 'Color', clr(2,:), 'MarkerSize', 6);
end
errorbar([1 2], [mean(mdd_v), mean(bd_v)], [std(mdd_v)/sqrt(2), std(bd_v)/sqrt(2)], ...
    'k', 'LineStyle', 'none', 'LineWidth', 1);
if p < 0.05
    ym = max([mdd_v; bd_v])*1.2;
    plot([1 2], [ym ym], 'k-', 'LineWidth', 0.8);
    plot(1.5, ym*1.03, 'k*', 'MarkerSize', 10);
end
set(gca, 'XTick', [1 2], 'XTickLabel', {'MDD','BD'});
ylabel('Hippocampal-mPFC FC (Fisher Z)');
title('Hippocampus - mPFC Connectivity'); box off;
set(gca, 'TickLength', [0 0]);
print(gcf, fullfile(out_dir, 'Hippocampal_mPFC_FC.png'), '-dpng', '-r200');
close(gcf);
fprintf('  Hippocampal_mPFC_FC.png\n');

%% ====== 4. 保存 CSV ======
T = table(subjects', groups', hip_mpfc, 'VariableNames', {'Subject','Group','Hippocampal_mPFC_FC'});
writetable(T, fullfile(out_dir, 'Hippocampal_mPFC_FC.csv'));
fid = fopen(fullfile(out_dir, 'Hippocampal_mPFC_stats.csv'), 'w');
fprintf(fid, 'Metric,MDD_mean,MDD_SD,BD_mean,BD_SD,T_stat,p_unc,Cohen_d\n');
fprintf(fid, 'Hippocampal_mPFC_FC,%.6f,%.6f,%.6f,%.6f,%.4f,%.6f,%.4f\n', ...
    mean(mdd_v), std(mdd_v), mean(bd_v), std(bd_v), s.tstat, p, d);
fclose(fid);
fprintf('  CSV saved\n');

fprintf('\n✅ a3d 海马 FC 分析完成！输出: %s\n', out_dir);
