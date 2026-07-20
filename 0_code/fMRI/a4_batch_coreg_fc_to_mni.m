%% batch_coreg_fc_to_mni.m
% 将 FC_*.nii (DARTEL空间) → wzFC_*.nii (MNI空间)
% 仿射配准，基于 wtemp_4d_dartel.nii 第1个 volume 算变换

addpath(fullfile(fileparts(mfilename('fullpath')), 'utils'));
fMRI_path('add');

result_root = 'D:\MRI\result\fMRI\intermediate\preproc';
fc_root = fullfile(result_root, 'FC_Analysis');
preproc_root = fullfile(result_root, 'preprocessed_v2');
out_root = fullfile(result_root, 'FC_Analysis_MNI');
if ~exist(out_root, 'dir'); mkdir(out_root); end

% 3mm MNI 参考（SPM 自带模板重采样到 3mm）
ref_3mm = fullfile(out_root, 'r_avg305T1_3mm.nii');
if ~exist(ref_3mm, 'file')
    mni_tpl = fullfile(spm('Dir'), 'canonical', 'avg305T1.nii');
    clear matlabbatch;
    matlabbatch{1}.spm.spatial.coreg.write.ref = {mni_tpl};
    matlabbatch{1}.spm.spatial.coreg.write.source = {mni_tpl};
    matlabbatch{1}.spm.spatial.coreg.write.roptions.interp = 1;
    matlabbatch{1}.spm.spatial.coreg.write.roptions.wrap = [0 0 0];
    matlabbatch{1}.spm.spatial.coreg.write.roptions.mask = 0;
    matlabbatch{1}.spm.spatial.coreg.write.roptions.vox = [3 3 3];
    matlabbatch{1}.spm.spatial.coreg.write.roptions.prefix = 'r_';
    spm_jobman('run', matlabbatch);
    [p,n,e] = fileparts(mni_tpl);
    copyfile(fullfile(p, ['r_' n e]), ref_3mm, 'f');
    delete(fullfile(p, ['r_' n e]));
    fprintf('  3mm MNI 参考创建完成\n');
end

seeds = {'DLPFC_L','DLPFC_R','rACC','sgACC','Thalamus_L','Thalamus_R',...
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

%% Step 1: 配准参数 — wtemp 第1个 volume → MNI
src_wtemp = fullfile(preproc_root, subjects{1}, 'FinalOutput', 'wtemp_4d_dartel.nii');
Vw = spm_vol(src_wtemp);
first_vol = fullfile(out_root, 'first_vol_dartel.nii');
V1 = Vw(1);
V1.fname = first_vol;
spm_write_vol(V1, spm_read_vols(Vw(1)));

fprintf('计算配准参数 (DARTEL → MNI)...\n');
x = spm_coreg(spm_vol(ref_3mm), spm_vol(first_vol));
M_coreg = spm_matrix(x);
fprintf('  平移=[%.1f %.1f %.1f]  旋转=[%.1f %.1f %.1f]°\n', ...
    x(1), x(2), x(3), x(4)*180/pi, x(5)*180/pi, x(6)*180/pi);

%% Step 2: 逐被试逐种子点 → MNI
fprintf('\n转换 FC → MNI...\n');
for s = 1:length(subjects)
    subj_out = fullfile(out_root, subjects{s});
    if ~exist(subj_out, 'dir'); mkdir(subj_out); end

    for si = 1:length(seeds)
        src = fullfile(fc_root, subjects{s}, ['zFC_' seeds{si} '.nii']);
        if ~exist(src, 'file')
            fprintf('  ⏭ %s %s: 无 zFC 文件\n', subjects{s}, seeds{si});
            continue;
        end

        out_file = fullfile(subj_out, ['wzFC_' seeds{si} '.nii']);
        if exist(out_file, 'file'); continue; end

        % 修改 mat 并 reslice 到 MNI
        tmp = fullfile(subj_out, ['tmp_' seeds{si} '.nii']);
        V = spm_vol(src);
        V.mat = M_coreg * V.mat;
        V.fname = tmp;
        spm_write_vol(V, spm_read_vols(spm_vol(src)));

        clear matlabbatch;
        matlabbatch{1}.spm.spatial.coreg.write.ref = {ref_3mm};
        matlabbatch{1}.spm.spatial.coreg.write.source = {tmp};
        matlabbatch{1}.spm.spatial.coreg.write.roptions.interp = 1;
        matlabbatch{1}.spm.spatial.coreg.write.roptions.wrap = [0 0 0];
        matlabbatch{1}.spm.spatial.coreg.write.roptions.mask = 0;
        matlabbatch{1}.spm.spatial.coreg.write.roptions.prefix = 'r';
        spm_jobman('run', matlabbatch);

        r_file = fullfile(subj_out, ['rtmp_' seeds{si} '.nii']);
        if exist(r_file, 'file')
            movefile(r_file, out_file, 'f');
        end
        delete(tmp);
        fprintf('  %s %s\n', subjects{s}, seeds{si});
    end
end

%% Step 3: 清理 NaN + 组平均
fprintf('\n清理 NaN + 组平均...\n');
for s = 1:length(subjects)
    for si = 1:length(seeds)
        f = fullfile(out_root, subjects{s}, ['wzFC_' seeds{si} '.nii']);
        if exist(f, 'file')
            V = spm_vol(f);
            d = spm_read_vols(V);
            d(isnan(d)) = 0;
            V.fname = [f(1:end-4) '_tmp.nii'];
            spm_write_vol(V, d);
            movefile(V.fname, f, 'f');
        end
    end
end

% 组平均（按分组）
gm_dir = fullfile(out_root, 'Group_Mean');
if ~exist(gm_dir, 'dir'); mkdir(gm_dir); end

mdd_subjs = {'Huang_Ji_P4312926_29631', 'Qian_Jin_Hao_P4354519_31578'};
bd_subjs = {'Xiong_Yi_Qi_P4355644_31630', 'Zhang_Yan_P4314215_29685'};

for si = 1:length(seeds)
    for grp = {'MDD', 'BD'}
        grp_name = grp{1};
        if strcmp(grp_name, 'MDD'); subj_list = mdd_subjs; else; subj_list = bd_subjs; end

        V = spm_vol(fullfile(out_root, subj_list{1}, ['wzFC_' seeds{si} '.nii']));
        d = zeros(V.dim);
        n = 0;
        for s = 1:length(subj_list)
            f = fullfile(out_root, subj_list{s}, ['wzFC_' seeds{si} '.nii']);
            if exist(f, 'file')
                d = d + spm_read_vols(spm_vol(f));
                n = n + 1;
            end
        end
        if n > 0
            V.fname = fullfile(gm_dir, [grp_name '_mean_wzFC_' seeds{si} '.nii']);
            spm_write_vol(V, d / n);
        end
    end
end

delete(first_vol);
fprintf('\n完成！\n');
fprintf('  个体: %s/<subj>/wzFC_*.nii\n', out_root);
fprintf('  平均: %s/Group_Mean/\n', out_root);
fprintf('\n下一步: organize_brainnet_files.m → batch_brainnet_export.m\n');

fMRI_path('remove');
