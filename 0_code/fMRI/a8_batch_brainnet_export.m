%% a8_batch_brainnet_export.m
% BrainNet Viewer 批处理出图 — 仅输出核心图
% 数据来自 BrainNet_Data/ 统一目录

%% 路径
brainnet_path = 'D:\MRI\toolbox\fMRI常用工具包\fMRI常用工具包\BrainNet';
addpath(brainnet_path);

brainnet_data = 'D:\MRI\result\BrainNet_Data';
out_dir = 'D:\MRI\result\BrainNet_Figures';
if ~exist(out_dir, 'dir'); mkdir(out_dir); end

surf = fullfile(brainnet_path, 'Data', 'SurfTemplate', 'BrainMesh_ICBM152.nv');

groups = {'MDD_mean', 'BD_mean'};

fprintf('=== 球棍图 (核心) ===\n');
for g = 1:length(groups)
    grp = groups{g};
    node_file = fullfile(brainnet_data, grp, [grp '.node']);
    edge_file = fullfile(brainnet_data, grp, [grp '_edge.edge']);
    out = fullfile(out_dir, [grp '_network.png']);
    if ~exist(out, 'file') && exist(node_file, 'file') && exist(edge_file, 'file')
        BrainNet_MapCfg(surf, node_file, edge_file, out);
        fprintf('  %s\n', grp);
    end
end

fprintf('\n=== 球形图 ===\n');
for g = 1:length(groups)
    grp = groups{g};
    node_file = fullfile(brainnet_data, grp, [grp '.node']);
    out = fullfile(out_dir, [grp '_spheres.png']);
    if ~exist(out, 'file') && exist(node_file, 'file')
        BrainNet_MapCfg(surf, node_file, out);
        fprintf('  %s\n', grp);
    end
end

fprintf('\n=== 皮层图（关键种子点）===\n');
key_seeds = {'sgACC', 'Amygdala_L'};
for g = 1:length(groups)
    grp = groups{g};
    for si = 1:length(key_seeds)
        seed = key_seeds{si};
        vol = fullfile(brainnet_data, grp, [grp '_wzFC_' seed '.nii']);
        out = fullfile(out_dir, [grp '_' seed '_cortex.png']);
        if ~exist(out, 'file') && exist(vol, 'file')
            BrainNet_MapCfg(surf, vol, out);
            fprintf('  %s %s\n', grp, seed);
        end
    end
end

fprintf('\n完成！输出: %s\n', out_dir);
fprintf('共 %d 张图\n', 2 + 2 + 2);
