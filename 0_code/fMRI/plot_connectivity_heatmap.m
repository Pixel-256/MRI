%% plot_connectivity_heatmap.m
% 功能连接矩阵热图 — MDD_mean vs BD_mean
% .edge 文件 = 22×22 Fisher Z 连接矩阵

addpath(fullfile(fileparts(mfilename('fullpath')), 'utils'));
fMRI_path('add');

edge_dir = 'D:\MRI\result\fMRI_preproc\FC_Analysis\EdgeFiles';
out_dir = 'D:\MRI\result\BrainNet_Figures';
if ~exist(out_dir, 'dir'); mkdir(out_dir); end

seeds = {'DLPFC_L','DLPFC_R','ACC','sgACC','Thalamus_L','Thalamus_R',...
         'Amygdala_L','Amygdala_R','Insula_L','Insula_R',...
         'Hippocampus_L','Hippocampus_R','mPFC','OFC_L','OFC_R',...
         'Precuneus','Auditory_L','Auditory_R','Caudate_L','Caudate_R',...
         'PCC','NAcc_L'};
n = length(seeds);

% 短标签
labels = {'DLPFC_L','DLPFC_R','ACC','sgACC','Thai_L','Thai_R',...
          'Amyg_L','Amyg_R','Ins_L','Ins_R',...
          'Hipp_L','Hipp_R','mPFC','OFC_L','OFC_R',...
          'Precun','Aud_L','Aud_R','Cau_L','Cau_R',...
          'PCC','NAcc'};

for grp = {'MDD_mean', 'BD_mean'}
    grp_name = grp{1};
    edge_file = fullfile(edge_dir, [grp_name '_edge.edge']);

    if ~exist(edge_file, 'file'); continue; end

    % 读取 22×22 矩阵
    Z = load(edge_file);

    figure('Position', [100 100 600 550], 'Visible', 'off');

    imagesc(Z, [-0.5 0.5]);
    cmap = [0 0 0.4; 0 0 0.6; 0 0.2 0.8; 0 0.5 1; 0 0.8 0.8; 0.2 1 0.6; 0.6 1 0.2; 1 1 1];
    cmap = interp1(linspace(0,1,size(cmap,1)), cmap, linspace(0,1,64));
    colormap(cmap);
    colorbar;
    title([grp_name ' 功能连接矩阵 (Fisher Z)'], 'FontSize', 14);

    set(gca, 'XTick', 1:n, 'XTickLabel', labels, 'XTickLabelRotation', 45);
    set(gca, 'YTick', 1:n, 'YTickLabel', labels);
    set(gca, 'FontSize', 8);

    out_file = fullfile(out_dir, [grp_name '_connectivity_heatmap.png']);
    print(gcf, out_file, '-dpng', '-r200');
    close(gcf);
    fprintf('  %s\n', grp_name);
end

fprintf('\n输出: %s\n', out_dir);
fMRI_path('remove');
