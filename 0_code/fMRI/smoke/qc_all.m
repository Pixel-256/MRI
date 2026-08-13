function qc_all()
proj = 'D:\MRI';
addpath(fullfile(proj, 'Osprey', 'Toolbox_spm12', 'spm'));
spm('defaults', 'FMRI');
pv = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc', 'preprocessed_v2');
d = dir(pv); d = d([d.isdir]); d = d(~ismember({d.name}, {'.','..','RealignParameter'}));
fprintf('subject, srvol_n, dim, dtype, med_brain_std\n');
for i = 1:numel(d)
    fo = fullfile(pv, d(i).name, 'FinalOutput');
    sr = dir(fullfile(fo, 'srvol_*.nii'));
    if isempty(sr)
        fprintf('%s, 0, -, -, NA\n', d(i).name);
        continue;
    end
    V = spm_vol(fullfile(fo, sr(1).name));
    n = numel(sr);
    vi = unique(round(linspace(1, n, min(n, 60))));
    % first volume for brain mask
    m1 = spm_read_vols(V);
    bm = m1 > 0;
    tot = zeros(V.dim);
    sos = zeros(V.dim);
    for k = 1:numel(vi)
        dk = double(spm_read_vols(spm_vol(fullfile(fo, sr(vi(k)).name))));
        tot = tot + dk;
        sos = sos + dk.^2;
    end
    m = tot / numel(vi);
    vv = sos / numel(vi) - m.^2;
    sd = sqrt(max(vv, 0));
    med = median(sd(bm));
    fprintf('%s, %d, %s, %s, %.3f\n', d(i).name, n, mat2str(V.dim), spm_type(V.dt(1)), med);
    clear dk tot sos m vv sd m1;
end
end
