function raw_qc()
proj = 'D:\MRI';
addpath(fullfile(proj, 'Osprey', 'Toolbox_spm12', 'spm'));
spm('defaults', 'FMRI');
nr = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc', 'NIfTI');
for subj = {'Jiang_Ming_Hao_P4353262_31518', 'Huang_Ji_P4312926_29631', 'Xiong_Yi_Qi_P4355644_31630', 'Cheng_Qin_Ting_P4304019_29211'}
    bd = dir(fullfile(nr, subj{1}, '*Ax_BOLD'));
    if isempty(bd), fprintf('%s: no BOLD dir\n', subj{1}); continue; end
    f = dir(fullfile(nr, subj{1}, bd(1).name, '*.nii'));
    if numel(f) > 600, f = f(1:600); end
    V = spm_vol(fullfile(nr, subj{1}, bd(1).name, f(1).name));
    fprintf('%s raw: n=%d dim=%s dt=%s\n', subj{1}, numel(f), mat2str(V.dim), spm_type(V.dt(1)));
    vi = unique(round(linspace(1, numel(f), min(numel(f), 40))));
    m1 = spm_read_vols(V);
    bm = m1 > 0;
    tot = zeros(V.dim); sos = zeros(V.dim);
    for k = 1:numel(vi)
        dk = double(spm_read_vols(spm_vol(fullfile(nr, subj{1}, bd(1).name, f(vi(k)).name))));
        tot = tot + dk; sos = sos + dk.^2;
    end
    m = tot/numel(vi); vv = sos/numel(vi) - m.^2;
    sd = sqrt(max(vv,0));
    fprintf('  raw median brain std=%.3f\n', median(sd(bm)));
    clear dk tot sos m vv sd m1;
end
end
