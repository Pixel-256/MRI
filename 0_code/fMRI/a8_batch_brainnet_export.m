%% batch_brainnet_export.m
% BrainNet Viewer 批处理出图（基于 BrainNet_MapCfg）
% 数据来自 BrainNet_Data/ 统一目录
% ⚠ 需先跑 batch_coreg_fc_to_mni.m → organize_brainnet_files.m

%% 路径
brainnet_path = 'D:\MRI\toolbox\fMRI常用工具包\fMRI常用工具包\BrainNet';
addpath(brainnet_path);

brainnet_data = 'D:\MRI\result\BrainNet_Data';
out_dir = 'D:\MRI\result\BrainNet_Figures';
if ~exist(out_dir, 'dir'); mkdir(out_dir); end

surf = fullfile(brainnet_path, 'Data', 'SurfTemplate', 'BrainMesh_ICBM152.nv');

seeds = {'DLPFC_L','DLPFC_R','ACC','sgACC','Thalamus_L','Thalamus_R',...
         'Amygdala_L','Amygdala_R','Insula_L','Insula_R',...
         'Hippocampus_L','Hippocampus_R','mPFC','OFC_L','OFC_R',...
         'Precuneus','Auditory_L','Auditory_R','Caudate_L','Caudate_R',...
         'PCC','NAcc_L'};

subjects = {
    'Huang_Ji_P4312926_29631_MDD'
    'Qian_Jin_Hao_P4354519_31578_MDD'
    'Xiong_Yi_Qi_P4355644_31630_BD'
    'Zhang_Yan_P4314215_29685_BD'
    'MDD_mean'
    'BD_mean'
};

%% 1) 皮层图 — Volume 渲染
fprintf('=== 皮层图 (Surface + Volume) ===\n');
for s = 1:length(subjects)
    src_dir = fullfile(brainnet_data, subjects{s});
    if ~exist(src_dir, 'dir'); continue; end
    for si = 1:length(seeds)
        vol = fullfile(src_dir, ['wzFC_' seeds{si} '.nii']);
        if ~exist(vol, 'file'); continue; end
        out = fullfile(out_dir, [subjects{s} '_' seeds{si} '_cortex.png']);
        if exist(out, 'file'); continue; end
        BrainNet_MapCfg(surf, vol, out);
        fprintf('  %s %s\n', subjects{s}, seeds{si});
    end
end

%% 2) 球形图 — Node 渲染
fprintf('\n=== 球形图 (Surface + Node) ===\n');
for s = 1:length(subjects)
    src_dir = fullfile(brainnet_data, subjects{s});
    if ~exist(src_dir, 'dir'); continue; end
    node_file = dir(fullfile(src_dir, '*.node'));
    if isempty(node_file); continue; end
    node = fullfile(src_dir, node_file(1).name);
    out = fullfile(out_dir, [subjects{s} '_spheres.png']);
    if ~exist(out, 'file')
        BrainNet_MapCfg(surf, node, out);
        fprintf('  %s\n', subjects{s});
    end
end

%% 3) 球棍图 — Node + Edge 渲染
fprintf('\n=== 球棍图 (Surface + Node + Edge) ===\n');
edge_files = dir(fullfile(brainnet_data, '*', '*_edge.edge'));
if ~isempty(edge_files)
    for s = 1:length(edge_files)
        edge = fullfile(edge_files(s).folder, edge_files(s).name);
        % 提取子文件夹名作为 subject 标签
        [~, subj_label] = fileparts(edge_files(s).folder);
        % 找对应的 node 文件
        node_candidates = dir(fullfile(brainnet_data, subj_label, '*.node'));
        if isempty(node_candidates); continue; end
        node = fullfile(brainnet_data, subj_label, node_candidates(1).name);
        out = fullfile(out_dir, [subj_label '_network.png']);
        if ~exist(out, 'file')
            BrainNet_MapCfg(surf, node, edge, out);
            fprintf('  %s\n', subj_label);
        end
    end
else
    fprintf('  无 .edge 文件，请先运行 extract_edge_matrix.m\n');
end

fprintf('\n完成！输出: %s\n', out_dir);
