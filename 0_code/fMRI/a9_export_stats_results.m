%% a9_export_stats_results.m
% 统计结果汇总 -> CSV + 热图
%   输入: a71_edge_permutation + a72b_roi_permutation

addpath(fullfile(fileparts(mfilename('fullpath')), 'utils'));
fMRI_path('add');

result_root = 'D:\MRI\result\fMRI_preproc';
edge_dir = fullfile(result_root, 'FC_Analysis', 'EdgeFiles');
edge_stats_root = 'D:\MRI\result\FC_EdgeStats';
roi_stats_root = 'D:\MRI\result\FC_ReHo_fALFF_ROIStats';
out_root = 'D:\MRI\result\Stats_Export';
if ~exist(out_root, 'dir'); mkdir(out_root); end

seed_names_sym = {'DLPFC_L','Thalamus_L','Amygdala_L','Insula_L','Hippocampus_L','OFC_L','Auditory_L','Caudate_L','NAcc_L',...
                  'ACC','sgACC','mPFC','Precuneus','PCC',...
                  'DLPFC_R','Thalamus_R','Amygdala_R','Insula_R','Hippocampus_R','OFC_R','Auditory_R','Caudate_R'};
left_n = 9; mid_line = left_n + 0.5; n_seeds = 22;

%% ====== PART A: FC 连接矩阵热图 ======
fprintf('\n===== FC 连接矩阵 =====\n');
for grp = {'MDD_mean', 'BD_mean'}
    g = grp{1};
    f = fullfile(edge_dir, [g '_edge.edge']);
    if ~exist(f, 'file'); continue; end

    Z = load(f);
    % 重排 左->中->右
    orig = {'DLPFC_L','DLPFC_R','ACC','sgACC','Thalamus_L','Thalamus_R','Amygdala_L','Amygdala_R',...
            'Insula_L','Insula_R','Hippocampus_L','Hippocampus_R','mPFC','OFC_L','OFC_R',...
            'Precuneus','Auditory_L','Auditory_R','Caudate_L','Caudate_R','PCC','NAcc_L'};
    [~, idx] = ismember(seed_names_sym, orig);
    Z = Z(idx, idx);

    fcsv = fullfile(out_root, ['FC_' g '_edge.csv']);
    fid = fopen(fcsv, 'w'); fprintf(fid, ',%s\n', strjoin(seed_names_sym, ','));
    for i = 1:n_seeds; fprintf(fid, '%s,%s\n', seed_names_sym{i}, sprintf(',%.6f', Z(i,:))); end
    fclose(fid);
    fprintf('  FC_%s_edge.csv\n', g);

    figure('Position', [100 100 650 550], 'Visible', 'off');
    imagesc(Z, [-1 1]); colormap(cmap_bwr); colorbar;
    title(sprintf('%s: FC connectivity (Fisher Z)', g), 'FontSize', 12);
    set(gca, 'XTick', 1:n_seeds, 'XTickLabel', seed_names_sym, 'XTickLabelRotation', 45);
    set(gca, 'YTick', 1:n_seeds, 'XTickLabel', seed_names_sym, 'FontSize', 8);
    gray = [0.75 0.7 0.65]; hold on;
    for k = 0.5:1:n_seeds
        plot([k k], [0.5 n_seeds+0.5], 'Color', gray, 'LineWidth', 0.12);
        plot([0.5 n_seeds+0.5], [k k], 'Color', gray, 'LineWidth', 0.12);
    end
    hold off; daspect([1 1 1]);
    print(gcf, fullfile(out_root, ['FC_' g '_connectivity.png']), '-dpng', '-r200');
    close(gcf);
end

%% ====== PART B: FC edge 置换检验结果 ======
fprintf('\n===== FC edge 置换检验 =====\n');
f = fullfile(edge_stats_root, 'edge_permutation_stats.csv');
if exist(f, 'file')
    copyfile(f, fullfile(out_root, 'FC_edge_permutation_stats.csv'));
    fprintf('  FC_edge_permutation_stats.csv\n');
else
    fprintf('  未找到 edge_permutation_stats.csv，请先跑 a71_edge_permutation\n');
end

%% ====== PART C: ReHo / fALFF ROI 置换检验结果 ======
for metric = {'ReHo', 'fALFF'}
    m = metric{1};
    fprintf('\n===== %s ROI stats =====\n', m);
    f = fullfile(roi_stats_root, [m '_roi_stats.csv']);
    if exist(f, 'file')
        copyfile(f, fullfile(out_root, [m '_roi_stats.csv']));
        fprintf('  %s_roi_stats.csv\n', m);
    else
        fprintf('  未找到，请先跑 a72b_roi_permutation\n');
    end
end

fprintf('\nDone! Output: %s\n', out_root);
fMRI_path('remove');
