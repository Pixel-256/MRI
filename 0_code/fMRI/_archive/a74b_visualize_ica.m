%% a74b_visualize_ica.m
% Pipeline 4 — ICA 可视化
%
% 输入: a74 产出的 MDD_BD_ICA_results.mat
% 输出: result/fMRI/ICA/Figures/

fMRI_path('add');
proj = project_root();
spm('defaults','FMRI');
addpath(fullfile(proj, 'toolbox', 'fMRI常用工具包', 'fMRI常用工具包', 'BrainNet'));
addpath(fullfile(proj, 'toolbox', 'fMRI常用工具包', 'fMRI常用工具包', 'BrainNet', 'BrainNet_spm12_files'));

ica_root  = fullfile(proj, 'result', 'fMRI', 'intermediate', 'ICA');
fig_out   = fullfile(proj, 'result', 'fMRI', 'ICA', 'Figures');
stats_out = fullfile(proj, 'result', 'fMRI', 'ICA', 'Stats');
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
    title(titles{p},'FontSize',12); axis square; hold on;
    xlabel('Component'); ylabel('Component');
    % 网格灰线
    gray = [0.7 0.7 0.7];
    for k = 0.5:1:n_comp
        plot([k k], [0.5 n_comp+0.5], 'Color', gray, 'LineWidth', 0.15);
        plot([0.5 n_comp+0.5], [k k], 'Color', gray, 'LineWidth', 0.15);
    end; hold off;
    set(gca, 'TickLength', [0 0]);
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

%% ====== 3. 成分空间图（BrainNet 皮层渲染） ======
fprintf('===== 3. 成分 BrainNet 皮层渲染 =====\n');
% 选择 DMN 候选成分（低频功率最高的 3 个）
[~, rank_lf] = sort(lf_ratio, 'descend');
show_comps = rank_lf(1:min(3, n_comp));

surf = fullfile(proj, 'toolbox', 'fMRI常用工具包', 'fMRI常用工具包', 'BrainNet', 'Data', 'SurfTemplate', 'BrainMesh_ICBM152.nv');
cfg_file = fullfile(proj, 'result', 'fMRI', 'FC', 'Figures', 'brainnet_cortex_cfg.mat');
if ~exist(cfg_file, 'file')
    fprintf('  ⚠ BrainNet cfg 不存在，请先在 FC GUI 中保存: %s\n', cfg_file);
else
    % 用 agg 成分图获取 NIfTI header
    ref_nii = fullfile(ica_root, 'MDD_BD_ICA_agg__component_ica_.nii');
    Vref = spm_vol([ref_nii, ',1']);
    tmp_nii = fullfile(ica_root, '_tmp_comp.nii');
    for ci = 1:length(show_comps)
        c = show_comps(ci);
        Vout = Vref;
        Vout.fname = tmp_nii;
        Vout.dt = [16 0];
        spm_write_vol(Vout, comp_3d(:,:,:,c));
        out = fullfile(fig_out, sprintf('ICA_cortex_%s.png', comp_label{c}));
        try
            BrainNet_MapCfg(surf, tmp_nii, cfg_file, out);
            fprintf('  %s\n', out);
        catch ME
            fprintf('  渲染失败 IC%d: %s\n', c, ME.message);
        end
        delete(tmp_nii);
    end
    clear tmp_nii Vref Vout;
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
