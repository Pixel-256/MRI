%% a9_export_stats_results.m
% 统计结果汇总 -> CSV + 连接矩阵热图
%   输入: a71_edge_permutation + a72b_roi_permutation

addpath(fullfile(fileparts(mfilename('fullpath')), 'utils'));
proj = project_root();
fMRI_path('add');

result_root = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc');
edge_dir = fullfile(result_root, 'FC_Analysis', 'EdgeFiles');
edge_stats_root = fullfile(proj, 'result', 'fMRI', 'intermediate', 'FC_EdgeStats');
roi_stats_root = fullfile(proj, 'result', 'fMRI', 'intermediate', 'FC_ReHo_fALFF_ROIStats');
out_root = fullfile(proj, 'result', 'fMRI', 'FC', 'Stats');
if ~exist(out_root, 'dir'); mkdir(out_root); end

seed_names_sym = {'DLPFC_L','Thalamus_L','Amygdala_L','Insula_L','Hippocampus_L','OFC_L','Auditory_L','Caudate_L','NAcc_L',...
                  'rACC','sgACC','mPFC','Precuneus','PCC',...
                  'DLPFC_R','Thalamus_R','Amygdala_R','Insula_R','Hippocampus_R','OFC_R','Auditory_R','Caudate_R'};
orig = {'DLPFC_L','DLPFC_R','rACC','sgACC','Thalamus_L','Thalamus_R','Amygdala_L','Amygdala_R',...
        'Insula_L','Insula_R','Hippocampus_L','Hippocampus_R','mPFC','OFC_L','OFC_R',...
        'Precuneus','Auditory_L','Auditory_R','Caudate_L','Caudate_R','PCC','NAcc_L'};
[~, sym_idx] = ismember(seed_names_sym, orig);
left_n = 9; n_seeds = 22;

%% ====== PART A: FC 连接矩阵热图 (MDD + BD) ======
fprintf('\n===== FC 连接矩阵 =====\n');
for grp = {'MDD_mean', 'BD_mean'}
    g = grp{1};
    f = fullfile(edge_dir, [g '_edge.edge']);
    if ~exist(f, 'file'); continue; end
    Z = load(f); Z = Z(sym_idx, sym_idx);

    fcsv = fullfile(out_root, ['FC_' g '_edge.csv']);
    fid = fopen(fcsv, 'w'); fprintf(fid, ',%s\n', strjoin(seed_names_sym, ','));
    for i = 1:n_seeds; fprintf(fid, '%s,%s\n', seed_names_sym{i}, sprintf(',%.6f', Z(i,:))); end
    fclose(fid);

    figure('Position', [100 100 650 550], 'Visible', 'off');
    imagesc(Z, [-1 1]); colormap(cmap_bwr); colorbar;
    title(sprintf('%s: FC connectivity (Fisher Z)', g), 'FontSize', 12);
    set(gca, 'XTick', 1:n_seeds, 'XTickLabel', seed_names_sym, 'XTickLabelRotation', 45);
    set(gca, 'YTick', 1:n_seeds, 'YTickLabel', seed_names_sym, 'FontSize', 8);
    gray = [0.75 0.7 0.65]; hold on;
    for k = 0.5:1:n_seeds
        plot([k k], [0.5 n_seeds+0.5], 'Color', gray, 'LineWidth', 0.12);
        plot([0.5 n_seeds+0.5], [k k], 'Color', gray, 'LineWidth', 0.12);
    end; hold off; daspect([1 1 1]);
    print(gcf, fullfile(out_root, ['FC_' g '_connectivity.png']), '-dpng', '-r200');
    close(gcf);
end

%% ====== PART B: 差异热图 (MDD - BD) ======
fprintf('\n===== MDD-BD 差异 =====\n');
Z_mdd = load(fullfile(edge_dir, 'MDD_mean_edge.edge'));
Z_bd  = load(fullfile(edge_dir, 'BD_mean_edge.edge'));
Z_diff = Z_mdd - Z_bd;

% 加载置换结果标注显著边缘
f_perm = fullfile(edge_stats_root, 'edge_permutation.mat');
sig_edges = false(22);
if exist(f_perm, 'file')
    load(f_perm, 'p_fwe');
    p_fwe(eye(22) == 1) = 1;  % 对角线上自身比较不标
    sig_edges = p_fwe < 0.05;
end
sig_edges = sig_edges(sym_idx, sym_idx);
Z_diff = Z_diff(sym_idx, sym_idx);

figure('Position', [100 100 650 550], 'Visible', 'off');
imagesc(Z_diff, [-1 1]); colormap(cmap_bwr); colorbar;
title('MDD - BD: FC difference (Fisher Z)', 'FontSize', 12);
set(gca, 'XTick', 1:n_seeds, 'XTickLabel', seed_names_sym, 'XTickLabelRotation', 45);
set(gca, 'YTick', 1:n_seeds, 'YTickLabel', seed_names_sym, 'FontSize', 8);
% 显著边缘标注星号
hold on;
for i = 1:n_seeds
    for j = 1:n_seeds
        if sig_edges(i,j); text(j, i, '*', 'HorizontalAlignment','center','Color','k','FontSize',10); end
    end
end
gray = [0.75 0.7 0.65];
for k = 0.5:1:n_seeds
    plot([k k], [0.5 n_seeds+0.5], 'Color', gray, 'LineWidth', 0.12);
    plot([0.5 n_seeds+0.5], [k k], 'Color', gray, 'LineWidth', 0.12);
end; hold off; daspect([1 1 1]);
print(gcf, fullfile(out_root, 'FC_MDDvsBD_diff.png'), '-dpng', '-r200');
close(gcf);

fcsv = fullfile(out_root, 'FC_MDDvsBD_diff.csv');
fid = fopen(fcsv, 'w'); fprintf(fid, ',%s\n', strjoin(seed_names_sym, ','));
for i = 1:n_seeds; fprintf(fid, '%s,%s\n', seed_names_sym{i}, sprintf(',%.6f', Z_diff(i,:))); end
fclose(fid);
fprintf('  FC_MDDvsBD_diff.png + CSV\n');

%% ====== PART C: 统计表拷贝 ======
fprintf('\n===== 统计表 =====\n');
fs = fullfile(edge_stats_root, 'edge_permutation_stats.csv');
if exist(fs, 'file'); copyfile(fs, fullfile(out_root, 'FC_edge_permutation_stats.csv')); end
for m = {'ReHo', 'fALFF'}
    fs = fullfile(roi_stats_root, [m{1} '_roi_stats.csv']);
    if exist(fs, 'file'); copyfile(fs, fullfile(out_root, [m{1} '_roi_stats.csv'])); end
end
fprintf('  统计表已拷贝\n');

%% ====== PART D: ReHo / fALFF 柱状图（预览用；出版级做图推荐用 R: plot_stats.R）=====
fprintf('\n===== ReHo/fALFF 柱状图 =====\n');
for metric = {'ReHo', 'fALFF'}
    m = metric{1};
    fcsv = fullfile(roi_stats_root, [m '_roi_stats.csv']);
    if ~exist(fcsv, 'file'); continue; end
    T = readtable(fcsv);
    rois = T.ROI;
    mdd = T.MDD_mean;
    bd  = T.BD_mean;
    sig = T{:,4} < 0.05;  % 第 4 列 = p_FWE(max-stat)

    figure('Position', [100 100 1000 500], 'Visible', 'off');
    x = 1:length(rois);
    bar(x-0.2, mdd, 0.35, 'FaceColor', [0.2 0.4 0.8]);
    hold on; bar(x+0.2, bd, 0.35, 'FaceColor', [0.8 0.2 0.2]);
    for i = 1:length(rois)
        if sig(i); plot(x(i), max(mdd(i),bd(i))+0.02, 'k*', 'MarkerSize', 8); end
    end
    hold off;
    set(gca, 'XTick', 1:length(rois), 'XTickLabel', rois, 'XTickLabelRotation', 45);
    try ax = gca; ax.XAxis.TickLength = [0 0]; catch; end  % 去掉横轴短横线，保留纵轴
    box off; ylabel('Value'); title(sprintf('%s: MDD vs BD', m), 'FontSize', 12);
    legend({'MDD','BD'}, 'Location', 'best');
    print(gcf, fullfile(out_root, [m '_MDDvsBD_bar.png']), '-dpng', '-r200');
    close(gcf);
    fprintf('  %s_MDDvsBD_bar.png\n', m);
end

fprintf('\nDone! Output: %s\n', out_root);
fMRI_path('remove');
