%% a0_convert_dicom_to_nifti.m
% DICOM → NIfTI 批量转换（v2：直接调用 dcm2niix，保证覆盖全部 T1 和 BOLD）
%
% 扫描 data/fMRI/ 下所有被试：
%   - BOLD（*Ax_BOLD*）：转 NIfTI → 拆成 vol_0001.nii ~ vol_0600.nii
%   - T1（*T1*, *BRAVO*）：转 NIfTI → vol_0001.nii
% 输出到 result/fMRI/intermediate/preproc/NIfTI/<Subject>/<Series>/
%
% 已有 NIfTI 的自动跳过，可反复执行

addpath(fullfile(fileparts(mfilename('fullpath')), 'utils'));
fMRI_path('add');
proj = project_root();

dcm2niix = fullfile(proj, 'toolbox', 'fMRI常用工具包', 'fMRI常用工具包', ...
                    'MRIcron_windows', 'MRIcron', 'Resources', 'dcm2niix.exe');
assert(exist(dcm2niix, 'file') == 2, 'dcm2niix 未找到');

data_root  = fullfile(proj, 'data', 'fMRI');
nifti_root = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc', 'NIfTI');

fprintf('========================================\n');
fprintf('a0: DICOM → NIfTI 批量转换\n');
fprintf('  源: %s\n', data_root);
fprintf('  目标: %s\n', nifti_root);
fprintf('========================================\n');

%% ====== 扫描所有被试 ======
subj_dirs = dir(data_root);
subj_dirs = subj_dirs([subj_dirs.isdir]);
subj_dirs = subj_dirs(~ismember({subj_dirs.name}, {'.', '..'}));
fprintf('发现 %d 个被试\n\n', length(subj_dirs));

%% ====== 逐被试转换 ======
total_bold = 0; total_t1 = 0; skip_bold = 0; skip_t1 = 0; err_count = 0;

for s = 1:length(subj_dirs)
    subj_name = subj_dirs(s).name;
    subj_data = fullfile(data_root, subj_name);
    subj_nii  = fullfile(nifti_root, subj_name);

    if ~exist(subj_nii, 'dir'); mkdir(subj_nii); end

    % 扫描该被试的所有序列目录
    series = dir(subj_data);
    series = series([series.isdir]);
    series = series(~ismember({series.name}, {'.', '..'}));

    % ===== 第一遍：分类所有序列（BOLD 候选、T1）=====
    bold_candidates = struct('name',{}, 'dcm_count',[]);
    t1_list = {};

    for d = 1:length(series)
        sname = series(d).name;
        src   = fullfile(subj_data, sname);

        if contains(sname, 'Ax_BOLD', 'IgnoreCase', true)
            dcm_count = length(dir(fullfile(src, '*.dcm')));
            if dcm_count > 0
                bold_candidates(end+1) = struct('name',sname, 'dcm_count',dcm_count);
            end
        elseif contains(sname, 'T1', 'IgnoreCase', true) || ...
               contains(sname, 'BRAVO', 'IgnoreCase', true)
            if ~isempty(dir(fullfile(src, '*.dcm')))
                t1_list{end+1} = sname;
            end
        end
    end

    % ===== BOLD：只选 DICOM 文件最多的那个（与 a1 一致）=====
    if ~isempty(bold_candidates)
        [~, max_idx] = max([bold_candidates.dcm_count]);
        bold_name = bold_candidates(max_idx).name;
        bold_src  = fullfile(subj_data, bold_name);
        bold_dst  = fullfile(subj_nii, bold_name);
        fprintf('  [%s] 选择 BOLD: %s (%d DICOM, 共 %d 个候选)\n', ...
            subj_name, bold_name, bold_candidates(max_idx).dcm_count, length(bold_candidates));

        if ~exist(bold_dst, 'dir'); mkdir(bold_dst); end
        nii_existing = dir(fullfile(bold_dst, 'vol_*.nii'));

        if length(nii_existing) >= 500
            fprintf('    ⏭ 已有 %d 个 NIfTI\n', length(nii_existing));
            skip_bold = skip_bold + 1;
        else
            % 清理旧文件
            delete(fullfile(bold_dst, '*.nii'));
            % dcm2niix 输出 4D → SP M 拆成 3D
            tmp_dir = fullfile(bold_dst, '_tmp_conv');
            if exist(tmp_dir, 'dir'); rmdir(tmp_dir, 's'); end; mkdir(tmp_dir);
            cmd = sprintf('"%s" -o "%s" -f "conv" -z n "%s"', dcm2niix, tmp_dir, bold_src);
            fprintf('    🔄 BOLD...');
            status = system(cmd);
            if status ~= 0
                fprintf(' ✗ dcm2niix 失败\n'); err_count = err_count + 1;
                rmdir(tmp_dir, 's');
            else
                nii_4d = dir(fullfile(tmp_dir, '*.nii'));
                if isempty(nii_4d)
                    fprintf(' ✗ 未生成 NIfTI\n'); err_count = err_count + 1;
                else
                    V = spm_vol(fullfile(nii_4d(1).folder, nii_4d(1).name));
                    for vi = 1:numel(V)
                        vol_data = spm_read_vols(V(vi));
                        Vo = V(vi); Vo.fname = fullfile(bold_dst, sprintf('vol_%04d.nii', vi)); Vo.n = [1 1];
                        spm_write_vol(Vo, vol_data);
                    end
                    fprintf(' ✓ %d volumes\n', numel(V));
                    total_bold = total_bold + 1;
                end
                rmdir(tmp_dir, 's');
            end
        end
    else
        fprintf('  [%s] ⚠ 未找到 BOLD 序列\n', subj_name);
    end

    % ===== T1：转换所有含 T1/BRAVO 的目录 =====
    for d = 1:length(t1_list)
        sname = t1_list{d};
        src   = fullfile(subj_data, sname);
        dst   = fullfile(subj_nii, sname);

        if ~exist(dst, 'dir'); mkdir(dst); end
        nii_existing = dir(fullfile(dst, 'vol_*.nii'));
        if ~isempty(nii_existing)
            fprintf('  [%s] %s ⏭  (已有 NIfTI)\n', subj_name, sname);
            skip_t1 = skip_t1 + 1; continue;
        end

        delete(fullfile(dst, '*.nii'));
        cmd = sprintf('"%s" -o "%s" -f "vol_%%4r" -z n "%s"', dcm2niix, dst, src);
        fprintf('  [%s] %s 🔄 T1 (%d DICOM)...', subj_name, sname, length(dir(fullfile(src, '*.dcm'))));
        status = system(cmd);
        if status ~= 0
            fprintf(' ⚠ dcm2niix 警告（已尝试继续）\n');
        end
        result_nii = dir(fullfile(dst, '*.nii'));
        if isempty(result_nii)
            fprintf(' ✗ 未生成 NIfTI\n'); err_count = err_count + 1;
        else
            if ~contains(result_nii(1).name, 'vol_')
                movefile(fullfile(dst, result_nii(1).name), fullfile(dst, 'vol_0001.nii'));
            end
            fprintf(' ✓\n');
            total_t1 = total_t1 + 1;
        end
    end
end

%% ====== 汇总 ======
fprintf('\n========================================\n');
fprintf('转换完成！\n');
fprintf('  BOLD: %d 成功, %d 跳过\n', total_bold, skip_bold);
fprintf('  T1:   %d 成功, %d 跳过\n', total_t1, skip_t1);
if err_count > 0
    fprintf('  ⚠ 失败: %d 个（请检查上方日志）\n', err_count);
end
fprintf('  输出: %s/<Subject>/<Series>/\n', nifti_root);
fprintf('========================================\n');
fMRI_path('remove');
