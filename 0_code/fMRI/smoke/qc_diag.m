function qc_diag()
proj = 'D:\MRI';
addpath(fullfile(proj, 'Osprey', 'Toolbox_spm12', 'spm'));
spm('defaults', 'FMRI');
fo = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc', 'preprocessed_v2', 'Jiang_Ming_Hao_P4353262_31518', 'FinalOutput');
sr = dir(fullfile(fo, 'srvol_*.nii'));
fprintf('n=%d\n', numel(sr));
V = spm_vol(fullfile(fo, sr(1).name));
fprintf('dim=%s dt=%s\n', mat2str(V.dim), spm_type(V.dt(1)));
% full std over all 590 volumes (slice-averaged for speed)
tot = zeros(V.dim(1), V.dim(2), V.dim(3));
sos = zeros(V.dim(1), V.dim(2), V.dim(3));
m1 = spm_read_vols(spm_vol(fullfile(fo, sr(1).name)));
bm = m1 > 0;
fprintf('brain voxels=%d (%.1f%%)\n', sum(bm(:)), 100*sum(bm(:))/numel(bm));
n = numel(sr);
for k = 1:n
    d = double(spm_read_vols(spm_vol(fullfile(fo, sr(k).name))));
    tot = tot + d;
    sos = sos + d.^2;
end
mu = tot / n;
var_ = sos/n - mu.^2;
sd = sqrt(max(var_, 0));
med = median(sd(bm));
pct = prctile(sd(bm), [5 25 50 75 95]);
fprintf('median std (full %d vols)=%.3f\n', n, med);
fprintf('pct5/25/50/75/95=%.3f %.3f %.3f %.3f %.3f\n', pct(1), pct(2), pct(3), pct(4), pct(5));
fprintf('mean std=%.3f\n', mean(sd(bm)));
end
