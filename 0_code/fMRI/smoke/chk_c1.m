function chk_c1()
V = spm_vol('D:\MRI\result\fMRI\intermediate\preproc\preprocessed_v2\Jiang_Ming_Hao_P4353262_31518\T1Img\c1vol_0001.nii');
d = spm_read_vols(V);
fprintf('c1 min=%.4f max=%.4f mean=%.4f dtype=%s\n', min(d(:)), max(d(:)), mean(d(:)), spm_type(V.dt(1)));
V2 = spm_vol('D:\MRI\result\fMRI\intermediate\preproc\preprocessed_v2\Yu_Miao_Miao_P4339581_30907\T1Img\c1vol_0001.nii');
d2 = spm_read_vols(V2);
fprintf('c2 min=%.4f max=%.4f mean=%.4f dtype=%s\n', min(d2(:)), max(d2(:)), mean(d2(:)), spm_type(V2.dt(1)));
% check dartel template config object exists
cfg = spm_cfg_dartel;
fprintf('dartel cfg ok\n');
end
