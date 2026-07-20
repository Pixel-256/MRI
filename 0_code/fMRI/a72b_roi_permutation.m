%% a72b_roi_permutation.m
% ReHo / fALFF ROI 置换检验
% 在 22 种子 ROI 处取值, 逐 ROI t 检验 + max-statistic 校正

addpath(fullfile(fileparts(mfilename('fullpath')), 'utils'));
fMRI_path('add');

result_root = 'D:\MRI\result\fMRI\intermediate\preproc';
reho_root = fullfile(result_root, 'ReHo');
falff_root = fullfile(result_root, 'fALFF');
out_root = 'D:\MRI\result\fMRI\intermediate\FC_ReHo_fALFF_ROIStats';
if ~exist(out_root, 'dir'); mkdir(out_root); end

%% 种子坐标
coord = [
    -42 34 28;   42 34 28;   0 36 16;    0 30 -10;   -14 -18 8;   14 -18 8;
    -24 -4 -20;  24 -4 -20; -38 10 -6;   38 10 -6;   -30 -22 -12; 30 -22 -12;
    0 52 -6;    -28 40 -14; 28 40 -14;   0 -54 28;   -44 -24 8;   44 -24 8;
    -12 8 8;     12 8 8;    0 -52 28;   -12 10 -8
];
seed_names = {'DLPFC_L','DLPFC_R','rACC','sgACC','Thalamus_L','Thalamus_R',...
              'Amygdala_L','Amygdala_R','Insula_L','Insula_R',...
              'Hippocampus_L','Hippocampus_R','mPFC','OFC_L','OFC_R',...
              'Precuneus','Auditory_L','Auditory_R','Caudate_L','Caudate_R',...
              'PCC','NAcc_L'};
n_roi = 22;

%% 被试
subjects = {
    'Huang_Ji_P4312926_29631'
    'Qian_Jin_Hao_P4354519_31578'
    'Xiong_Yi_Qi_P4355644_31630'
    'Zhang_Yan_P4314215_29685'
};
grp = [1; 1; 2; 2];  % 1=MDD, 2=BD

n1 = sum(grp==1); n2 = sum(grp==2);

for metric = {'ReHo', 'fALFF'}
    m = metric{1};
    if strcmp(m, 'ReHo'); data_root = reho_root; else data_root = falff_root; end
    fprintf('\n===== %s =====\n', m);

    % 提取每个被试在每个 ROI 的均值 (使用平滑后数据 _s6)
    vals = nan(n_roi, length(subjects));
    for s = 1:length(subjects)
        f = fullfile(data_root, [subjects{s} '_' m '_s6.nii']);
        if ~exist(f, 'file')
            f = fullfile(data_root, [subjects{s} '_' m '.nii']);
            if ~exist(f, 'file'); fprintf('  跳过 %s\n', subjects{s}); continue; end
        end
        V = spm_vol(f);
        dat = spm_read_vols(V);
        for r = 1:n_roi
            vx = V.mat \ [coord(r,:) 1]'; vx = round(vx(1:3));
            [X, Y, Z] = ndgrid(max(1,vx(1)-2):min(V.dim(1),vx(1)+2), ...
                               max(1,vx(2)-2):min(V.dim(2),vx(2)+2), ...
                               max(1,vx(3)-2):min(V.dim(3),vx(3)+2));
            idx = sub2ind(V.dim, X(:), Y(:), Z(:));
            v = dat(idx); v = v(isfinite(v));
            if ~isempty(v); vals(r,s) = mean(v); end
        end
    end

    % 逐 ROI t 检验（跳过 NaN 被试）
    obs_t = zeros(n_roi, 1);
    obs_p = zeros(n_roi, 1);
    obs_d = zeros(n_roi, 1);
    for r = 1:n_roi
        x1 = vals(r, grp==1); x2 = vals(r, grp==2);
        x1 = x1(isfinite(x1)); x2 = x2(isfinite(x2));
        if length(x1)>=2 && length(x2)>=2
            [h, p, ci, stats] = ttest2(x1, x2);
            s1 = std(x1); s2 = std(x2);
            pooled_sd = sqrt(((n1-1)*s1^2 + (n2-1)*s2^2) / (n1+n2-2));
            obs_t(r) = stats.tstat;
            obs_p(r) = p;
            obs_d(r) = (mean(x1) - mean(x2)) / pooled_sd;
        end
    end

    % 置换检验（跳过 NaN）
    n_perm = 5000;
    max_t_null = zeros(n_perm, 1);
    for perm = 1:n_perm
        grp_perm = grp(randperm(length(grp)));
        t_max = 0;
        for r = 1:n_roi
            x1 = vals(r, grp_perm==1); x2 = vals(r, grp_perm==2);
            x1 = x1(isfinite(x1)); x2 = x2(isfinite(x2));
            if length(x1)>=2 && length(x2)>=2
                [~, ~, ~, stats] = ttest2(x1, x2);
                t_max = max(t_max, abs(stats.tstat));
            end
        end
        max_t_null(perm) = t_max;
        if mod(perm, 500) == 0; fprintf('  %s perm %d / %d\n', m, perm, n_perm); end
    end

    % FWE 校正
    p_fwe = zeros(n_roi, 1);
    for r = 1:n_roi
        p_fwe(r) = mean(max_t_null >= abs(obs_t(r)));
    end

    % 保存
    save(fullfile(out_root, [m '_permutation.mat']), 'obs_t', 'obs_p', 'obs_d', 'p_fwe', 'vals', ...
         'max_t_null', 'n1', 'n2', 'n_perm');

    fid = fopen(fullfile(out_root, [m '_roi_stats.csv']), 'w');
    fprintf(fid, 'ROI,T_obs,p_uncorrected,p_FWE(max-stat),Cohen_d,MDD_mean,BD_mean\n');
    for r = 1:n_roi
        mdd_m = mean(vals(r, grp==1), 'omitnan');
        bd_m  = mean(vals(r, grp==2), 'omitnan');
        fprintf(fid, '%s,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f\n', seed_names{r}, obs_t(r), obs_p(r), p_fwe(r), obs_d(r), mdd_m, bd_m);
    end
    fclose(fid);
    fprintf('  %s 完成\n', m);
end

fprintf('\n✅ 完成! 输出: %s\n', out_root);
fMRI_path('remove');
