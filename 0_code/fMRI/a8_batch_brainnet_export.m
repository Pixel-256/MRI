%% a8_batch_brainnet_export.m
% 全脑球棍图 — MDD_mean + BD_mean
%
% 首次：BrainNet GUI → Load Surface+Node+Edge → 调参数 → Save Config
%   cfg 保存到 D:\MRI\result\BrainNet_Figures\brainnet_cfg.mat
% 然后即可批处理

brainnet_path = 'D:\MRI\toolbox\fMRI常用工具包\fMRI常用工具包\BrainNet';
addpath(brainnet_path);

brainnet_data = 'D:\MRI\result\BrainNet_Data';
out_dir = 'D:\MRI\result\BrainNet_Figures';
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

fprintf('\n输出: %s\n', out_dir);
