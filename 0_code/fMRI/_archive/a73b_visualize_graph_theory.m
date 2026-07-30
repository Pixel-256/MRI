%% a73b_visualize_graph_theory.m
% 图论可视化 — 稀疏度曲线 / -log10(p) 柱状图 / Hub 重叠 / 模块热图 / BrainNet
% 依赖：BCT, SPM12, BrainNet, cmap_bwr
%
% 输入: a73a 生成的 GraphMetrics.mat + CorrelationMatrices.mat
% 输出: FC_GraphTheory/Figures/

addpath(fullfile(fileparts(mfilename('fullpath')), 'utils'));
proj = project_root();
addpath(fullfile(proj, 'toolbox', 'fMRI常用工具包', 'BCT'));
addpath(fullfile(proj, 'toolbox', 'fMRI常用工具包', 'fMRI常用工具包', 'BrainNet'));
fMRI_path('add');

gt_root = fullfile(proj, 'result', 'fMRI', 'intermediate', 'FC_GraphTheory');
fig_dir = fullfile(proj, 'result', 'fMRI', 'GraphTheory', 'Figures');
out_dir = fullfile(proj, 'result', 'fMRI', 'GraphTheory', 'Stats');
if ~exist(fig_dir, 'dir'); mkdir(fig_dir); end
if ~exist(out_dir, 'dir'); mkdir(out_dir); end

load(fullfile(gt_root, 'GraphMetrics.mat'), 'global_metrics', 'nodal_metrics', ...
     'global_auc', 'nodal_auc', 'sparsity_range', 'valid_subj');
load(fullfile(gt_root, 'CorrelationMatrices.mat'), 'corr_mats', 'group_label', 'subjects');

idx_mdd = find(group_label == 1); idx_bd = find(group_label == 2);
n_mdd = length(idx_mdd); n_bd = length(idx_bd);

%% AAL-90 标签
an = cell(90,1);
px = {'Precentral','Frontal_Sup','Frontal_Sup_Orb','Frontal_Mid','Frontal_Mid_Orb',...
      'Frontal_Inf_Oper','Frontal_Inf_Tri','Frontal_Inf_Orb','Rolandic_Oper','Supp_Motor_Area',...
      'Olfactory','Frontal_Sup_Medial','Frontal_Mid_Orb','Rectus','Insula',...
      'Cingulum_Ant','Cingulum_Mid','Cingulum_Post','Hippocampus','ParaHippocampal',...
      'Amygdala','Calcarine','Cuneus','Lingual','Occipital_Sup',...
      'Occipital_Mid','Occipital_Inf','Fusiform','Postcentral','Parietal_Sup',...
      'Parietal_Inf','SupraMarginal','Angular','Precuneus','Paracentral_Lobule',...
      'Caudate','Putamen','Pallidum','Thalamus','Heschl',...
      'Temporal_Sup','Temporal_Pole_Sup','Temporal_Mid','Temporal_Pole_Mid','Temporal_Inf'};
for i = 1:45; an{2*i-1} = [px{i} '_L']; an{2*i} = [px{i} '_R']; end

% 短标签
as = cell(90,1);
sp = {'PreCG','SFG','ORBsup','MFG','ORBmid','IFGoperc','IFGtriang','ORBinf','ROL','SMA',...
      'OLF','SFGmed','ORBsupmed','REC','INS','ACG','DCG','PCG','HIP','PHG',...
      'AMYG','CAL','CUN','LING','SOG','MOG','IOG','FFG','PoCG','SPG',...
      'IPL','SMG','ANG','PCUN','PCL','CAU','PUT','PAL','THA','HES',...
      'STG','TPOsup','MTG','TPOmid','ITG'};
for i = 1:45; as{2*i-1} = [sp{i} '.L']; as{2*i} = [sp{i} '.R']; end

% 模块定义
mod_b = [0 30 36 42 56 70 78 90];
mod_n = {'Frontal','Cingulate','MedTemp','Occipital','Parietal','Subcortical','Temporal'};
mod_c = [0.85 0.85 0.95; 0.90 0.85 0.80; 0.85 0.92 0.85; ...
         0.92 0.88 0.82; 0.88 0.92 0.88; 0.92 0.85 0.90; 0.85 0.88 0.92];

clr = [0.2 0.4 0.8; 0.8 0.2 0.2];

%% ====== 1. 稀疏度曲线（拆分为 6 张独立图）=====
fprintf('===== 1. 稀疏度曲线 =====\n');
gf = {'C','L','Eg','Eloc','DC','sigma'};
gl = {'Clustering (C)','Path Length (L)','Global Efficiency (Eg)',...
      'Local Efficiency (Eloc)','Degree Centrality (DC)','Small-Worldness (\sigma)'};
for f = 1:6
    d = global_metrics.(gf{f});
    mm = mean(d(idx_mdd,:),1,'omitnan'); bm = mean(d(idx_bd,:),1,'omitnan');
    ms = std(d(idx_mdd,:),0,1,'omitnan')/sqrt(n_mdd);
    bs = std(d(idx_bd,:),0,1,'omitnan')/sqrt(n_bd);
    figure('Position',[100 100 500 400],'Visible','off');
    fill([sparsity_range fliplr(sparsity_range)],[mm+ms fliplr(mm-ms)],clr(1,:),'FaceAlpha',0.2,'EdgeColor','none'); hold on;
    fill([sparsity_range fliplr(sparsity_range)],[bm+bs fliplr(bm-bs)],clr(2,:),'FaceAlpha',0.2,'EdgeColor','none');
    plot(sparsity_range,mm,'o-','Color',clr(1,:),'LineWidth',2,'MarkerSize',4);
    plot(sparsity_range,bm,'s-','Color',clr(2,:),'LineWidth',2,'MarkerSize',4);
    xlabel('Sparsity'); ylabel(gl{f}); box off; set(gca,'TickLength',[0 0]);
    h1=plot(nan,nan,'o-','Color',clr(1,:)); h2=plot(nan,nan,'s-','Color',clr(2,:));
    legend([h1 h2],{'MDD','BD'},'Location','best');
    print(gcf,fullfile(fig_dir,['Sparsity_' gf{f} '.png']),'-dpng','-r200'); close(gcf);
    fprintf('  Sparsity_%s.png\n', gf{f});
end

%% ====== 2. 节点 -log10(p) 柱状图（拆分为 4 张独立图）=====
% 使用未校正 p 值（p_FWE 在 4 被试下全 ≈1），颜色按 t 值方向
fprintf('===== 2. 节点 -log10(p) 柱状图 =====\n');
fn = {'C_i','Ne_i','Eloc_i','DC_i'};
fl = {'Clustering(C_i)','NodalEfficiency(Ne)','LocalEfficiency(Eloc_i)','DegreeCentrality(DC_i)'};
ft = {'Clustering (C_i)','Nodal Efficiency (Ne)','Local Efficiency (Eloc_i)','Degree Centrality (DC_i)'};
Tp = readtable(fullfile(gt_root,'GraphTheory_nodal_stats.csv'),'VariableNamingRule','preserve');

% 统一 y 轴：取所有指标的最大 -log10(p)
all_lp = zeros(90,4);
for fi = 1:4
    idx = strcmp(Tp.Metric, fl{fi});
    pv = Tp.p_uncorrected(idx);
    pv(isnan(pv)) = 1; pv = min(max(pv, 1e-6), 1);
    all_lp(:,fi) = -log10(pv);
end
ymax = max(all_lp(:)) * 1.5;
if ymax < 2; ymax = 2; end
thr = -log10(0.05);

clr_pos = [0.82 0.18 0.14];  % 红 = 显著
clr_gray = [0.6 0.6 0.6];    % 灰 = 不显著

for fi = 1:4
    idx = strcmp(Tp.Metric, fl{fi});
    pv = Tp.p_uncorrected(idx);
    pv(isnan(pv)) = 1; pv = min(max(pv, 1e-6), 1);
    lp = -log10(pv);
    sig = lp > thr & isfinite(lp);

    % 着色：显著=红，不显著=灰
    bar_colors = repmat(clr_gray, 90, 1);
    bar_colors(sig, :) = repmat(clr_pos, sum(sig), 1);

    figure('Position',[100 100 900 500],'Visible','off');
    b = bar(lp, 'FaceColor', 'flat', 'BarWidth', 1, ...
        'EdgeColor', [0.2 0.2 0.2], 'LineWidth', 0.5);
    b.CData = bar_colors; hold on;

    yline(thr, '--', 'p=0.05', 'Color', [0.3 0.3 0.3], 'LineWidth', 0.8, ...
        'LabelHorizontalAlignment', 'left');
    xlim([0.5 90.5]); ylim([0 ymax]);
    ylabel('-log_{10}(p)'); title(ft{fi}, 'FontSize', 12);
    box off; set(gca, 'TickLength', [0 0]);

    % 底部模块色条
    for mi = 1:7
        xl = mod_b(mi)+0.5; xr = mod_b(mi+1)+0.5;
        patch([xl xr xr xl], [0 0 ymax*0.025 ymax*0.025], mod_c(mi,:), ...
            'EdgeColor', 'none', 'FaceAlpha', 0.3);
    end

    % Top 20 柱体正上方标名称
    [~, top_idx] = sort(lp, 'descend');
    top20 = top_idx(1:min(20, length(top_idx)));
    for r = top20'
        if lp(r) > 0.1  % 避免标接近零的柱
            text(r, lp(r)*1.05, as{r}, 'FontSize', 6, ...
                'Color', 'k', 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
        end
    end

    print(gcf, fullfile(fig_dir, ['NodalLogp_' fn{fi} '.png']), '-dpng', '-r200');
    close(gcf);
    fprintf('  NodalLogp_%s.png\n', fn{fi});
end

%% ====== 3. Hub 重叠图 ======
fprintf('===== 3. Hub 重叠图 =====\n');
dc_m = mean(nodal_auc.DC_i(:,idx_mdd),2,'omitnan');
dc_b = mean(nodal_auc.DC_i(:,idx_bd),2,'omitnan');
nh = max(1,round(90*0.1));
[~,rm] = sort(dc_m,'descend'); [~,rb] = sort(dc_b,'descend');
hm = rm(1:nh); hb = rb(1:nh);
shared = intersect(hm,hb); om = setdiff(hm,hb); ob = setdiff(hb,hm);

[da, si] = sort((dc_m+dc_b)/2,'descend');
bc = repmat([0.7 0.7 0.7],90,1);
for i = 1:90
    r = si(i);
    if ismember(r,shared); bc(i,:)=[0.5 0.2 0.8]; end
    if ismember(r,om); bc(i,:)=[0.2 0.4 0.8]; end
    if ismember(r,ob); bc(i,:)=[0.8 0.2 0.2]; end
end
figure('Position',[100 100 1200 500],'Visible','off');
b = bar(da,'FaceColor','flat','BarWidth',1,'EdgeColor',[0.2 0.2 0.2],'LineWidth',0.3); b.CData = bc; hold on;
% 图例
h_s = bar(nan,nan,'FaceColor',[0.5 0.2 0.8]); h_m = bar(nan,nan,'FaceColor',[0.2 0.4 0.8]); h_b = bar(nan,nan,'FaceColor',[0.8 0.2 0.2]);
lgd = legend([h_s h_m h_b],{'Shared Hub','MDD-specific','BD-specific'},'Location','best');
lgd.Box = 'off'; lgd.Color = 'none';
delete([h_s h_m h_b]);
% Top 20 柱体内部靠近上极标名称（竖置，显式坐标定位）
n_label = min(20, 90);
for i = 1:n_label
    cx = i;                     % 柱体中心 x（bar 默认整数索引）
    cy = da(i) * 0.90;          % 柱体 88% 高度
    text('Position', [cx, cy, 0], 'String', as{si(i)}, ...
        'Rotation', 90, 'FontSize', 6, 'Color', 'k', ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle');
end
xlim([0.5 90.5]); ylabel('Degree Centrality (AUC)'); box off;
set(gca,'TickLength',[0 0]);  % 去掉刻度短横线
title(sprintf('Hub Overlap (top %d%% DC): %d shared, %d MDD-only, %d BD-only',10,length(shared),length(om),length(ob)),'FontSize',11);
print(gcf,fullfile(fig_dir,'Hub_overlap.png'),'-dpng','-r200'); close(gcf);

%% ====== 4. 模块排序热图（拆分为 3 张独立图）=====
fprintf('===== 4. 模块排序热图 =====\n');
zm = zeros(90,90); zb = zeros(90,90);
for s = idx_mdd'; Z = corr_mats(:,:,s); Z(1:91:end)=0; zm = zm + Z; end  % 保留负值
for s = idx_bd';  Z = corr_mats(:,:,s); Z(1:91:end)=0; zb = zb + Z; end
zm = zm/n_mdd; zb = zb/n_bd; zd = zm - zb;

% 模块排序
mod_names = {'Frontal','Cingulate','MedTemporal','Occipital','Parietal','Subcortical','Temporal'};
mod_ranges = {1:30, 31:36, 37:42, 43:56, 57:70, 71:78, 79:90};
mod_order = [mod_ranges{:}];
mb = cumsum([30 6 6 14 14 8 12]);

zm_r = zm(mod_order,mod_order); zb_r = zb(mod_order,mod_order); zd_r = zd(mod_order,mod_order);
% 统一对称色轴 [-1, 1]
clim = 2;  % Fisher Z 对称色轴 [-2, 2]

datasets = {zm_r, zb_r, zd_r};
titles = {'MDD Mean FC (Fisher Z)','BD Mean FC (Fisher Z)','MDD - BD (Fisher Z)'};
fnames = {'FC_ModularHeatmap_MDD','FC_ModularHeatmap_BD','FC_ModularHeatmap_Diff'};

for p = 1:3
    figure('Position',[100 100 700 600],'Visible','off');
    imagesc(datasets{p}, [-clim clim]); colormap(cmap_bwr); colorbar;
    title(titles{p},'FontSize',12); axis square; hold on;
    for b = mb(1:end-1)
        xline(b+0.5,'Color',[0.3 0.3 0.3],'LineWidth',1);
        yline(b+0.5,'Color',[0.3 0.3 0.3],'LineWidth',1);
    end
    mc = [0 mb]; mc = (mc(1:end-1)+mc(2:end))/2+0.5;
    set(gca,'XTick',mc,'XTickLabel',mod_names,'XTickLabelRotation',45,'FontSize',8);
    set(gca,'YTick',mc,'YTickLabel',mod_names,'FontSize',8);
    print(gcf,fullfile(fig_dir,[fnames{p} '.png']),'-dpng','-r200'); close(gcf);
    fprintf('  %s.png\n', fnames{p});
end

%% ====== 5. BrainNet 皮层渲染（仅显著节点） ======
fprintf('===== 5. BrainNet 皮层渲染 =====\n');
% 读取统计结果，找到至少一个指标 p<0.05 的节点
Tn = readtable(fullfile(gt_root,'GraphTheory_nodal_stats.csv'),'VariableNamingRule','preserve');
metrics = {'Clustering(C_i)','NodalEfficiency(Ne)','LocalEfficiency(Eloc_i)','DegreeCentrality(DC_i)'};
sig_nodes = false(90,1);
for mi = 1:length(metrics)
    pv = Tn.p_uncorrected(strcmp(Tn.Metric, metrics{mi}));
    sig_nodes = sig_nodes | (pv < 0.05);
end
sig_idx = find(sig_nodes);
fprintf('  显著节点: %d/90\n', length(sig_idx));

if length(sig_idx) < 2
    fprintf('  ⚠ 显著节点太少，跳过 BrainNet 渲染\n');
else
    % AAL-90 坐标
    fid = fopen(fullfile(proj, 'toolbox', 'fMRI常用工具包', 'fMRI常用工具包', ...
                         'BrainNet', 'Data', 'ExampleFiles', 'AAL90', 'Node_AAL90.node'), 'r');
    fgetl(fid); coords = zeros(90,3);
    for i = 1:90; C = textscan(fgetl(fid),'%f%f%f%f%f%s'); coords(i,:)=[C{1} C{2} C{3}]; end
    fclose(fid);

    bn_dir = fullfile(gt_root,'BrainNet_Data');
    if ~exist(bn_dir,'dir'); mkdir(bn_dir); end

    % 显著节点的 t 值、效应量、坐标、标签
    t_dc = Tn.T_obs(strcmp(Tn.Metric, 'DegreeCentrality(DC_i)'));  % 有符号 t 值
    d_dc = abs(Tn.Cohen_d(strcmp(Tn.Metric, 'DegreeCentrality(DC_i)')));
    t_ne = Tn.T_obs(strcmp(Tn.Metric, 'NodalEfficiency(Ne)'));    % 有符号 t 值
    d_ne = abs(Tn.Cohen_d(strcmp(Tn.Metric, 'NodalEfficiency(Ne)')));
    for v = 1:2
        if v==1; tv=t_dc; dv=d_dc; nm='DC'; else; tv=t_ne; dv=d_ne; nm='Ne'; end
        nf = fullfile(bn_dir,['AAL90_sig_' nm '.node']);
        fid = fopen(nf,'w'); fprintf(fid,'#AAL90 sig %s\n',nm);
        for i = 1:length(sig_idx)
            r = sig_idx(i);
            fprintf(fid,'%.2f\t%.2f\t%.2f\t%.4f\t%.4f\t%s\n', ...
                coords(r,1), coords(r,2), coords(r,3), tv(r), dv(r)*3+0.5, as{r});
        end
        fclose(fid);
    end

    % 边文件（仅显著节点子矩阵 + 阈值）
    for g = 1:2
        if g==1; grp='MDD'; idx=idx_mdd; else; grp='BD'; idx=idx_bd; end
        Z = mean(corr_mats(:,:,idx),3,'omitnan'); Z(1:91:end)=0; Z(Z<0)=0;
        Z_sub = Z(sig_idx, sig_idx);
        % 阈值：仅保留 top 40% 的连接
        vals = triu(Z_sub, 1); vals = vals(vals > 0);
        if ~isempty(vals)
            thr = prctile(vals, 60);
            Z_sub(Z_sub < thr) = 0;
        end
        ef = fullfile(bn_dir,[grp '_AAL90_sig_edge.edge']);
        fid = fopen(ef,'w');
        for i = 1:size(Z_sub,1)
            fprintf(fid,'%s\n',sprintf('%.6f\t',Z_sub(i,:)));
        end
        fclose(fid);
    end

    % cfg — 由用户在 GUI 中保存
    cfg_file = fullfile(fig_dir,'brainnet_aal90_cfg.mat');
    if ~exist(cfg_file,'file')
        fprintf('  ⚠ 请在 BrainNet GUI 中加载文件后 Save Config:\n');
        fprintf('    Surface: BrainMesh_ICBM152.nv\n');
        fprintf('    Node: AAL90_sig_DC.node (or _Ne.node)\n');
        fprintf('    Edge: MDD_AAL90_sig_edge.edge\n');
        fprintf('    调好视角 → Save Config → %s\n', cfg_file);
        fprintf('    然后重新运行 a73b 即可出图\n');
    else
        surf = fullfile(proj, 'toolbox', 'fMRI常用工具包', 'fMRI常用工具包', ...
                         'BrainNet', 'Data', 'SurfTemplate', 'BrainMesh_ICBM152.nv');
        for v = 1:2
            if v==1; nid='DC'; else; nid='Ne'; end
            nf = fullfile(bn_dir,['AAL90_sig_' nid '.node']);
            for g = 1:2
                if g==1; grp='MDD'; else; grp='BD'; end
                ef = fullfile(bn_dir,[grp '_AAL90_sig_edge.edge']);
                out = fullfile(fig_dir,['BrainNet_sig_' nid '_' grp '.png']);
                try
                    BrainNet_MapCfg(surf, nf, ef, cfg_file, out);
                    fprintf('  %s\n',out);
                catch ME
                    fprintf('  渲染失败: %s\n', ME.message);
                end
            end
        end
    end
end

% CSV 到 Stats/
for fn = {'GraphTheory_global_stats.csv','GraphTheory_nodal_stats.csv'}
    src = fullfile(gt_root,fn{1});
    if exist(src,'file'); copyfile(src,fullfile(out_dir,fn{1})); end
end

fprintf('\n✅ a73b 可视化完成！输出: %s\n', fig_dir);
fMRI_path('remove');
