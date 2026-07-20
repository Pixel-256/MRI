%% organize_brainnet_files.m
% 将 BrainNet 所需的三种文件（volume/node/edge）复制到统一文件夹
% 结构：BrainNet_Data/<subj>/  → 每种文件各一份

addpath(fullfile(fileparts(mfilename('fullpath')), 'utils'));
fMRI_path('add');

result_root = 'D:\MRI\result\fMRI\intermediate\preproc';
fc_root = fullfile(result_root, 'FC_Analysis');
mni_root = fullfile(result_root, 'FC_Analysis_MNI');
node_dir = fullfile(fc_root, 'NodeFiles');
edge_dir = fullfile(fc_root, 'EdgeFiles');
out_root = 'D:\MRI\result\fMRI\intermediate\BrainNet_Data';

if exist(out_root, 'dir'); rmdir(out_root, 's'); end

subjects = {
    'Huang_Ji_P4312926_29631'
    'Qian_Jin_Hao_P4354519_31578'
    'Xiong_Yi_Qi_P4355644_31630'
    'Zhang_Yan_P4314215_29685'
};

seeds = {'DLPFC_L','DLPFC_R','rACC','sgACC','Thalamus_L','Thalamus_R',...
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

    % Node: 从 MNI 空间 wzFC 提取种子点 FC 值，生成 .node 文件
    % 种子坐标定义（MNI）
    seed_coords = struct();
    seed_coords(1).name = 'DLPFC_L';    seed_coords(1).coord = [-42 34 28];
    seed_coords(2).name = 'DLPFC_R';    seed_coords(2).coord = [42 34 28];
    seed_coords(3).name = 'rACC';        seed_coords(3).coord = [0 36 16];
    seed_coords(4).name = 'sgACC';      seed_coords(4).coord = [0 30 -10];
    seed_coords(5).name = 'Thalamus_L'; seed_coords(5).coord = [-14 -18 8];
    seed_coords(6).name = 'Thalamus_R'; seed_coords(6).coord = [14 -18 8];
    seed_coords(7).name = 'Amygdala_L'; seed_coords(7).coord = [-24 -4 -20];
    seed_coords(8).name = 'Amygdala_R'; seed_coords(8).coord = [24 -4 -20];
    seed_coords(9).name = 'Insula_L';   seed_coords(9).coord = [-38 10 -6];
    seed_coords(10).name = 'Insula_R';  seed_coords(10).coord = [38 10 -6];
    seed_coords(11).name = 'Hippocampus_L'; seed_coords(11).coord = [-30 -22 -12];
    seed_coords(12).name = 'Hippocampus_R'; seed_coords(12).coord = [30 -22 -12];
    seed_coords(13).name = 'mPFC';      seed_coords(13).coord = [0 52 -6];
    seed_coords(14).name = 'OFC_L';     seed_coords(14).coord = [-28 40 -14];
    seed_coords(15).name = 'OFC_R';     seed_coords(15).coord = [28 40 -14];
    seed_coords(16).name = 'Precuneus'; seed_coords(16).coord = [0 -54 28];
    seed_coords(17).name = 'Auditory_L';seed_coords(17).coord = [-44 -24 8];
    seed_coords(18).name = 'Auditory_R';seed_coords(18).coord = [44 -24 8];
    seed_coords(19).name = 'Caudate_L'; seed_coords(19).coord = [-12 8 8];
    seed_coords(20).name = 'Caudate_R'; seed_coords(20).coord = [12 8 8];
    seed_coords(21).name = 'PCC';       seed_coords(21).coord = [0 -52 28];
    seed_coords(22).name = 'NAcc_L';    seed_coords(22).coord = [-12 10 -8];

    node_file = fullfile(subj_out, [subj '_' grp '.node']);
    fid = fopen(node_file, 'w');
    for si = 1:length(seeds)
        sc = seed_coords(si);
        mni_file = fullfile(mni_root, subj, ['wzFC_' sc.name '.nii']);
        fc_val = 0;
        if exist(mni_file, 'file')
            V = spm_vol(mni_file);
            vx = V.mat \ [sc.coord(:); 1];
            vx = round(vx(1:3));
            if all(vx >= 1) && vx(1) <= V.dim(1) && vx(2) <= V.dim(2) && vx(3) <= V.dim(3)
                [x, y, z] = ndgrid(max(1,vx(1)-1):min(V.dim(1),vx(1)+1), ...
                                    max(1,vx(2)-1):min(V.dim(2),vx(2)+1), ...
                                    max(1,vx(3)-1):min(V.dim(3),vx(3)+1));
                vals = spm_sample_vol(V, x(:), y(:), z(:), 1);
                fc_val = mean(vals(isfinite(vals)));
                if isnan(fc_val); fc_val = 0; end
            end
        end
        fprintf(fid, '%.1f %.1f %.1f %.4f %d %s\n', ...
                sc.coord(1), sc.coord(2), sc.coord(3), fc_val, 6, sc.name);
    end
    fclose(fid);
    fprintf('  %s.node (MNI)\n', [subj '_' grp]);

    % Edge: 复制 .edge 文件（取加权版，不取二值化版）
    edge_src = fullfile(edge_dir, [subj '_' grp '_edge.edge']);
    if exist(edge_src, 'file')
        copyfile(edge_src, fullfile(subj_out, [subj '_' grp '_edge.edge']), 'f');
    end
end

% 组平均（MDD + BD）
for grp = {'MDD', 'BD'}
    grp_name = grp{1};
    gm_out = fullfile(out_root, [grp_name '_mean']);
    mkdir(gm_out);

    % Volume
    for si = 1:length(seeds)
        src = fullfile(mni_root, 'Group_Mean', [grp_name '_mean_wzFC_' seeds{si} '.nii']);
        if exist(src, 'file')
            copyfile(src, fullfile(gm_out, [grp_name '_mean_wzFC_' seeds{si} '.nii']), 'f');
        end
    end

    % Node
    node_file = fullfile(gm_out, [grp_name '_mean.node']);
    fid = fopen(node_file, 'w');
    for si = 1:length(seeds)
        sc = seed_coords(si);
        mni_file = fullfile(mni_root, 'Group_Mean', [grp_name '_mean_wzFC_' sc.name '.nii']);
        fc_val = 0;
        if exist(mni_file, 'file')
            V = spm_vol(mni_file);
            vx = V.mat \ [sc.coord(:); 1];
            vx = round(vx(1:3));
            if all(vx >= 1) && vx(1) <= V.dim(1) && vx(2) <= V.dim(2) && vx(3) <= V.dim(3)
                [x, y, z] = ndgrid(max(1,vx(1)-1):min(V.dim(1),vx(1)+1), ...
                                    max(1,vx(2)-1):min(V.dim(2),vx(2)+1), ...
                                    max(1,vx(3)-1):min(V.dim(3),vx(3)+1));
                vals = spm_sample_vol(V, x(:), y(:), z(:), 1);
                fc_val = mean(vals(isfinite(vals)));
                if isnan(fc_val); fc_val = 0; end
            end
        end
        fprintf(fid, '%.1f %.1f %.1f %.4f %d %s\n', ...
                sc.coord(1), sc.coord(2), sc.coord(3), fc_val, 6, sc.name);
    end
    fclose(fid);

    % Edge
    edge_src = fullfile(edge_dir, [grp_name '_mean_edge.edge']);
    if exist(edge_src, 'file')
        copyfile(edge_src, fullfile(gm_out, [grp_name '_mean_edge.edge']), 'f');
    end
end

fprintf('完成！输出: %s\n', out_root);
fprintf('\n目录结构:\n');
system(['dir "' out_root '" /b']);

fMRI_path('remove');
