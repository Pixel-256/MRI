%% a74b_visualize_ica.m
% Pipeline 4 — ICA 可视化
%
% 输入: a74 产出的 MDD_BD_ICA_results.mat
% 输出: result/fMRI/ICA/Figures/

fMRI_path('add');
spm('defaults','FMRI');

ica_root  = 'D:\MRI\result\fMRI\intermediate\ICA';
fig_out   = 'D:\MRI\result\fMRI\ICA\Figures';
stats_out = 'D:\MRI\result\fMRI\ICA\Stats';
if ~exist(fig_out,'dir'); mkdir(fig_out); end

load(fullfile(ica_root, 'MDD_BD_ICA_results.mat'), ...
    'comp_3d','mask3d','subj_tc','fnc_mdd','fnc_bd','fnc_diff',...
    'fnc_t','p_fwe','fnc_d','comp_label','dmn_corr','lf_ratio',...
    'subjects','groups');

mdd_idx = find(strcmp(groups,'MDD'));
bd_idx  = find(strcmp(groups,'BD'));
n_comp  = size(comp_3d, 4);

% 色图
cmap_pos = [0 0.45 0.74; 0.9 0.9 0.9; 0.8 0.2 0.1];
bwr = @() cmap_bwr;

%% ====== 1. FNC 热图（MDD / BD / Diff） ======
fprintf('===== 1. FNC 热图 =====\n');
clim = 1;
datasets = {fnc_mdd, fnc_bd, fnc_diff};
titles   = {'MDD FNC (Fisher Z)', 'BD FNC (Fisher Z)', 'MDD - BD FNC'};
fnames   = {'FNC_heatmap_MDD', 'FNC_heatmap_BD', 'FNC_heatmap_Diff'};

for p = 1:3
    d = datasets{p};
    d(1:n_comp+1:end) = 0;  % 对角线置 0（自相关无意义）
    figure('Position',[100 100 650 550],'Visible','off');
    imagesc(d, [-clim clim]); colormap(bwr()); colorbar;
    title(titles{p},'FontSize',12); axis square;
    xlabel('Component'); ylabel('Component');
    print(gcf, fullfile(fig_out, [fnames{p} '.png']), '-dpng', '-r200');
    close(gcf);
    fprintf('  %s.png\n', fnames{p});
end

%% ====== 2. FNC 差异柱状图 ======
fprintf('===== 2. FNC 差异柱状图 =====\n');
% 提取所有唯一连接的上三角值
edges = n_comp*(n_comp-1)/2;
diff_vals = zeros(edges, 1);
p_vals    = zeros(edges, 1);
ei = 0;
for i = 1:n_comp-1
    for j = i+1:n_comp
        ei = ei + 1;
        diff_vals(ei) = fnc_diff(i,j);
        p_vals(ei) = p_fwe(i,j);
    end
end

% 按差异排序
[sorted_diff, si] = sort(abs(diff_vals), 'descend');
sorted_edges = zeros(edges, 2);
for k = 1:edges
    [i,j] = find(triu(ones(n_comp),1)');
    sorted_edges(k,:) = [i(si(k)), j(si(k))];
end

% 仅显示 Top 20
n_show = min(20, edges);
figure('Position',[100 100 1000 450],'Visible','off');
x = 1:n_show;
bar(x, diff_vals(si(1:n_show)), 'FaceColor', [0.4 0.4 0.8], 'EdgeColor', 'k', 'BarWidth', 0.7);
hold on;
% 标记 p_FWE<0.05 的用星号
for k = 1:n_show
    if p_vals(si(k)) < 0.05
        plot(k, diff_vals(si(k))*1.15, 'k*', 'MarkerSize', 10);
    end
end
xlabel('Edge Rank'); ylabel('MDD - BD (Fisher Z)');
title('Top 20 FNC Differences'); box off;
set(gca, 'TickLength', [0 0]);
xticks(x); xticklabels(arrayfun(@(k) sprintf('%d-%d', sorted_edges(k,1), sorted_edges(k,2)), 1:n_show, 'UniformOutput', false));
xtickangle(45);
yline(0, '--', 'Color', [0.5 0.5 0.5]);
print(gcf, fullfile(fig_out, 'FNC_diff_bar.png'), '-dpng', '-r200');
close(gcf);
fprintf('  FNC_diff_bar.png\n');

%% ====== 3. 成分空间图（ axial 切片） ======
fprintf('===== 3. 成分空间图 =====\n');
% 选择 DMN 候选成分（低频功率最高的 3 个）
[~, rank_lf] = sort(lf_ratio, 'descend');
show_comps = rank_lf(1:min(6, n_comp));

% 确定切片范围（z 方向）
n_slices = 8;
z_step = floor(size(comp_3d, 3) / (n_slices + 1));
z_slices = z_step:z_step:size(comp_3d, 3)-z_step;

for ci = 1:length(show_comps)
    c = show_comps(ci);
    figure('Position',[100 100 1200 400],'Visible','off');
    for zi = 1:length(z_slices)
        subplot(2, ceil(length(z_slices)/2), zi);
        slice = comp_3d(:,:,z_slices(zi),c)';
        % 翻转上下
        slice = flipud(slice);
        imagesc(slice, [-3 3]); colormap(bwr()); axis off; axis equal;
        title(sprintf('z=%d', z_slices(zi)), 'FontSize', 8);
    end
    sgtitle(sprintf('Component %s (LF_ratio=%.3f)', comp_label{c}, lf_ratio(c)), 'FontSize', 12);
    print(gcf, fullfile(fig_out, sprintf('ICA_comp_%s_axial.png', comp_label{c})), '-dpng', '-r200');
    close(gcf);
    fprintf('  ICA_comp_%s_axial.png\n', comp_label{c});
end

%% ====== 4. 成分频谱图 ======
fprintf('===== 4. 成分频谱图 =====\n');
TR_sec = 0.9;
nfft = 2^nextpow2(590);
f = (0:nfft-1)/nfft * (1/TR_sec);
f_idx = f <= 0.25;

for ci = 1:min(6, length(show_comps))
    c = show_comps(ci);
    figure('Position',[100 100 500 350],'Visible','off');
    tc_mean = squeeze(mean(subj_tc(:, c, :), 1));
    tc_fft = abs(fft(tc_mean, nfft));
    tc_fft = tc_fft / max(tc_fft);
    plot(f(f_idx), tc_fft(f_idx), 'k-', 'LineWidth', 1.5); hold on;
    % 标 0.01-0.08 Hz 频带
    xline(0.01, '--b', 'LineWidth', 0.5);
    xline(0.08, '--b', 'LineWidth', 0.5);
    xlabel('Frequency (Hz)'); ylabel('Normalized Power');
    title(sprintf('%s Spectrum (LF=%.2f%%)', comp_label{c}, lf_ratio(c)*100));
    box off; set(gca, 'TickLength', [0 0]);
    print(gcf, fullfile(fig_out, sprintf('ICA_comp_%s_spectrum.png', comp_label{c})), '-dpng', '-r200');
    close(gcf);
    fprintf('  ICA_comp_%s_spectrum.png\n', comp_label{c});
end

%% ====== 5. FNC 网络模块热图 ======
fprintf('===== 5. FNC 网络模块热图 =====\n');
% 按低频功率排序成分（高 LF → DMN-like，低 LF → noise）
[~, sort_idx] = sort(lf_ratio, 'descend');
fnc_sorted = fnc_diff(sort_idx, sort_idx);
fnc_sorted(1:n_comp+1:end) = 0;  % 对角线置 0

figure('Position',[100 100 650 550],'Visible','off');
imagesc(fnc_sorted, [-0.5 0.5]); colormap(bwr()); colorbar;
title('FNC Diff sorted by LF Power', 'FontSize', 12);
xlabel('Component (sorted)'); ylabel('Component (sorted)');
axis square;
print(gcf, fullfile(fig_out, 'FNC_sorted_heatmap.png'), '-dpng', '-r200');
close(gcf);
fprintf('  FNC_sorted_heatmap.png\n');

%% ====== 保存统计图到 Stats/ ======
% FNC p_FWE 矩阵
fid = fopen(fullfile(stats_out, 'ICA_FNC_pfwe_matrix.csv'), 'w');
hdr = sprintf('IC%02d,', 1:n_comp);
fprintf(fid, ',%s\n', hdr(1:end-1));
for i = 1:n_comp
    fprintf(fid, 'IC%02d,%s\n', i, sprintf('%.6f,', p_fwe(i,:)));
end
fclose(fid);

fprintf('\n✅ a74b 可视化完成！输出: %s\n', fig_out);
