%% a0b_fix_incomplete_t1.m
% 用 SPM 标准 T1 模板填补不足 120 层的 T1 结构像
%
% 自动扫描所有被试的所有 T1 目录，层数 < 120 的用 SPM avg305T1
% 模板配准到该被试的 BOLD 空间后替代

addpath(fullfile(fileparts(mfilename('fullpath')), 'utils'));
fMRI_path('add');
proj = project_root();

nii_root = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc', 'NIfTI');
tpl = fullfile(spm('Dir'), 'canonical', 'avg305T1.nii');
assert(exist(tpl, 'file') == 2, 'SPM 模板未找到: %s', tpl);

fprintf('========================================\n');
fprintf('a0b: 修补不完整 T1（< 120 层 → 模板替换）\n');
fprintf('========================================\n');

fixed = 0; ok = 0; errs = 0;

% 扫描所有被试
subj_dirs = dir(nii_root);
subj_dirs = subj_dirs([subj_dirs.isdir]);
subj_dirs = subj_dirs(~ismember({subj_dirs.name}, {'.', '..'}));

for s = 1:length(subj_dirs)
    subj_name = subj_dirs(s).name;
    subj_dir  = fullfile(nii_root, subj_name);

    % 找该被试的所有 T1 目录
    t1_dirs = dir(fullfile(subj_dir, '*T1*'));
    t1_dirs = [t1_dirs; dir(fullfile(subj_dir, '*BRAVO*'))];

    for d = 1:length(t1_dirs)
        t1_subdir = t1_dirs(d).name;
        t1_nii = fullfile(subj_dir, t1_subdir, 'vol_0001.nii');

        if ~exist(t1_nii, 'file'); continue; end

        % 读层数（矢状位 T1: [n 256 256]，轴位 T1: [256 256 n] → 取最小维）
        try
            V = nifti(t1_nii);
            dims = size(V.dat);
            min_dim = min(dims(1:3));
        catch
            errs = errs + 1; continue;
        end

        if min_dim >= 120
            ok = ok + 1;
        else
            fprintf('  [%s] %s: [%d %d %d] → ', subj_name, t1_subdir, dims(1), dims(2), dims(3));

            bold_dir = dir(fullfile(subj_dir, '*Ax_BOLD', 'vol_0001.nii'));
            if isempty(bold_dir)
                fprintf('无 BOLD 参考，跳过\n');
                errs = errs + 1;
            else
                ref_bold = fullfile(bold_dir(1).folder, bold_dir(1).name);
                out_nii = fullfile(subj_dir, t1_subdir, '_template_fix.nii');

                clear matlabbatch
                matlabbatch{1}.spm.spatial.coreg.estwrite.ref = {ref_bold};
                matlabbatch{1}.spm.spatial.coreg.estwrite.source = {tpl};
                matlabbatch{1}.spm.spatial.coreg.estwrite.other = {''};
                matlabbatch{1}.spm.spatial.coreg.estwrite.eoptions.cost_fun = 'nmi';
                matlabbatch{1}.spm.spatial.coreg.estwrite.eoptions.sep = [4 2];
                matlabbatch{1}.spm.spatial.coreg.estwrite.eoptions.tol = [0.02 0.02 0.02 0.001 0.001 0.001 0.01 0.01 0.01 0.001 0.001 0.001];
                matlabbatch{1}.spm.spatial.coreg.estwrite.eoptions.fwhm = [7 7];
                matlabbatch{1}.spm.spatial.coreg.estwrite.roptions.interp = 4;
                matlabbatch{1}.spm.spatial.coreg.estwrite.roptions.wrap = [0 0 0];
                matlabbatch{1}.spm.spatial.coreg.estwrite.roptions.mask = 0;
                matlabbatch{1}.spm.spatial.coreg.estwrite.roptions.prefix = 'r';

                try
                    spm_jobman('run', matlabbatch);
                    [p, ~, ~] = fileparts(tpl);
                    r_tpl = fullfile(p, 'ravg305T1.nii');
                    if exist(r_tpl, 'file')
                        if exist(out_nii, 'file'); delete(out_nii); end
                        movefile(r_tpl, out_nii);
                        delete(t1_nii);
                        copyfile(out_nii, t1_nii);
                        delete(out_nii);
                        fprintf('模板替换 ✅\n');
                        fixed = fixed + 1;
                    end
                catch ME
                    fprintf('失败: %s\n', ME.message);
                    errs = errs + 1;
                end
            end
        end
    end
end

fprintf('\n✅ 完成：正常 %d，修复 %d，失败 %d\n', ok, fixed, errs);
fMRI_path('remove');
