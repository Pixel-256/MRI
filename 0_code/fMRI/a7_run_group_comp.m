%% run_group_comp.m
% 组间比较：MDD vs BD 双样本 t 检验
% 独立脚本，在 MATLAB Desktop 中手动运行

addpath(fullfile(fileparts(mfilename('fullpath')), 'utils'));
fMRI_path('add');

result_root = 'D:\MRI\result\fMRI_preproc';
fc_root = fullfile(result_root, 'FC_Analysis');
out_root = 'D:\MRI\result\FC_GroupStats';

% 分组
group_map = containers.Map();
group_map('Huang_Ji_P4312926_29631') = 'MDD';
group_map('Qian_Jin_Hao_P4354519_31578') = 'MDD';
group_map('Xiong_Yi_Qi_P4355644_31630') = 'BD';
group_map('Zhang_Yan_P4314215_29685') = 'BD';
valid_subjects = keys(group_map);

% 将 FC 文件复制到 ASCII 路径（避免 SPM 中文路径编码问题）
temp_fc = 'D:\MRI\result\FC_temp';
if exist(temp_fc, 'dir'); rmdir(temp_fc, 's'); end
mkdir(temp_fc);

seeds_names = {'DLPFC_L','DLPFC_R','ACC','sgACC','Thalamus_L','Thalamus_R',...
               'Amygdala_L','Amygdala_R','Insula_L','Insula_R',...
               'Hippocampus_L','Hippocampus_R','mPFC','OFC_L','OFC_R',...
               'Precuneus','Auditory_L','Auditory_R','Caudate_L','Caudate_R',...
               'PCC','NAcc_L'};

for s = 1:length(valid_subjects)
    subj_temp = fullfile(temp_fc, valid_subjects{s});
    mkdir(subj_temp);
    for si = 1:length(seeds_names)
        src = fullfile(fc_root, valid_subjects{s}, ['zFC_' seeds_names{si} '.nii']);
        if exist(src, 'file')
            copyfile(src, fullfile(subj_temp, ['zFC_' seeds_names{si} '.nii']), 'f');
        end
    end
end

%% 逐个种子点跑组比较
% ⚠ 每个种子点跑之前会弹 SPM 确认框：
%    "SPM.mat already exists. Overwrite?" → 点 Yes
%    或者先清空 out_root

for si = 1:length(seeds_names)
    seed = seeds_names{si};
    fprintf('\n======== %s: MDD vs BD ========\n', seed);

    % 收集两组文件
    g1 = {}; g2 = {};
    for s = 1:length(valid_subjects)
        f = fullfile(temp_fc, valid_subjects{s}, ['zFC_' seed '.nii']);
        if exist(f, 'file')
            if strcmp(group_map(valid_subjects{s}), 'MDD')
                g1{end+1} = f;
            else
                g2{end+1} = f;
            end
        end
    end

    if length(g1) < 2 || length(g2) < 2
        fprintf('  跳过（n1=%d, n2=%d）\n', length(g1), length(g2));
        continue;
    end

    out_dir = fullfile(out_root, seed);
    if exist(out_dir, 'dir'); rmdir(out_dir, 's'); end
    mkdir(out_dir);

    % factorial design
    matlabbatch = {};
    matlabbatch{1}.spm.stats.factorial_design.dir = {out_dir};
    matlabbatch{1}.spm.stats.factorial_design.des.t2.scans1 = g1';
    matlabbatch{1}.spm.stats.factorial_design.des.t2.scans2 = g2';
    matlabbatch{1}.spm.stats.factorial_design.des.t2.dept = 0;
    matlabbatch{1}.spm.stats.factorial_design.des.t2.variance = 1;
    matlabbatch{1}.spm.stats.factorial_design.cov = struct('c', {}, 'cname', {}, 'iCFI', {}, 'iCC', {});
    matlabbatch{1}.spm.stats.factorial_design.multi_cov = struct('files', {}, 'iCFI', {}, 'iCC', {});
    matlabbatch{1}.spm.stats.factorial_design.masking.tm.tma.athresh = 0.01;
    matlabbatch{1}.spm.stats.factorial_design.masking.im = 1;
    matlabbatch{1}.spm.stats.factorial_design.masking.em = {''};
    matlabbatch{1}.spm.stats.factorial_design.globalc.g_omit = 1;
    matlabbatch{1}.spm.stats.factorial_design.globalm.gmsca.gmsca_no = 1;
    matlabbatch{1}.spm.stats.factorial_design.globalm.glonorm = 1;
    spm_jobman('run', matlabbatch);

    % estimate
    matlabbatch = {};
    matlabbatch{1}.spm.stats.fmri_est.spmmat = {fullfile(out_dir, 'SPM.mat')};
    matlabbatch{1}.spm.stats.fmri_est.method.Classical = 1;
    spm_jobman('run', matlabbatch);

    % contrasts
    matlabbatch = {};
    matlabbatch{1}.spm.stats.con.spmmat = {fullfile(out_dir, 'SPM.mat')};
    matlabbatch{1}.spm.stats.con.consess{1}.tcon.name = 'MDD > BD';
    matlabbatch{1}.spm.stats.con.consess{1}.tcon.weights = [1 -1];
    matlabbatch{1}.spm.stats.con.consess{2}.tcon.name = 'BD > MDD';
    matlabbatch{1}.spm.stats.con.consess{2}.tcon.weights = [-1 1];
    spm_jobman('run', matlabbatch);

    fprintf('  ✓ %s 完成\n', seed);
end

% 清理临时文件
rmdir(temp_fc, 's');
fprintf('\n全部完成！结果: %s\n', out_root);
fMRI_path('remove');
