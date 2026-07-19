%% batch_brainnet_export.m
% BrainNet Viewer 批处理出图（基于 BrainNet_MapCfg，无需 GUI）
% 三种图：皮层图（Volume）、球形图（Node）、球棍图（Node+Edge）

%% 路径
brainnet_path = 'D:\MRI\toolbox\fMRI常用工具包\fMRI常用工具包\BrainNet';
addpath(brainnet_path);

result_root = 'D:\MRI\result\fMRI_preproc';
mni_root = fullfile(result_root, 'FC_Analysis_MNI');
fc_root = fullfile(result_root, 'FC_Analysis');
node_dir = fullfile(fc_root, 'NodeFiles');
edge_dir = fullfile(fc_root, 'EdgeFiles');
out_dir = fullfile(fc_root, 'FC_Figures_BNV');
if ~exist(out_dir, 'dir'); mkdir(out_dir); end

surf = fullfile(brainnet_path, 'Data', 'SurfTemplate', 'BrainMesh_ICBM152.nv');

seeds = {'DLPFC_L','DLPFC_R','ACC','sgACC','Thalamus_L','Thalamus_R',...
         'Amygdala_L','Amygdala_R','Insula_L','Insula_R',...
         'Hippocampus_L','Hippocampus_R','mPFC','OFC_L','OFC_R',...
         'Precuneus','Auditory_L','Auditory_R','Caudate_L','Caudate_R',...
         'PCC','NAcc_L'};

subjects = {
    'Huang_Ji_P4312926_29631'
    'Qian_Jin_Hao_P4354519_31578'
    'Xiong_Yi_Qi_P4355644_31630'
    'Zhang_Yan_P4314215_29685'
};

%% 1) 皮层图 — Volume 渲染
fprintf('=== 皮层图 (Surface + Volume) ===\n');
for s = 1:length(subjects)
    for si = 1:length(seeds)
        vol = fullfile(mni_root, subjects{s}, ['wzFC_' seeds{si} '.nii']);
        if ~exist(vol, 'file'); continue; end
        out = fullfile(out_dir, [subjects{s} '_' seeds{si} '_cortex.png']);
        if exist(out, 'file'); continue; end
        BrainNet_MapCfg(surf, vol, out);
        fprintf('  %s %s\n', subjects{s}, seeds{si});
    end
end

% MDD 平均皮层图
gm_dir = fullfile(mni_root, 'Group_Mean');
for si = 1:length(seeds)
    vol = fullfile(gm_dir, ['MDD_mean_wzFC_' seeds{si} '.nii']);
    if ~exist(vol, 'file'); continue; end
    out = fullfile(out_dir, ['MDD_mean_' seeds{si} '_cortex.png']);
    if exist(out, 'file'); continue; end
    BrainNet_MapCfg(surf, vol, out);
    fprintf('  MDD_mean %s\n', seeds{si});
end

%% 2) 球形图 — Node 渲染
fprintf('\n=== 球形图 (Surface + Node) ===\n');
for s = 1:length(subjects)
    node = fullfile(node_dir, [subjects{s} '_*.node']);
    node_file = dir(fullfile(node_dir, [subjects{s} '_*.node']));
    if isempty(node_file); continue; end
    node = fullfile(node_dir, node_file(1).name);
    out = fullfile(out_dir, [subjects{s} '_spheres.png']);
    if ~exist(out, 'file')
        BrainNet_MapCfg(surf, node, out);
        fprintf('  %s\n', subjects{s});
    end
end

% MDD 平均球形图
mdd_node = fullfile(node_dir, 'MDD_mean.node');
if exist(mdd_node, 'file')
    out = fullfile(out_dir, 'MDD_mean_spheres.png');
    if ~exist(out, 'file')
        BrainNet_MapCfg(surf, mdd_node, out);
        fprintf('  MDD_mean (spheres)\n');
    end
end

%% 3) 球棍图 — Node + Edge 渲染
fprintf('\n=== 球棍图 (Surface + Node + Edge) ===\n');
edge_files = dir(fullfile(edge_dir, '*.edge'));
if ~isempty(edge_files)
    for s = 1:length(edge_files)
        label = strrep(edge_files(s).name, '_edge.edge', '');
        edge = fullfile(edge_dir, edge_files(s).name);
        % 找对应的 node 文件
        node_candidates = dir(fullfile(node_dir, [label '*.node']));
        if isempty(node_candidates); continue; end
        node = fullfile(node_dir, node_candidates(1).name);
        out = fullfile(out_dir, [label '_network.png']);
        if ~exist(out, 'file')
            BrainNet_MapCfg(surf, node, edge, out);
            fprintf('  %s\n', label);
        end
    end
else
    fprintf('  无 .edge 文件，请先运行 extract_edge_matrix.m\n');
end

fprintf('\n完成！输出: %s\n', out_dir);
