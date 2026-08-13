function seg_diag()
proj = 'D:\MRI';
addpath(fullfile(proj, 'Osprey', 'Toolbox_spm12', 'spm'));
spm('defaults', 'FMRI');
pv = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc', 'preprocessed_v2');
d = dir(pv); d = d([d.isdir]); d = d(~ismember({d.name}, {'.','..','RealignParameter'}));
for i = 1:numel(d)
    sd = fullfile(pv, d(i).name);
    t1d = fullfile(sd, 'T1Img');
    base = sd;
    if exist(t1d, 'dir')
        c1 = dir(fullfile(t1d, 'c1*.nii'));
        if isempty(c1), c1 = dir(fullfile(sd, 'c1*.nii')); end
    else
        c1 = dir(fullfile(sd, 'c1*.nii'));
    end
    if isempty(c1)
        fprintf('%-45s NO c1\n', d(i).name);
        continue;
    end
    V = spm_vol(fullfile(base, c1(1).name));
    if exist(t1d, 'dir'), V = spm_vol(fullfile(t1d, c1(1).name)); end
    fprintf('%-45s c1 dim=%s dt=%s\n', d(i).name, mat2str(V.dim), spm_type(V.dt(1)));
end
end
