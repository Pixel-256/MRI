%% a9c_auditory_figures.m — 听觉通路 Figure 组图
%
% Figure 1:
%   (a) 脑图: BrainNet 皮层渲染 Auditory_L FC 差异
%   (b) 热图: Auditory_L/R 与其他种子点的 FC 差异
%   (c) 柱状图: 8 个听觉 ROI 的 MDD vs BD 对比

addpath(fullfile(fileparts(mfilename('fullpath')), 'utils'));
fMRI_path('add');
proj = project_root();
out_dir = fullfile(proj, 'result', 'fMRI', 'FC', 'Auditory_Figures');
if ~exist(out_dir, 'dir'); mkdir(out_dir); end

si = subject_info();
mdd = si.mdd_idx;
bd  = si.bd_idx;

%% ====== (a) 脑图: BrainNet 皮层渲染 ======
% 逐体素 t 检验: MDD vs BD 在 Auditory_L FC 上的差异
fprintf('===== (a) 脑图 =====\n');
fc_root = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc', 'FC_Analysis_MNI');

% 找 Auditory_L 的 wzFC 文件
mdd_files = {}; bd_files = {};
for s = 1:length(si.subjects)
    f = fullfile(fc_root, si.subjects{s}, 'wzFC_Auditory_L.nii');
    if ~exist(f, 'file'); continue; end
    if ismember(s, mdd); mdd_files{end+1} = f;
    else; bd_files{end+1} = f; end
end

if length(mdd_files) >= 2 && length(bd_files) >= 2
    [~, ~, ~, s] = ttest2(map_files(mdd_files), map_files(bd_files));
    V = spm_vol(mdd_files{1});
    V.fname = fullfile(out_dir, 'Auditory_L_Tmap.nii');
    V.dt = [16 0];
    spm_write_vol(V, s.tstat);
    fprintf('  T 图已保存\n');
end

%% ====== (b) 热图: Auditory 连接差异 ======
fprintf('===== (b) 热图 =====\n');
T = readtable(fullfile(proj, 'result', 'fMRI', 'intermediate', 'FC_EdgeStats', 'edge_permutation_stats.csv'));
aud_rows = contains(T.Edge, 'Auditory');
T_aud = T(aud_rows, :);

% 构建 22×22 差异矩阵
seeds_all = {'DLPFC_L','DLPFC_R','rACC','sgACC','Thalamus_L','Thalamus_R',...
    'Amygdala_L','Amygdala_R','Insula_L','Insula_R',...
    'Hippocampus_L','Hippocampus_R','mPFC','OFC_L','OFC_R',...
    'Precuneus','Auditory_L','Auditory_R','Caudate_L','Caudate_R',...
    'PCC','NAcc_L'};
D = zeros(22, 22);
for i = 1:height(T_aud)
    edge = T_aud.Edge{i};
    parts = strsplit(edge, '-');
    idx1 = find(strcmp(seeds_all, parts{1}));
    idx2 = find(strcmp(seeds_all, parts{2}));
    if ~isempty(idx1) && ~isempty(idx2)
        D(idx1, idx2) = T_aud.MDD_mean(i) - T_aud.BD_mean(i);
        D(idx2, idx1) = D(idx1, idx2);
    end
end

figure('Position', [100 100 500 450], 'Visible', 'off');
imagesc(D, [-0.5 0.5]); colormap(cmap_bwr); colorbar;
title('MDD - BD: Auditory FC Difference', 'FontSize', 12);
set(gca, 'XTick', 1:22, 'XTickLabel', seeds_all, 'XTickLabelRotation', 90, 'FontSize', 7);
set(gca, 'YTick', 1:22, 'YTickLabel', seeds_all, 'FontSize', 7);
% 高亮 Auditory 行/列
hold on;
aud_idx = find(contains(seeds_all, 'Auditory'));
for k = aud_idx
    plot([0.5 22.5], [k k], 'k-', 'LineWidth', 2);
    plot([k k], [0.5 22.5], 'k-', 'LineWidth', 2);
end
hold off;
print(gcf, fullfile(out_dir, 'Auditory_FC_heatmap.png'), '-dpng', '-r300');
close(gcf);
fprintf('  热图已保存\n');

%% ====== (c) 柱状图: 8 个听觉 ROI ======
fprintf('===== (c) 柱状图 =====\n');
T_roi = readtable(fullfile(proj, 'result', 'fMRI', 'FC', 'Auditory_ROI', 'Auditory_ROI_stats.csv'));
% 只取 Auditory_L 种子点
T_roi = T_roi(strcmp(T_roi.Seed, 'Auditory_L'), :);

figure('Position', [100 100 800 450], 'Visible', 'off');
x = 1:8;
bar(x-0.2, T_roi.MDD_mean, 0.35, 'FaceColor', [0.3 0.5 0.8], 'EdgeColor', 'k'); hold on;
bar(x+0.2, T_roi.BD_mean, 0.35, 'FaceColor', [0.8 0.3 0.3], 'EdgeColor', 'k');
% 误差线
errorbar(x-0.2, T_roi.MDD_mean, T_roi.MDD_SD/sqrt(6), 'k.', 'LineStyle', 'none');
errorbar(x+0.2, T_roi.BD_mean, T_roi.BD_SD/sqrt(4), 'k.', 'LineStyle', 'none');

% 标记 Cohen's d > 0.5 的
for i = 1:8
    if abs(T_roi.Cohen_d(i)) > 0.5
        y = max(T_roi.MDD_mean(i), T_roi.BD_mean(i)) + 0.3;
        plot(i, y, 'k*', 'MarkerSize', 8);
    end
end

set(gca, 'XTick', 1:8, 'XTickLabel', T_roi.ROI, 'XTickLabelRotation', 45);
ylabel('Fisher Z'); title('Auditory_L Seed → Auditory ROIs');
legend({'MDD','BD'}, 'Location', 'best'); box off;
print(gcf, fullfile(out_dir, 'Auditory_ROI_bar.png'), '-dpng', '-r300');
close(gcf);
fprintf('  柱状图已保存\n');

fprintf('\n✅ 输出: %s\n', out_dir);
fMRI_path('remove');

%% 辅助函数
function d = map_files(flist)
    V = spm_vol(flist{1});
    d = zeros([V.dim(1:3) length(flist)]);
    for i = 1:length(flist)
        d(:,:,:,i) = spm_read_vols(spm_vol(flist{i}));
    end
end
