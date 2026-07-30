%% a2_test_v2.m — a2 v2 快速测试（2 被试）
% 验证 DARTEL 流程: 重采样 → 模板 → flowfield → 归一化

addpath(fullfile(fileparts(mfilename('fullpath')), 'utils'));
fMRI_path('add');
proj = project_root();
nifti_root = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc', 'NIfTI');
output_root = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc', 'preprocessed_v2');

test_list = {'Jiang_Ming_Hao_P4353262_31518', 'Zhang_Yan_P4314215_29685'};
fprintf('========================================\n');
fprintf('a2 v2 测试: %s, %s\n', test_list{1}, test_list{2});
fprintf('========================================\n\n');

%% ====== Step 0: 收集 ======
info = struct('name',{},'gm',{},'wm',{},'dims',{});
for s = 1:length(test_list)
    sname = test_list{s}; spath = fullfile(nifti_root, sname);
    cand = dir(spath); cand = cand([cand.isdir]);
    t1_dir = '';
    for c = 1:length(cand)
        if ~contains(cand(c).name,'T1','IgnoreCase',true) && ...
           ~contains(cand(c).name,'BRAVO','IgnoreCase',true), continue; end
        t1d = fullfile(spath, cand(c).name);
        if ~isempty(dir(fullfile(t1d,'c1*.nii'))) && ~isempty(dir(fullfile(t1d,'c2*.nii')))
            t1_dir = t1d; break;
        end
    end
    gm = dir(fullfile(t1_dir,'c1*.nii')); wm = dir(fullfile(t1_dir,'c2*.nii'));
    V = nifti(fullfile(t1_dir,gm(1).name));
    info(end+1) = struct('name',sname,'gm',fullfile(t1_dir,gm(1).name),...
        'wm',fullfile(t1_dir,wm(1).name),'dims',size(V.dat));
    fprintf('  ✓ %s [%s]\n', sname, mat2str(info(s).dims(1:3)));
end

%% ====== Step 1: 统一朝向 ======
ref = find(arrayfun(@(x) isequal(x.dims(1:3), [256 256 160]), info), 1);
if isempty(ref); ref = 1; end
fprintf('\n参考: %s\n', mat2str(info(ref).dims(1:3)));

for s = 1:length(info)
    if isequal(info(s).dims(1:3), info(ref).dims(1:3)), continue; end
    fprintf('  重采样 %s ... ', info(s).name);
    for t = {'gm','wm'}
        [p,n,e] = fileparts(info(s).(t{1})); r_f = fullfile(p,['r' n e]);
        clear matlabbatch
        matlabbatch{1}.spm.spatial.coreg.write.ref = {info(ref).gm};
        matlabbatch{1}.spm.spatial.coreg.write.source = {info(s).(t{1})};
        matlabbatch{1}.spm.spatial.coreg.write.roptions = struct(...
            'interp',1,'wrap',[0 0 0],'mask',0,'prefix','r');
        spm_jobman('run', matlabbatch);
        info(s).(t{1}) = r_f;
    end
    fprintf('✓\n');
end

%% ====== Step 2: DARTEL 输入 ======
fprintf('\n--- DARTEL 输入 ---\n');
tmp = fullfile(output_root, 'DARTEL_test');
if exist(tmp,'dir'); rmdir(tmp,'s'); end; mkdir(tmp);
gm_list = {}; wm_list = {};
for s = 1:length(info)
    copyfile(info(s).gm, fullfile(tmp, [info(s).name '_gm.nii']));
    copyfile(info(s).wm, fullfile(tmp, [info(s).name '_wm.nii']));
    gm_list{s,1} = fullfile(tmp, [info(s).name '_gm.nii']);
    wm_list{s,1} = fullfile(tmp, [info(s).name '_wm.nii']);
end
fprintf('  %d 个文件已复制\n', length(info)*2);

%% ====== Step 3: DARTEL 模板 ======
fprintf('\n--- DARTEL 模板 (2 被试) ---\n');
clear matlabbatch
matlabbatch{1}.spm.tools.dartel.warp.images{1} = gm_list;
matlabbatch{1}.spm.tools.dartel.warp.images{2} = wm_list;
matlabbatch{1}.spm.tools.dartel.warp.settings.template = 'Template';
matlabbatch{1}.spm.tools.dartel.warp.settings.rform = 0;
matlabbatch{1}.spm.tools.dartel.warp.settings.param(1).its = 3;
matlabbatch{1}.spm.tools.dartel.warp.settings.param(1).rparam = [4 2 1e-4];
matlabbatch{1}.spm.tools.dartel.warp.settings.param(1).K = 0;
matlabbatch{1}.spm.tools.dartel.warp.settings.param(1).slam = 1;

try spm_jobman('run', matlabbatch); catch ME; rmdir(tmp,'s'); error('DARTEL: %s',ME.message); end
tpl = dir(fullfile(tmp,'Template*.nii'));
assert(~isempty(tpl), '无模板文件');
fprintf('✅ 模板: %s\n', tpl(1).name);

%% ====== Step 4: 重命名 flowfield ======
ff = dir(fullfile(tmp, 'u_*.nii'));
for fi = 1:length(ff)
    for si = 1:length(info)
        if contains(ff(fi).name, info(si).name)
            dst = fullfile(tmp, [info(si).name '_flowfield.nii']);
            if ~exist(dst,'file'); movefile(fullfile(tmp,ff(fi).name), dst); end
            break;
        end
    end
end
fprintf('  flowfield: %d 个已重命名\n', length(dir(fullfile(tmp,'*_flowfield.nii'))));

%% ====== Step 5: 归一化 ======
fprintf('\n--- MNI 归一化 ---\n');
for s = 1:length(info)
    final = fullfile(output_root, info(s).name, 'FinalOutput');
    if ~exist(final,'dir'); fprintf('  ⏭ %s: 无 FinalOutput\n', info(s).name); continue; end
    src = fullfile(final,'merged_4d.nii');
    if ~exist(src,'file')
        sr = dir(fullfile(final,'sr*.nii'));
        if isempty(sr); fprintf('  ⏭ %s: 无 sr*.nii\n', info(s).name); continue; end
        src = fullfile(final,'temp_4d_test.nii');
        merge_3d_to_4d(final, src, 'sr*.nii');
    end
    ff_path = fullfile(tmp, [info(s).name '_flowfield.nii']);
    if ~exist(ff_path,'file'); fprintf('  ❌ %s: 无 flowfield\n', info(s).name); continue; end
    [~,tn] = fileparts(tpl(1).name);
    tpl_file = fullfile(tpl(1).folder, tpl(1).name);
    clear matlabbatch
    matlabbatch{1}.spm.tools.dartel.mni_norm.template = {tpl_file};
    matlabbatch{1}.spm.tools.dartel.mni_norm.data.subjs.flowfields = {ff_path};
    matlabbatch{1}.spm.tools.dartel.mni_norm.data.subjs.images{1} = {src};
    matlabbatch{1}.spm.tools.dartel.mni_norm.vox = [1.5 1.5 1.5];
    matlabbatch{1}.spm.tools.dartel.mni_norm.bb = [NaN NaN NaN; NaN NaN NaN];
    matlabbatch{1}.spm.tools.dartel.mni_norm.preserve = 0;
    matlabbatch{1}.spm.tools.dartel.mni_norm.fwhm = [0 0 0];
    try
        spm_jobman('run', matlabbatch);
        fprintf('  ✅ %s\n', info(s).name);
    catch ME
        fprintf('  ❌ %s: %s\n', info(s).name, ME.message);
    end
end

rmdir(tmp, 's');
fprintf('\n✅ 测试完成\n');
fMRI_path('remove');
