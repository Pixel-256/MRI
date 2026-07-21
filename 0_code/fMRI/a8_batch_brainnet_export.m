%% a8_batch_brainnet_export.m
% 全脑球棍图 — MDD_mean + BD_mean
%
% 首次：BrainNet GUI → Load Surface+Node+Edge → 调参数 → Save Config
%   cfg 保存到 result/fMRI/FC/Figures/brainnet_cfg.mat
% 然后即可批处理

proj = project_root();
brainnet_path = fullfile(proj, 'toolbox', 'fMRI常用工具包', 'fMRI常用工具包', 'BrainNet');
addpath(brainnet_path);
addpath(fullfile(fileparts(mfilename('fullpath')), 'utils'));  % cmap_bwr

brainnet_data = fullfile(proj, 'result', 'fMRI', 'intermediate', 'BrainNet_Data');
out_dir = fullfile(proj, 'result', 'fMRI', 'FC', 'Figures');
cfg_file = fullfile(out_dir, 'brainnet_cfg.mat');
if ~exist(out_dir, 'dir'); mkdir(out_dir); end
if ~exist(cfg_file, 'file'); error('请先 GUI 调参数：BrainNet → Save Config'); end

surf = fullfile(brainnet_path, 'Data', 'SurfTemplate', 'BrainMesh_ICBM152.nv');

for g = {'MDD_mean', 'BD_mean'}
    grp = g{1};
    node_file = fullfile(brainnet_data, grp, [grp '.node']);
    edge_file = fullfile(brainnet_data, grp, [grp '_edge.edge']);
    out = fullfile(out_dir, [grp '_network.png']);
    if ~exist(out, 'file') && exist(node_file, 'file') && exist(edge_file, 'file')
        BrainNet_MapCfg(surf, node_file, edge_file, cfg_file, out);
        fprintf('  %s\n', grp);
    end
end

% %% 连接矩阵热图
% edge_dir = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc', 'FC_Analysis', 'EdgeFiles');
% labels = {'DLPFC_L','DLPFC_R','rACC','sgACC','Thai_L','Thai_R',...
%           'Amyg_L','Amyg_R','Ins_L','Ins_R','Hipp_L','Hipp_R',...
%           'mPFC','OFC_L','OFC_R','Precun','Aud_L','Aud_R',...
%           'Cau_L','Cau_R','PCC','NAcc'};
% for g = {'MDD_mean', 'BD_mean'}
%     grp = g{1};
%     f = fullfile(edge_dir, [grp '_edge.edge']);
%     if ~exist(f, 'file'); continue; end
%     out = fullfile(out_dir, [grp '_connectivity_heatmap.png']);
%     if exist(out, 'file'); continue; end
%     Z = load(f);
%     figure('Position', [100 100 600 550], 'Visible', 'off');
%     imagesc(Z, [-0.5 0.5]);
%     colormap(cmap_bwr); colorbar;
% %     title([grp ' 功能连接矩阵'], 'FontSize', 14);
%     set(gca, 'XTick', 1:22, 'XTickLabel', labels, 'XTickLabelRotation', 45);
%     set(gca, 'YTick', 1:22, 'YTickLabel', labels);
%     set(gca, 'FontSize', 8);
%     % 网格线（暖灰，混合红色）
%     gray = [0.75 0.7 0.65];
%     hold on;
%     for k = 0.5:1:22.5
%         plot([k k], [0.5 22.5], 'Color', gray, 'LineWidth', 0.12);
%         plot([0.5 22.5], [k k], 'Color', gray, 'LineWidth', 0.12);
%     end
%     hold off;
%     daspect([1 1 1]);
%     print(gcf, out, '-dpng', '-r200');
%     close(gcf);
%     fprintf('  热图 %s\n', grp);
% end
% 
% fprintf('\n输出: %s\n', out_dir);
