%% a9b_auditory_roi_extract.m
% 听觉皮层 ROI 提取 — 从 zFC 图中提取 Auditory 种子点的靶区值
%
% 种子点: Auditory_L, Auditory_R
% ROI: Heschl(79/80), STG(81/82), MTG(83/84), TP(85/86)
% 统计: MDD vs BD t 检验 + Cohen's d
%
% 输入: FC_Analysis/<subj>/zFC_Auditory_L/R.nii (MNI空间)
%       AAL_90_2x2x2.nii 图谱
% 输出: result/fMRI/FC/Auditory_ROI/

addpath(fullfile(fileparts(mfilename('fullpath')), 'utils'));
fMRI_path('add');
proj = project_root();

fc_root = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc', 'FC_Analysis');
mni_root = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc', 'FC_Analysis_MNI');
out_dir  = fullfile(proj, 'result', 'fMRI', 'FC', 'Auditory_ROI');
if ~exist(out_dir, 'dir'); mkdir(out_dir); end

% AAL 图谱（3mm MNI 空间）
aal_file = fullfile(proj, 'toolbox', 'fMRI常用工具包', 'fMRI常用工具包', ...
    'DPABI_V4.2_190919', 'Templates', 'AAL_61x73x61_YCG.nii');
if ~exist(aal_file, 'file')
    aal_file = fullfile(proj, 'toolbox', 'fMRI常用工具包', 'fMRI常用工具包', ...
        'DPABI_V4.2_190919', 'Templates', 'aal.nii');
end
assert(exist(aal_file, 'file') == 2, 'AAL 图谱未找到');

Vaal = spm_vol(aal_file);
aal_img = spm_read_vols(Vaal);
fprintf('AAL 图谱: %s [%s]\n', aal_file, sprintf('%d ', Vaal.dim));

% 听觉相关 ROI（AAL 索引）
% 79=Heschl_L, 80=Heschl_R
% 81=Temporal_Sup_L(STG), 82=Temporal_Sup_R
% 83=Temporal_Pole_Sup_L, 84=Temporal_Pole_Sup_R
% 85=Temporal_Mid_L(MTG), 86=Temporal_Mid_R
roi_labels = {'Heschl_L','Heschl_R','STG_L','STG_R','TP_L','TP_R','MTG_L','MTG_R'};
roi_idx    = [79, 80, 81, 82, 83, 84, 85, 86];

% 被试
si = subject_info();
subjects = si.subjects;
groups   = si.groups;
mdd_idx  = si.mdd_idx;
bd_idx   = si.bd_idx;

% 种子点
seeds = {'Auditory_L', 'Auditory_R'};

%% ====== 提取 ROI 值 ======
% AAL 重采样到第一张 FC 图的空间，然后直接体素索引提取
ref_f = fullfile(mni_root, subjects{1}, ['wzFC_' seeds{1} '.nii']);
if ~exist(ref_f, 'file'); ref_f = fullfile(fc_root, subjects{1}, ['FC_' seeds{1} '.nii']); end
assert(exist(ref_f, 'file') == 2, '参考 FC 图未找到');

% 重采样 AAL → FC 图空间
aal_reslice = fullfile(out_dir, 'AAL_resliced.nii');
if ~exist(aal_reslice, 'file')
    clear matlabbatch
    matlabbatch{1}.spm.spatial.coreg.write.ref = {ref_f};
    matlabbatch{1}.spm.spatial.coreg.write.source = {aal_file};
    matlabbatch{1}.spm.spatial.coreg.write.roptions.interp = 0;  % nearest neighbor
    matlabbatch{1}.spm.spatial.coreg.write.roptions.wrap = [0 0 0];
    matlabbatch{1}.spm.spatial.coreg.write.roptions.mask = 0;
    matlabbatch{1}.spm.spatial.coreg.write.roptions.prefix = 'r';
    spm_jobman('run', matlabbatch);
    [p, n, e] = fileparts(aal_file);
    movefile(fullfile(p, ['r' n e]), aal_reslice, 'f');
    fprintf('  AAL 重采样完成\n');
end

% 读重采样后的 AAL
Vaal_r = spm_vol(aal_reslice);
aal_r = spm_read_vols(Vaal_r);

results = struct();
for sd = 1:length(seeds)
    seed = seeds{sd};
    for r = 1:length(roi_labels)
        vals = nan(length(subjects), 1);
        mask = aal_r == roi_idx(r);
        if sum(mask(:)) == 0; continue; end
        for s = 1:length(subjects)
            f = fullfile(mni_root, subjects{s}, ['wzFC_' seed '.nii']);
            if ~exist(f, 'file')
                f = fullfile(fc_root, subjects{s}, ['FC_' seed '.nii']);
            end
            if ~exist(f, 'file'); continue; end
            V = spm_vol(f);
            img = spm_read_vols(V);
            % 验证维度匹配
            if ~isequal(size(img), size(mask))
                fprintf('  ⚠ %s: 维度不匹配 (FC:%s vs AAL:%s)，跳过\n', ...
                    subjects{s}, sprintf('%d ', size(img)), sprintf('%d ', size(mask)));
                continue;
            end
            vals(s) = mean(img(mask));
        end
        results.(seed).(roi_labels{r}) = vals;
    end
end

%% ====== 统计 ======
fprintf('\n===== Auditory 种子点 → 听觉 ROI =====\n');
fid = fopen(fullfile(out_dir, 'Auditory_ROI_stats.csv'), 'w');
fprintf(fid, 'Seed,ROI,MDD_mean,MDD_SD,BD_mean,BD_SD,T_stat,p_unc,Cohen_d\n');

for sd = 1:length(seeds)
    seed = seeds{sd};
    fprintf('\n--- %s ---\n', seed);
    for r = 1:length(roi_labels)
        roi = roi_labels{r};
        v = results.(seed).(roi);
        mdd_v = v(mdd_idx); bd_v = v(bd_idx);
        mdd_v = mdd_v(isfinite(mdd_v)); bd_v = bd_v(isfinite(bd_v));
        if length(mdd_v) < 2 || length(bd_v) < 2; continue; end
        [~, p, ~, stats] = ttest2(mdd_v, bd_v);
        sp = sqrt(((length(mdd_v)-1)*var(mdd_v)+(length(bd_v)-1)*var(bd_v))/(length(mdd_v)+length(bd_v)-2));
        d = (mean(mdd_v)-mean(bd_v)) / max(sp, eps);
        sig_mark = '';
        if p < 0.05; sig_mark = ' *'; end
        if p < 0.01; sig_mark = ' **'; end
        fprintf('  %s → %s: MDD=%.3f BD=%.3f t=%.2f p=%.4f d=%.2f%s\n', ...
            seed, roi, mean(mdd_v), mean(bd_v), stats.tstat, p, d, sig_mark);
        fprintf(fid, '%s,%s,%.6f,%.6f,%.6f,%.6f,%.4f,%.6f,%.4f\n', ...
            seed, roi, mean(mdd_v), std(mdd_v), mean(bd_v), std(bd_v), stats.tstat, p, d);
    end
end
fclose(fid);

% 保存个体值
T = table();
T.Subject = subjects';
T.Group = groups';
for sd = 1:length(seeds)
    for r = 1:length(roi_labels)
        v = results.(seeds{sd}).(roi_labels{r});
        col = [seeds{sd} '_' roi_labels{r}];
        T.(col) = v;
    end
end
writetable(T, fullfile(out_dir, 'Auditory_ROI_individual.csv'));

fprintf('\n✅ 输出: %s\n', out_dir);
fMRI_path('remove');
