%% a_hip_convert.m
% 海马研究 DICOM → NIfTI 转换
% 数据: data/hippocampus/海马fMRI/<Subj>--<A/B>/
% 输出: result/fMRI/hippocampus/NIfTI/<Subj>--<A/B>/

addpath(fullfile(fileparts(mfilename('fullpath')), '..', 'utils'));
fMRI_path('add');
proj = project_root();

dcm2niix = fullfile(proj, 'toolbox', 'fMRI常用工具包', 'fMRI常用工具包', ...
                    'MRIcron_windows', 'MRIcron', 'Resources', 'dcm2niix.exe');
assert(exist(dcm2niix, 'file') == 2, 'dcm2niix 未找到');

data_root  = fullfile(proj, 'data', 'hippocampus', '海马fMRI');
nifti_root = fullfile(proj, 'result', 'fMRI', 'hippocampus', 'NIfTI');
fprintf('========================================\n');
fprintf('海马: DICOM → NIfTI\n');
fprintf('  源: %s\n', data_root);
fprintf('  目标: %s\n', nifti_root);
fprintf('========================================\n');

subj_dirs = dir(data_root);
subj_dirs = subj_dirs([subj_dirs.isdir]);
subj_dirs = subj_dirs(~ismember({subj_dirs.name}, {'.', '..'}));
fprintf('发现 %d 个 run\n', length(subj_dirs));

target_bold = 'Ax_BOLD';
target_t1   = {'MPRAGE', 'BRAVO'};
total_b = 0; total_t = 0; errs = 0;

for s = 1:length(subj_dirs)
    subj_name = subj_dirs(s).name;       % e.g. "Luo_ya_ting_P4414096_34596--A"
    subj_data = fullfile(data_root, subj_name);
    subj_nii  = fullfile(nifti_root, subj_name);
    if ~exist(subj_nii, 'dir'); mkdir(subj_nii); end

    series = dir(subj_data);
    series = series([series.isdir]);
    series = series(~ismember({series.name}, {'.', '..'}));

    for d = 1:length(series)
        sname = series(d).name;
        src   = fullfile(subj_data, sname);
        dst   = fullfile(subj_nii, sname);

        is_bold = contains(sname, target_bold, 'IgnoreCase', true);
        is_t1   = contains(sname, 'MPRAGE', 'IgnoreCase', true) || ...
                  contains(sname, 'BRAVO', 'IgnoreCase', true);
        if ~is_bold && ~is_t1; continue; end

        dcm = dir(fullfile(src, '*.dcm'));
        if isempty(dcm); continue; end

        if ~exist(dst, 'dir'); mkdir(dst); end
        existing = dir(fullfile(dst, 'vol_*.nii'));
        if is_bold && length(existing) >= 500
            fprintf('  ⏭ %s BOLD 已有\n', subj_name); total_b = total_b + 1; continue;
        elseif is_t1 && ~isempty(existing)
            fprintf('  ⏭ %s T1 已有\n', subj_name); total_t = total_t + 1; continue;
        end

        delete(fullfile(dst, '*.nii'));
        if is_bold
            tmp_dir = fullfile(dst, '_tmp_conv');
            if exist(tmp_dir, 'dir'); rmdir(tmp_dir, 's'); end; mkdir(tmp_dir);
            cmd = sprintf('"%s" -o "%s" -f "conv" -z n "%s"', dcm2niix, tmp_dir, src);
            fprintf('  [%s] BOLD...', subj_name);
            status = system(cmd);
            if status ~= 0; fprintf(' ✗\n'); errs = errs + 1; rmdir(tmp_dir, 's'); continue; end
            nii_4d = dir(fullfile(tmp_dir, '*.nii'));
            if isempty(nii_4d); fprintf(' ✗\n'); errs = errs + 1; rmdir(tmp_dir, 's'); continue; end
            V = spm_vol(fullfile(nii_4d(1).folder, nii_4d(1).name));
            for vi = 1:numel(V)
                vd = spm_read_vols(V(vi)); Vo = V(vi);
                Vo.fname = fullfile(dst, sprintf('vol_%04d.nii', vi)); Vo.n = [1 1];
                spm_write_vol(Vo, vd);
            end
            rmdir(tmp_dir, 's');
            fprintf(' ✓ %d vol\n', numel(V)); total_b = total_b + 1;
        else  % T1
            cmd = sprintf('"%s" -o "%s" -f "vol_%%4r" -z n "%s"', dcm2niix, dst, src);
            fprintf('  [%s] T1...', subj_name);
            system(cmd);
            r = dir(fullfile(dst, '*.nii'));
            if isempty(r); fprintf(' ✗\n'); errs = errs + 1;
            else fprintf(' ✓\n'); total_t = total_t + 1; end
        end
    end
end

fprintf('\n✅ 完成: BOLD=%d T1=%d 错误=%d\n', total_b, total_t, errs);
fMRI_path('remove');
