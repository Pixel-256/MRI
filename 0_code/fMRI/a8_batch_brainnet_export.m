%% a8_batch_brainnet_export.m
% 出图：MDD_mean + BD_mean 全脑皮层图 + 全脑球棍图
%
% 首次：先 GUI 调参数，Save Config
%   >> BrainNet
%   % 加载 Surface + Volume/Node/Edge 随便一个
%   % 调好阈值/色标/视角
%   % Option → Save Config → D:\MRI\result\BrainNet_cfg.mat
%   % 关掉 GUI
%
% 然后即可批处理：
%   >> a8_batch_brainnet_export

brainnet_path = 'D:\MRI\toolbox\fMRI常用工具包\fMRI常用工具包\BrainNet';
addpath(brainnet_path);

brainnet_data = 'D:\MRI\result\BrainNet_Data';
out_dir = 'D:\MRI\result\BrainNet_Figures';
cfg_file = 'D:\MRI\result\BrainNet_cfg.mat';
if ~exist(out_dir, 'dir'); mkdir(out_dir); end
if ~exist(cfg_file, 'file'); error('请先 GUI 调参数保存配置：BrainNet → Option → Save Config'); end

surf = fullfile(brainnet_path, 'Data', 'SurfTemplate', 'BrainMesh_ICBM152.nv');

for g = {'MDD_mean', 'BD_mean'}
    grp = g{1};

    %% 全脑皮层图
    vol = fullfile(brainnet_data, grp, [grp '_wzFC_sgACC.nii']);
    out1 = fullfile(out_dir, [grp '_cortex.png']);
    if ~exist(out1, 'file') && exist(vol, 'file')
        BrainNet_MapCfg(surf, vol, cfg_file, out1);
        fprintf('  皮层 %s\n', grp);
    end

    %% 全脑球棍图
    node_file = fullfile(brainnet_data, grp, [grp '.node']);
    edge_file = fullfile(brainnet_data, grp, [grp '_edge.edge']);
    out2 = fullfile(out_dir, [grp '_network.png']);
    if ~exist(out2, 'file') && exist(node_file, 'file') && exist(edge_file, 'file')
        BrainNet_MapCfg(surf, node_file, edge_file, cfg_file, out2);
        fprintf('  球棍 %s\n', grp);
    end
end

fprintf('\n输出: %s\n', out_dir);
