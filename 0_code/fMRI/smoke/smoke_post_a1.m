function smoke_post_a1()
% Lightweight smoke test for the post-cleanup fMRI state.
% Verifies a1 outputs only; does NOT recompute any processing step.
fprintf('=== smoke_post_a1 ===\n');
proj = 'D:\MRI';
pv = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc', 'preprocessed_v2');
addpath(fullfile(proj, '0_code', 'fMRI', 'utils'));
addpath(fullfile(proj, 'Osprey', 'Toolbox_spm12', 'spm'));
spm('defaults', 'FMRI');

pass = 0; fail = 0; warns = 0;
function r = chk(cond, label)
    if cond
        pass = pass + 1; r = true;
        fprintf('  [PASS] %s\n', label);
    else
        fail = fail + 1; r = false;
        fprintf('  [FAIL] %s\n', label);
    end
end

%% 1. subject dirs
d = dir(pv); d = d([d.isdir]);
d = d(~ismember({d.name}, {'.','..','RealignParameter'}));
fprintf('preprocessed_v2 subjects: %d\n', numel(d));
chk(numel(d) == 11, '11 subject dirs present');
names = {d.name};
chk(any(contains(names, 'Luo_Ya_Ting')), 'hippocampal post subject present');

%% 2. per-subject a1 outputs
n_final = 0; n_reho = 0; n_alff = 0; n_t1img = 0; n_rp = 0;
for i = 1:numel(d)
    sd = fullfile(pv, d(i).name);
    fo = fullfile(sd, 'FinalOutput');
    sr = dir(fullfile(fo, 'srvol_*.nii'));
    if numel(sr) > 0, n_final = n_final + 1; end
    if exist(fullfile(sd, 'ReHo', 'ReHo.nii'), 'file'), n_reho = n_reho + 1; end
    if exist(fullfile(sd, 'ALFF', 'ALFF.nii'), 'file'), n_alff = n_alff + 1; end
    t1d = fullfile(sd, 'T1Img');
    if exist(t1d, 'dir') && ~isempty(dir(fullfile(t1d, 'c1*.nii'))) && ~isempty(dir(fullfile(t1d, 'c2*.nii')))
        n_t1img = n_t1img + 1;
    elseif ~isempty(dir(fullfile(sd, 'c1*.nii'))) && ~isempty(dir(fullfile(sd, 'c2*.nii')))
        n_t1img = n_t1img + 1;
    end
    if exist(fullfile(sd, 'rp.txt'), 'file'), n_rp = n_rp + 1; end
end
fprintf('  FinalOutput subjects=%d, ReHo=%d, ALFF=%d, T1Img seg=%d, rp.txt=%d\n', n_final, n_reho, n_alff, n_t1img, n_rp);
chk(n_final == 11, 'all 11 subjects have FinalOutput sr*.nii');
chk(n_reho == 10, '10 subjects have ReHo.nii (excl. empty hip-post)');
chk(n_alff == 10, '10 subjects have ALFF.nii');
chk(n_t1img == 9, '9 subjects have T1 segmentation (c1/c2) [Cheng no-T1, Duan empty]');

%% 3. srvol header + sampled data QC (2 representative subjects)
for subj = {'Jiang_Ming_Hao_P4353262_31518', 'Luo_Ya_Ting_P4421457_34906_Post'}
    fo = fullfile(pv, subj{1}, 'FinalOutput');
    sr = dir(fullfile(fo, 'srvol_*.nii'));
    n = numel(sr);
    fprintf('\n  %s: srvol count=%d\n', subj{1}, n);
    chk(n == 590, sprintf('%s has 590 srvol', subj{1}));
    if n == 0, continue; end
    V = spm_vol(fullfile(fo, sr(1).name));
    chk(isequal(V.dim, [108 108 66]), sprintf('%s srvol dim=[108 108 66]', subj{1}));
    dt = spm_type(V.dt(1));
    fprintf('    datatype=%s\n', dt);
    chk(~(strcmpi(dt,'uint8')||strcmpi(dt,'uint1')), sprintf('%s srvol not uint8', subj{1}));
    % sampled temporal std to confirm functional signal survives
    idx = unique(round(linspace(1, n, min(n, 20))));
    vi = round(linspace(1, n, min(n, 20)));
    dat = [];
    for k = 1:numel(vi)
        Vk = spm_vol(fullfile(fo, sr(vi(k)).name));
        dat = cat(4, dat, spm_read_vols(Vk));
    end
    bm = dat(:, :, :, 1) > 0;
    if any(bm(:))
        med = median(std(double(dat), 0, 4), 'all');
        fprintf('    median brain temporal std (sampled)=%.2f\n', med);
        chk(med > 10, sprintf('%s srvol functional signal intact (std>10)', subj{1}));
    else
        fprintf('    [WARN] no brain voxels in first sampled volume\n'); warns = warns + 1;
    end
end

%% 4. segmentation sanity (c1/c2 for Jiang + Luo)
for subj = {'Jiang_Ming_Hao_P4353262_31518', 'Luo_Ya_Ting_P4421457_34906_Post'}
    sd = fullfile(pv, subj{1});
    t1d = fullfile(sd, 'T1Img');
    if ~exist(t1d, 'dir'), t1d = sd; end
    c1 = dir(fullfile(t1d, 'c1*.nii')); c2 = dir(fullfile(t1d, 'c2*.nii'));
    if isempty(c1) || isempty(c2)
        fprintf('  [FAIL] %s missing c1/c2\n', subj{1}); fail = fail + 1; continue;
    end
    V1 = spm_vol(fullfile(t1d, c1(1).name));
    fprintf('  %s c1 dim=%s dt=%s\n', subj{1}, mat2str(V1.dim), spm_type(V1.dt(1)));
    chk(isequal(V1.dim, [256 256 160]), sprintf('%s c1 dim=[256 256 160]', subj{1}));
    dat = spm_read_vols(V1);
    chk(max(dat(:)) > 0.5, sprintf('%s c1 has real GM content', subj{1}));
end

%% 5. rp.txt / FD rows
for subj = {'Jiang_Ming_Hao_P4353262_31518', 'Luo_Ya_Ting_P4421457_34906_Post'}
    rp = fullfile(pv, subj{1}, 'rp.txt');
    fd = fullfile(pv, subj{1}, 'FD_Power.txt');
    if exist(rp, 'file')
        R = load(rp);
        fprintf('  %s rp size=%s\n', subj{1}, mat2str(size(R)));
        chk(isequal(size(R), [590 6]), sprintf('%s rp.txt [590x6]', subj{1}));
    else
        fprintf('  [FAIL] %s missing rp.txt\n', subj{1}); fail = fail + 1;
    end
    if exist(fd, 'file')
        F = load(fd);
        chk(isequal(size(F), [590 1]), sprintf('%s FD_Power [590x1]', subj{1}));
    end
end

%% 6. RealignParameter summary + DARTEL batch
rpdir = fullfile(pv, 'RealignParameter');
chk(exist(rpdir, 'dir') > 0, 'RealignParameter dir exists');
rp_sub = dir(rpdir); rp_sub = rp_sub([rp_sub.isdir]); rp_sub = rp_sub(~ismember({rp_sub.name}, {'.','..'}));
fprintf('  RealignParameter subjects: %d\n', numel(rp_sub));
if numel(rp_sub) < 11
    fprintf('  [WARN] RealignParameter only has %d/11 subjects (summary is incomplete, but per-subject rp.txt exists)\n', numel(rp_sub));
    warns = warns + 1;
end
chk(exist(fullfile(pv, 'batch_dartel_template_group.mat'), 'file') == 2, 'DARTEL group template batch file exists');
chk(exist(fullfile(pv, 'DARTEL_input'), 'dir') == 0, 'DARTEL_input cleaned (will be regenerated by a2)');

%% 7. NIfTI raw roots
nifti_root = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc', 'NIfTI');
chk(exist(nifti_root, 'dir') == 7, 'raw NIfTI root exists');

fprintf('\n=== RESULT: %d pass, %d fail, %d warn ===\n', pass, fail, warns);
if fail > 0, error('smoke_post_a1:FAILED', 'smoke test failed (%d fails)', fail); end
end




