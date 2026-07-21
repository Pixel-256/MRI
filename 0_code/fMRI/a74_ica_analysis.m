%% a74_ica_analysis.m
% Pipeline 4 — 组 ICA + FNC 分析（GIFT）
%
% 输入: resampled_3mm.nii（4 名被试, 2 MDD + 2 BD）
% 流程:
%   1. GIFT 组 ICA（Infomax, 30 成分, 2 步 PCA）
%   2. 成分识别（模板相关 + 频谱特征 → DMN/SN/CEN）
%   3. FNC 功能网络连接 + 组间置换检验
% 输出: result/fMRI/ICA/

%% ====== 路径 ======
fMRI_path('add');
gift_root = 'D:\MRI\toolbox\fMRI常用工具包\gift\GroupICAT\icatb';
addpath(genpath(gift_root));
spm('defaults','FMRI');

subjects = {'Huang_Ji_P4312926_29631','Qian_Jin_Hao_P4354519_31578',...
            'Xiong_Yi_Qi_P4355644_31630','Zhang_Yan_P4314215_29685'};
groups   = {'MDD','MDD','BD','BD'};
n_subj   = length(subjects);
n_comp   = 30;
TR_sec   = 0.9;

ica_root  = 'D:\MRI\result\fMRI\intermediate\ICA';
stats_out = 'D:\MRI\result\fMRI\ICA\Stats';
if ~exist(stats_out,'dir'); mkdir(stats_out); end

fprintf('\n========================================\n');
fprintf('Pipeline 4: ICA 后处理 + FNC 分析\n');
fprintf('========================================\n');

%% ====== 第一步：运行 GIFT ICA（仅首次） ======
param_file = fullfile(ica_root, 'MDD_BD_ICA_ica_parameter_info.mat');
if ~exist(param_file, 'file')
    fprintf('>>> GIFT 批处理 ...\n');
    batch_file = fullfile(ica_root, 'MDD_BD_ICA_batch_config.m');
    if ~exist(batch_file, 'file')
        error('请先创建 batch config: MDD_BD_ICA_batch_config.m');
    end
    icatb_batch_file_run(batch_file);
else
    fprintf('>>> GIFT 结果已存在，直接加载\n');
end

%% ====== 第二步：加载 ICA 结果 ======
fprintf('>>> 加载 ICA 结果 ...\n');

% 组空间成分图（icasig: 30×57191）
load(fullfile(ica_root, 'MDD_BD_ICA_ica.mat'), 'icasig');
fprintf('  组空间成分图: %d 成分 × %d 体素\n', size(icasig,1), size(icasig,2));

% 脑掩膜
Vmask = spm_vol(fullfile(ica_root, 'MDD_BD_ICAMask.nii'));
mask3d = spm_read_vols(Vmask) > 0;
mask_idx = find(mask3d);
n_vox = length(mask_idx);
fprintf('  脑掩膜: %d 体素\n', n_vox);

% 重建 3D 成分图（59×94×93×30）
fprintf('  重建成分 3D 图 ...\n');
comp_3d = zeros(Vmask.dim(1), Vmask.dim(2), Vmask.dim(3), n_comp);
for c = 1:n_comp
    vol = zeros(Vmask.dim);
    vol(mask_idx) = icasig(c, :);
    comp_3d(:,:,:,c) = vol;
end

% 各被试时间序列（590×30 per subject）
fprintf('  加载各被试时间序列 ...\n');
subj_tc = zeros(n_subj, n_comp, 590);
for s = 1:n_subj
    f = fullfile(ica_root, sprintf('MDD_BD_ICA_sub%03d_timecourses_ica_s1_.nii', s));
    V = spm_vol(f);
    tc = spm_read_vols(V);   % [590×30×1]
    subj_tc(s, :, :) = tc';  % [30×590]
    fprintf('    被试 %d (%s): TC shape [%s]\n', s, subjects{s}, sprintf('%d ', size(tc)));
end

%% ====== 第三步：成分识别 ======
fprintf('>>> 成分识别 ...\n');

% 3a. 计算各成分的低频功率比（0.01-0.08 Hz / 0.01-0.25 Hz）
fprintf('  计算频谱特征 ...\n');
lf_ratio = zeros(n_comp, 1);
for c = 1:n_comp
    tc_mean = squeeze(mean(subj_tc(:, c, :), 1));  % 所有被试平均
    nfft = 2^nextpow2(590);
    f = (0:nfft-1)/nfft * (1/TR_sec);
    tc_fft = abs(fft(tc_mean, nfft));
    low = sum(tc_fft(f >= 0.01 & f <= 0.08));
    total = sum(tc_fft(f >= 0.01 & f <= 0.25));
    lf_ratio(c) = low / max(total, eps);
end

% 3b. 与 DMN 模板空间相关
fprintf('  模板匹配 ...\n');
tmpl_file = fullfile(gift_root, 'icatb_templates', 'rDMN_ICA_REST_3x3x3.nii');
if exist(tmpl_file, 'file')
    Vt = spm_vol(tmpl_file);
    tmpl = spm_read_vols(Vt);
    dmn_corr = zeros(n_comp, 1);
    for c = 1:n_comp
        % 将模板插值到成分空间（59×94×93）
        % 用最近邻插值
        [X,Y,Z] = ndgrid(1:Vmask.dim(1), 1:Vmask.dim(2), 1:Vmask.dim(3));
        % 成分体素坐标 → mm
        mm = Vmask.mat * [X(:) Y(:) Z(:) ones(prod(Vmask.dim),1)]';
        % mm → 模板体素坐标
        tv = Vt.mat \ mm;
        tv = round(tv(1:3,:))';
        % 取模板值
        valid = tv(:,1) >= 1 & tv(:,1) <= Vt.dim(1) & ...
                tv(:,2) >= 1 & tv(:,2) <= Vt.dim(2) & ...
                tv(:,3) >= 1 & tv(:,3) <= Vt.dim(3);
        tmpl_r = zeros(size(tv,1), 1);
        for k = find(valid)'
            tmpl_r(k) = tmpl(tv(k,1), tv(k,2), tv(k,3));
        end
        comp_v = double(comp_3d(:,:,:,c));
        r = corr(comp_v(mask_idx), tmpl_r(mask_idx));
        if ~isnan(r); dmn_corr(c) = r; end
    end
    fprintf('  DMN 模板相关计算完成\n');
else
    fprintf('  模板文件不存在，跳过 DMN 匹配\n');
    dmn_corr = zeros(n_comp, 1);
end

% 3c. 综合得分：DMN 候选 = DMN相关 + 低频功率
dmn_score = abs(dmn_corr) + lf_ratio * 0.3;
[~, comp_rank] = sort(dmn_score, 'descend');
fprintf('  DMN 候选成分（Top 5）:\n');
for k = 1:min(5, n_comp)
    c = comp_rank(k);
    fprintf('    IC%02d: DMN_r=%.3f, LF_ratio=%.3f, score=%.3f\n', ...
        c, dmn_corr(c), lf_ratio(c), dmn_score(c));
end

% 成分标签
comp_label = cell(n_comp, 1);
for c = 1:n_comp
    comp_label{c} = sprintf('IC%02d', c);
end
% 前 3 个 DMN 候选标记
for k = 1:min(3, n_comp)
    comp_label{comp_rank(k)} = sprintf('IC%02d_DMN', comp_rank(k));
end

%% ====== 第四步：FNC 分析 ======
fprintf('>>> FNC 分析 ...\n');
fnc_all = zeros(n_subj, n_comp, n_comp);
for s = 1:n_subj
    tc = squeeze(subj_tc(s, :, :))';  % 590×30
    fnc_all(s, :, :) = atanh(corr(tc));
end

%% ====== 第五步：组间置换检验 ======
fprintf('>>> 组间置换检验 (max-stat FWE, 5000 perm)...\n');
mdd_idx = find(strcmp(groups,'MDD'));
bd_idx  = find(strcmp(groups,'BD'));
n_mdd = length(mdd_idx);
n_bd  = length(bd_idx);

fnc_mdd = squeeze(mean(fnc_all(mdd_idx,:,:), 1));
fnc_bd  = squeeze(mean(fnc_all(bd_idx,:,:), 1));
fnc_diff = fnc_mdd - fnc_bd;

% 观测 t 值
fnc_t = zeros(n_comp, n_comp);
for i = 1:n_comp
    for j = 1:n_comp
        if i == j; continue; end
        [~,~,~,s] = ttest2(squeeze(fnc_all(mdd_idx,i,j)), squeeze(fnc_all(bd_idx,i,j)));
        fnc_t(i,j) = s.tstat;
    end
end

% 5000 次置换
n_perm = 5000;
max_t_null = zeros(n_perm, 1);
grp_vec = [ones(1,n_mdd), 2*ones(1,n_bd)];
for p = 1:n_perm
    if mod(p,1000)==0; fprintf('    置换 %d/%d\n', p, n_perm); end
    idx = randperm(n_subj);
    pg = grp_vec(idx);
    pm = find(pg==1); pb = find(pg==2);
    mt = 0;
    for i = 1:n_comp-1
        for j = i+1:n_comp
            [~,~,~,s] = ttest2(squeeze(fnc_all(pm,i,j)), squeeze(fnc_all(pb,i,j)));
            t = abs(s.tstat);
            if t > mt; mt = t; end
        end
    end
    max_t_null(p) = mt;
end

% p_FWE
p_fwe = ones(n_comp, n_comp);
for i = 1:n_comp
    for j = 1:n_comp
        if isfinite(fnc_t(i,j))
            p_fwe(i,j) = mean(max_t_null >= abs(fnc_t(i,j)));
        end
    end
end

% Cohen's d
fnc_d = zeros(n_comp, n_comp);
for i = 1:n_comp
    for j = 1:n_comp
        x = squeeze(fnc_all(mdd_idx,i,j));
        y = squeeze(fnc_all(bd_idx,i,j));
        sp = sqrt(((n_mdd-1)*var(x) + (n_bd-1)*var(y)) / (n_mdd+n_bd-2));
        fnc_d(i,j) = (mean(x) - mean(y)) / max(sp, eps);
    end
end

fprintf('  完成！显著连接数 (p_FWE<0.05): %d\n', sum(p_fwe(:)<0.05));

%% ====== 第六步：保存结果 ======
fprintf('>>> 保存结果 ...\n');

% MAT
save(fullfile(ica_root, 'MDD_BD_ICA_results.mat'), ...
    'comp_3d','mask3d','subj_tc','fnc_all','fnc_mdd','fnc_bd','fnc_diff',...
    'fnc_t','p_fwe','fnc_d','comp_label','dmn_corr','lf_ratio','dmn_score',...
    'subjects','groups','-v7.3');
fprintf('  MAT: MDD_BD_ICA_results.mat\n');

% FNC 统计 CSV
fid = fopen(fullfile(stats_out, 'ICA_FNC_group_stats.csv'), 'w');
fprintf(fid, 'Comp_i,Comp_j,MDD_mean,BD_mean,Diff,T_stat,p_FWE,Cohen_d\n');
for i = 1:n_comp
    for j = i+1:n_comp
        fprintf(fid, '%d,%d,%.6f,%.6f,%.6f,%.4f,%.6f,%.4f\n', ...
            i,j,fnc_mdd(i,j),fnc_bd(i,j),fnc_diff(i,j),fnc_t(i,j),p_fwe(i,j),fnc_d(i,j));
    end
end
fclose(fid);
fprintf('  CSV: ICA_FNC_group_stats.csv (%d edges)\n', n_comp*(n_comp-1)/2);

% 成分映射 CSV
fid = fopen(fullfile(stats_out, 'ICA_component_mapping.csv'), 'w');
fprintf(fid, 'Comp,Label,DMN_corr,LowFreqPower\n');
for c = 1:n_comp
    fprintf(fid, '%d,%s,%.4f,%.4f\n', c, comp_label{c}, dmn_corr(c), lf_ratio(c));
end
fclose(fid);
fprintf('  CSV: ICA_component_mapping.csv\n');

% FNC 均值矩阵
fid = fopen(fullfile(stats_out, 'ICA_FNC_group_mean.csv'), 'w');
hdr = sprintf('IC%02d,', 1:n_comp);
fprintf(fid, ',%s\n', hdr(1:end-1));
for i = 1:n_comp
    fprintf(fid, 'IC%02d,%s\n', i, sprintf('%.6f,', fnc_mdd(i,:)));
end
fclose(fid);
fprintf('  CSV: ICA_FNC_group_mean.csv\n');

fprintf('\n✅ a74 ICA 分析完成！\n');
fprintf('   结果: %s\n', stats_out);
fprintf('   中间数据: %s\n', ica_root);
