%% a2_batch_dartel_normalize_v2.m
% DARTEL 组模板创建 + MNI 归一化（重构版）
%
% 流程:
%   1. 扫描被试, 收集 c1/c2 分割文件
%   2. 统一朝向（矢状位重采样到轴位空间）
%   3. 复制到临时目录, 文件名 = <被试名>_gm/wm.nii
%   4. DARTEL 组模板创建
%   5. 重命名 flowfield → <被试名>_flowfield.nii
%   6. 逐被试 MNI 归一化
%   7. 清理临时文件

addpath(fullfile(fileparts(mfilename('fullpath')), 'utils'));
fMRI_path('add');
proj = project_root();

result_root = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc');
nifti_root = fullfile(result_root, 'NIfTI');
output_root = fullfile(result_root, 'preprocessed_v2');
fprintf('========================================\n');
fprintf('a2 v2: DARTEL 组模板 + MNI 归一化\n');
fprintf('========================================\n\n');

%% ====== Step 0: 收集有效被试的 GM/WM 分割 ======
target_t1 = {'T1','BRAVO'};
subj_dirs = dir(nifti_root);
subj_dirs = subj_dirs([subj_dirs.isdir]);
subj_dirs = subj_dirs(~ismember({subj_dirs.name}, {'.','..','DICOM','results',...
    'conversion_report.xlsx','conversion_results.mat','preprocessed','preprocessed_v2'}));

info = struct('name',{},'gm',{},'wm',{},'dims',{});
for s = 1:length(subj_dirs)
    sname = subj_dirs(s).name;
    spath = fullfile(nifti_root, sname);

    % 找所有 T1 目录, 优先选有 c1/c2 的
    cand = dir(spath); cand = cand([cand.isdir]);
    t1_dir = '';
    for c = 1:length(cand)
        if ~contains(cand(c).name, 'T1','IgnoreCase',true) && ...
           ~contains(cand(c).name, 'BRAVO','IgnoreCase',true), continue; end
        t1d = fullfile(spath, cand(c).name);
        if ~isempty(dir(fullfile(t1d, 'c1*.nii'))) && ~isempty(dir(fullfile(t1d, 'c2*.nii')))
            t1_dir = t1d; break;
        end
    end
    if isempty(t1_dir); fprintf('  ⏭ %s: 无 T1/分割\n', sname); continue; end

    gm = dir(fullfile(t1_dir, 'c1*.nii')); if isempty(gm); continue; end
    wm = dir(fullfile(t1_dir, 'c2*.nii')); if isempty(wm); continue; end

    % 检查维度
    V = nifti(fullfile(t1_dir, gm(1).name));
    dims = size(V.dat); min_d = min(dims(1:3));
    if min_d < 100; fprintf('  ⏭ %s: 维度异常 %s\n', sname, mat2str(dims(1:3))); continue; end

    info(end+1) = struct('name',sname, 'gm',fullfile(t1_dir,gm(1).name), ...
        'wm',fullfile(t1_dir,wm(1).name), 'dims',dims(1:3));
    fprintf('  ✓ %s [%s]\n', sname, mat2str(dims(1:3)));
end
fprintf('\n共 %d 个被试\n', length(info));
if length(info) < 2; error('至少需要 2 个被试'); end

%% ====== Step 1: 统一朝向 ======
% 优先轴位 [256 256 160], 否则用第一个
ref_ax = find(arrayfun(@(x) isequal(x.dims, [256 256 160]), info), 1);
if isempty(ref_ax); ref_ax = 1; end
ref_gm = info(ref_ax).gm;
fprintf('\n参考空间: %s (%s)\n', mat2str(info(ref_ax).dims), info(ref_ax).name);

for s = 1:length(info)
    if isequal(info(s).dims, info(ref_ax).dims), continue; end
    fprintf('  重采样 %s ... ', info(s).name);
    for tissue = {'gm','wm'}
        f = info(s).(tissue{1});
        [p,n,e] = fileparts(f);
        r_f = fullfile(p, ['r' n e]);
        clear matlabbatch
        matlabbatch{1}.spm.spatial.coreg.write.ref = {ref_gm};
        matlabbatch{1}.spm.spatial.coreg.write.source = {f};
        matlabbatch{1}.spm.spatial.coreg.write.roptions = struct(...
            'interp',1, 'wrap',[0 0 0], 'mask',0, 'prefix','r');
        spm_jobman('run', matlabbatch);
        info(s).(tissue{1}) = r_f;
    end
    fprintf('✓\n');
end

%% ====== Step 2: 准备 DARTEL 输入 ======
fprintf('\n--- Step 2: DARTEL 输入准备 ---\n');
tmp_dir = fullfile(output_root, 'DARTEL_input');
if exist(tmp_dir, 'dir'); rmdir(tmp_dir, 's'); end; mkdir(tmp_dir);

gm_list = cell(length(info), 1);
wm_list = cell(length(info), 1);
for s = 1:length(info)
    tag = info(s).name;  % 唯一标识
    copyfile(info(s).gm, fullfile(tmp_dir, [tag '_gm.nii']));
    copyfile(info(s).wm, fullfile(tmp_dir, [tag '_wm.nii']));
    gm_list{s} = fullfile(tmp_dir, [tag '_gm.nii']);
    wm_list{s} = fullfile(tmp_dir, [tag '_wm.nii']);
end
fprintf('  已复制 %d 个被试 → %s\n', length(info), tmp_dir);

%% ====== Step 3: DARTEL 组模板 ======
fprintf('\n--- Step 3: DARTEL 组模板 (%d 被试) ---\n', length(info));
clear matlabbatch
matlabbatch{1}.spm.tools.dartel.warp.images{1} = gm_list;  % 所有 GM (N×1)
matlabbatch{1}.spm.tools.dartel.warp.images{2} = wm_list;  % 所有 WM (N×1)
matlabbatch{1}.spm.tools.dartel.warp.settings.template = 'Template';
matlabbatch{1}.spm.tools.dartel.warp.settings.rform = 0;
matlabbatch{1}.spm.tools.dartel.warp.settings.param(1).its = 3;
matlabbatch{1}.spm.tools.dartel.warp.settings.param(1).rparam = [4 2 1e-4];
matlabbatch{1}.spm.tools.dartel.warp.settings.param(1).K = 0;
matlabbatch{1}.spm.tools.dartel.warp.settings.param(1).slam = 1;

try
    spm_jobman('run', matlabbatch);
    fprintf('✅ 模板创建完成\n');
catch ME
    rmdir(tmp_dir, 's'); error('DARTEL 失败: %s', ME.message);
end

% 找模板文件
tpl_cand = dir(fullfile(tmp_dir, 'Template*.nii'));
tpl_file = '';
for ti = 1:length(tpl_cand)
    [~,tn] = fileparts(tpl_cand(ti).name);
    if length(tn) <= 10 || isempty(regexp(tn, '_\d+_\d+$', 'once'))
        tpl_file = fullfile(tmp_dir, tpl_cand(ti).name); break;
    end
end
if isempty(tpl_file) && ~isempty(tpl_cand)
    [~,mi] = max([tpl_cand.bytes]);
    tpl_file = fullfile(tmp_dir, tpl_cand(mi).name);
end
assert(~isempty(tpl_file), '模板文件未找到');
fprintf('  模板: %s\n', tpl_file);

%% ====== Step 4: 重命名 flowfield ======
ff_list = dir(fullfile(tmp_dir, 'u_*.nii'));
for fi = 1:length(ff_list)
    for si = 1:length(info)
        if contains(ff_list(fi).name, info(si).name)
            dst = fullfile(tmp_dir, [info(si).name '_flowfield.nii']);
            if ~exist(dst, 'file')
                movefile(fullfile(tmp_dir, ff_list(fi).name), dst);
            end
            break;
        end
    end
end
fprintf('  flowfield 重命名完成\n');

%% ====== Step 5: 逐被试 MNI 归一化 ======
fprintf('\n--- Step 5: MNI 归一化 ---\n');
success = 0; failed = 0;
for s = 1:length(info)
    sname = info(s).name;
    fprintf('  [%d/%d] %s ... ', s, length(info), sname);

    % 找 BOLD 4D 文件
    final_dir = fullfile(output_root, sname, 'FinalOutput');
    if ~exist(final_dir, 'dir'); fprintf('⏭ 无 FinalOutput\n'); continue; end

    src_4d = fullfile(final_dir, 'merged_4d.nii');
    if exist(src_4d, 'file')
        try
            check_bold_qc(src_4d, 10, 'error');
        catch ME
            fprintf('  QC fail, delete and rebuild: %s\n', ME.message);
            delete(src_4d);
        end
    end
    if ~exist(src_4d, 'file')
        sr = dir(fullfile(final_dir, 'sr*.nii'));
        if isempty(sr); fprintf('⏭ 无 sr*.nii\n'); continue; end
        src_4d = fullfile(final_dir, 'temp_4d_dartel.nii');
        merge_3d_to_4d(final_dir, src_4d, 'sr*.nii');
    end
    check_bold_qc(src_4d, 10, 'error');

    % flowfield
    ff = fullfile(tmp_dir, [sname '_flowfield.nii']);
    if ~exist(ff, 'file'); fprintf('⏭ 无 flowfield\n'); continue; end

    % 归一化
    clear matlabbatch
    matlabbatch{1}.spm.tools.dartel.mni_norm.template = {tpl_file};
    matlabbatch{1}.spm.tools.dartel.mni_norm.data.subjs.flowfields = {ff};
    matlabbatch{1}.spm.tools.dartel.mni_norm.data.subjs.images{1} = {src_4d};
    matlabbatch{1}.spm.tools.dartel.mni_norm.vox = [1.5 1.5 1.5];
    matlabbatch{1}.spm.tools.dartel.mni_norm.bb = [NaN NaN NaN; NaN NaN NaN];
    matlabbatch{1}.spm.tools.dartel.mni_norm.preserve = 0;
    matlabbatch{1}.spm.tools.dartel.mni_norm.fwhm = [0 0 0];

    try
        spm_jobman('run', matlabbatch);
        wfiles = dir(fullfile(final_dir, 'wtemp_4d*.nii'));
        for wi = 1:numel(wfiles)
            check_bold_qc(fullfile(final_dir, wfiles(wi).name), 10, 'error');
        end
        fprintf('✅\n'); success = success + 1;
    catch ME
        fprintf('❌ %s\n', ME.message); failed = failed + 1;
    end
end

%% ====== 清理 ======
rmdir(tmp_dir, 's');
fprintf('\n========================================\n');
fprintf('完成! ✅ %d 成功, ❌ %d 失败\n', success, failed);
fprintf('========================================\n');
fMRI_path('remove');
