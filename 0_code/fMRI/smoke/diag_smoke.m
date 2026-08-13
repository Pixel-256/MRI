function diag_smoke()
% Quick environment diagnostic for the fMRI smoke test.
fprintf('=== MATLAB diag ===\n');
fprintf('version: %s\n', version);
fprintf('platform: %s\n', computer);

proj = 'D:\MRI';
% Build toolbox path with explicit unicode (ASCII-safe source).
% 'fMRI常用工具包' = 102 77 82 73 + [0x5E38 0x7528 0x5DE5 0x5177 0x5305]
tb_dir = fullfile(proj, 'toolbox', ['fMRI' char([hex2dec('5E38') hex2dec('7528') hex2dec('5DE5') hex2dec('5177') hex2dec('5305')])]);
tb2 = fullfile(tb_dir, ['fMRI' char([hex2dec('5E38') hex2dec('7528') hex2dec('5DE5') hex2dec('5177') hex2dec('5305')])]);
fprintf('toolbox exists: %d\n', exist(tb_dir, 'dir'));
fprintf('toolbox2 exists: %d\n', exist(tb2, 'dir'));

p_spm = fullfile(proj, 'Osprey', 'Toolbox_spm12', 'spm');
fprintf('spm dir exists: %d\n', exist(p_spm, 'dir'));

% DARTEL batch file
bf = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc', 'preprocessed_v2', 'batch_dartel_template_group.mat');
fprintf('batch file exists: %d\n', exist(bf, 'file'));
if exist(bf, 'file')
    S = load(bf);
    fn = fieldnames(S);
    fprintf('batch fields: %s\n', strjoin(fn, ', '));
    for i = 1:numel(fn)
        v = S.(fn{i});
        fprintf('  %s: class=%s size=%s\n', fn{i}, class(v), mat2str(size(v)));
    end
end

% c1/c2 volumes
for subj = {'Jiang_Ming_Hao_P4353262_31518', 'Yu_Miao_Miao_P4339581_30907'}
    d = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc', 'preprocessed_v2', subj{1});
    c1 = fullfile(d, 'T1Img', 'c1vol_0001.nii');
    if exist(c1, 'file')
        V = spm_vol(c1);
        fprintf('c1 %s: dim=%s dtype=%s\n', subj{1}, mat2str(V.dim), spm_type(V.dt(1)));
        fprintf('  mat:\n');
        disp(V.mat);
    else
        fprintf('c1 missing for %s\n', subj{1});
    end
end

% srvol header
sr = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc', 'preprocessed_v2', 'Jiang_Ming_Hao_P4353262_31518', 'FinalOutput', 'srvol_0011.nii');
if exist(sr, 'file')
    V = spm_vol(sr);
    fprintf('srvol: dim=%s dtype=%s\n', mat2str(V.dim), spm_type(V.dt(1)));
    disp(V.mat);
end

% functions after adding paths
addpath(p_spm);
spm('defaults', 'FMRI');
spm_jobman('initcfg');
addpath(genpath(fullfile(tb2, 'DPABI_V4.2_190919', 'DPARSF', 'Subfunctions')));
addpath(genpath(fullfile(tb2, 'DPABI_V4.2_190919', 'Viewer')));
addpath(fullfile(tb2, 'BrainNet'));
fprintf('y_SCA: %s\n', which('y_SCA'));
fprintf('BrainNet_MapCfg: %s\n', which('BrainNet_MapCfg'));
fprintf('dartel: %s\n', which('spm_dartel_template'));

% BrainNet cfg
cfg = fullfile(proj, 'result', 'fMRI', 'GraphTheory', 'Figures', 'brainnet_aal90_cfg.mat');
if exist(cfg, 'file')
    C = load(cfg);
    fld = fieldnames(C);
    fprintf('cfg fields: %s\n', strjoin(fld, ', '));
    EC = C.EC;
    fprintf('cfg class: %s\n', class(EC));
    if isstruct(EC)
        f2 = fieldnames(EC);
        fprintf('EC fields: %s\n', strjoin(f2, ', '));
        for i = 1:numel(f2)
            v = EC.(f2{i});
            fprintf('  %s: class=%s size=%s\n', f2{i}, class(v), mat2str(size(v)));
        end
    end
end

% encoding check
enc = feature('DefaultCharacterSet');
fprintf('DefaultCharacterSet: %s\n', enc);

% surf template
surf = fullfile(tb2, 'BrainNet', 'Data', 'SurfTemplate', 'BrainMesh_ICBM152.nv');
fprintf('surf exists: %d\n', exist(surf, 'file'));
end
