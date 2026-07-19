%% organize_brainnet_files.m
% 将 BrainNet 所需的三种文件（volume/node/edge）复制到统一文件夹
% 结构：BrainNet_Data/<subj>/  → 每种文件各一份

addpath(fullfile(fileparts(mfilename('fullpath')), 'utils'));
fMRI_path('add');

result_root = 'D:\MRI\result\fMRI_preproc';
fc_root = fullfile(result_root, 'FC_Analysis');
mni_root = fullfile(result_root, 'FC_Analysis_MNI');
node_dir = fullfile(fc_root, 'NodeFiles');
edge_dir = fullfile(fc_root, 'EdgeFiles');
out_root = 'D:\MRI\result\BrainNet_Data';

if exist(out_root, 'dir'); rmdir(out_root, 's'); end

subjects = {
    'Huang_Ji_P4312926_29631'
    'Qian_Jin_Hao_P4354519_31578'
    'Xiong_Yi_Qi_P4355644_31630'
    'Zhang_Yan_P4314215_29685'
};

seeds = {'DLPFC_L','DLPFC_R','ACC','sgACC','Thalamus_L','Thalamus_R',...
         'Amygdala_L','Amygdala_R','Insula_L','Insula_R',...
         'Hippocampus_L','Hippocampus_R','mPFC','OFC_L','OFC_R',...
         'Precuneus','Auditory_L','Auditory_R','Caudate_L','Caudate_R',...
         'PCC','NAcc_L'};

group_map = containers.Map();
group_map('Huang_Ji_P4312926_29631') = 'MDD';
group_map('Qian_Jin_Hao_P4354519_31578') = 'MDD';
group_map('Xiong_Yi_Qi_P4355644_31630') = 'BD';
group_map('Zhang_Yan_P4314215_29685') = 'BD';

for s = 1:length(subjects)
    subj = subjects{s};
    grp = group_map(subj);
    subj_out = fullfile(out_root, [subj '_' grp]);
    mkdir(subj_out);

    % Volume: 复制 MNI 空间 wzFC 文件
    for si = 1:length(seeds)
        src = fullfile(mni_root, subj, ['wzFC_' seeds{si} '.nii']);
        if exist(src, 'file')
            copyfile(src, fullfile(subj_out, ['wzFC_' seeds{si} '.nii']), 'f');
        end
    end

    % Node: 复制 .node 文件
    node_src = fullfile(node_dir, [subj '_' grp '.node']);
    if exist(node_src, 'file')
        copyfile(node_src, fullfile(subj_out, [subj '_' grp '.node']), 'f');
    end

    % Edge: 复制 .edge 文件（取加权版，不取二值化版）
    edge_src = fullfile(edge_dir, [subj '_' grp '_edge.edge']);
    if exist(edge_src, 'file')
        copyfile(edge_src, fullfile(subj_out, [subj '_' grp '_edge.edge']), 'f');
    end
end

% 组平均
gm_out = fullfile(out_root, 'MDD_mean');
mkdir(gm_out);
for si = 1:length(seeds)
    src = fullfile(mni_root, 'Group_Mean', ['MDD_mean_wzFC_' seeds{si} '.nii']);
    if exist(src, 'file')
        copyfile(src, fullfile(gm_out, ['MDD_mean_wzFC_' seeds{si} '.nii']), 'f');
    end
end
% 组平均 node + edge
if exist(fullfile(node_dir, 'MDD_mean.node'), 'file')
    copyfile(fullfile(node_dir, 'MDD_mean.node'), fullfile(gm_out, 'MDD_mean.node'), 'f');
end
if exist(fullfile(edge_dir, 'MDD_mean_edge.edge'), 'file')
    copyfile(fullfile(edge_dir, 'MDD_mean_edge.edge'), fullfile(gm_out, 'MDD_mean_edge.edge'), 'f');
end

fprintf('完成！输出: %s\n', out_root);
fprintf('\n目录结构:\n');
system(['dir "' out_root '" /b']);

fMRI_path('remove');
