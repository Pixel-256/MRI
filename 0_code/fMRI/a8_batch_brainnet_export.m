%% a8_batch_brainnet_export.m
% 全脑皮层图 + 全脑球棍图 — MDD_mean vs BD_mean

brainnet_path = 'D:\MRI\toolbox\fMRI常用工具包\fMRI常用工具包\BrainNet';
addpath(brainnet_path);
addpath(fullfile(fileparts(mfilename('fullpath')), 'utils'));  % BrainNet_MapCfg_v2

brainnet_data = 'D:\MRI\result\BrainNet_Data';
out_dir = 'D:\MRI\result\BrainNet_Figures';
if ~exist(out_dir, 'dir'); mkdir(out_dir); end

surf = fullfile(brainnet_path, 'Data', 'SurfTemplate', 'BrainMesh_ICBM152.nv');

%% 统一配置
cfg_file = fullfile(out_dir, 'brainnet_cfg.mat');
if ~exist(cfg_file, 'file')
    EC = struct();
    EC.msh.color = [0.95 0.95 0.95];
    EC.msh.alpha = 0.3;
    EC.nod.draw = 1;
    EC.nod.color = 2;               % Colormap
    EC.nod.cmstring = 'jet(64);';
    EC.nod.size = 1;
    EC.nod.size_size = 6;
    EC.nod.lbl = 2;
    EC.nod.CM = jet(64);               % 绕开 BrainNet bug
    EC.edg.draw = 1;
    EC.edg.draw_threshold = 0.1;
    EC.edg.size = 1;
    EC.edg.size_size = 0.5;
    EC.edg.CM = ones(64,3)*0.38;       % 绕开 BrainNet bug
    EC.vol.px = 1;                  % 皮层图显示范围
    EC.vol.nx = -1;
    EC.vol.pn = 0.1;
    EC.vol.nn = 0.1;
    EC.lot.view = 3;                % MediumView
    EC.bak.color = [1 1 1];
    save(cfg_file, 'EC');
end

for g = {'MDD_mean', 'BD_mean'}
    grp = g{1};

    %% 全脑皮层图（Volume → 脑表面）
    vol = fullfile(brainnet_data, grp, [grp '_wzFC_sgACC.nii']);
    out1 = fullfile(out_dir, [grp '_cortex.png']);
    if ~exist(out1, 'file') && exist(vol, 'file')
        BrainNet_MapCfg_v2(surf, vol, cfg_file, out1);
        fprintf('  皮层 %s\n', grp);
    end

    %% 全脑球棍图（Node + Edge → 网络）
    node_file = fullfile(brainnet_data, grp, [grp '.node']);
    edge_file = fullfile(brainnet_data, grp, [grp '_edge.edge']);
    out2 = fullfile(out_dir, [grp '_network.png']);
    if ~exist(out2, 'file') && exist(node_file, 'file') && exist(edge_file, 'file')
        BrainNet_MapCfg_v2(surf, node_file, edge_file, cfg_file, out2);
        fprintf('  球棍 %s\n', grp);
    end
end

fprintf('\n输出: %s\n', out_dir);
