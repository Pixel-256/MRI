%% batch_fc_analysis.m
% 静息态功能连接分析（种子点→全脑）
% 基于 SPM12 + DPABI (y_SCA)

addpath(fullfile(fileparts(mfilename('fullpath')), 'utils'));
fMRI_path('add');

%% 配置
proj = project_root();
result_root = fullfile(proj, 'result', 'fMRI', 'intermediate', 'preproc');
nifti_root = fullfile(result_root, 'NIfTI');
output_root = fullfile(result_root, 'preprocessed_v2');
fc_root = fullfile(result_root, 'FC_Analysis');
if ~exist(fc_root, 'dir'); mkdir(fc_root); end

% 分组配置（从 subject_info 读取）
si = subject_info();
group_info = [si.subjects; si.groups]';
group_file = fullfile(proj, 'data', 'Profile', '副本患者收集表.xlsx');  % 备用

% 种子点定义 (MNI 坐标 mm, 半径 mm)
seeds = struct();
% 认知控制
seeds(1).name = 'DLPFC_L';    seeds(1).coord = [-42 34 28];  seeds(1).r = 6;
seeds(2).name = 'DLPFC_R';    seeds(2).coord = [42 34 28];   seeds(2).r = 6;
% 前扣带回
seeds(3).name = 'rACC';       seeds(3).coord = [0 36 16];    seeds(3).r = 6;
seeds(4).name = 'sgACC';      seeds(4).coord = [0 30 -10];   seeds(4).r = 6;
% 丘脑
seeds(5).name = 'Thalamus_L'; seeds(5).coord = [-14 -18 8];  seeds(5).r = 6;
seeds(6).name = 'Thalamus_R'; seeds(6).coord = [14 -18 8];   seeds(6).r = 6;
% 杏仁核
seeds(7).name = 'Amygdala_L'; seeds(7).coord = [-24 -4 -20]; seeds(7).r = 6;
seeds(8).name = 'Amygdala_R'; seeds(8).coord = [24 -4 -20];  seeds(8).r = 6;
% 脑岛
seeds(9).name = 'Insula_L';   seeds(9).coord = [-38 10 -6];  seeds(9).r = 6;
seeds(10).name = 'Insula_R';  seeds(10).coord = [38 10 -6];  seeds(10).r = 6;
% 海马
seeds(11).name = 'Hippocampus_L'; seeds(11).coord = [-30 -22 -12]; seeds(11).r = 6;
seeds(12).name = 'Hippocampus_R'; seeds(12).coord = [30 -22 -12]; seeds(12).r = 6;
% 内侧前额叶
seeds(13).name = 'mPFC';      seeds(13).coord = [0 52 -6];   seeds(13).r = 6;
% 眶额皮层
seeds(14).name = 'OFC_L';     seeds(14).coord = [-28 40 -14]; seeds(14).r = 6;
seeds(15).name = 'OFC_R';     seeds(15).coord = [28 40 -14];  seeds(15).r = 6;
% 楔前叶
seeds(16).name = 'Precuneus'; seeds(16).coord = [0 -54 28];  seeds(16).r = 6;
% 听觉皮层
seeds(17).name = 'Auditory_L'; seeds(17).coord = [-44 -24 8]; seeds(17).r = 6;
seeds(18).name = 'Auditory_R'; seeds(18).coord = [44 -24 8];  seeds(18).r = 6;
% 尾状核
seeds(19).name = 'Caudate_L'; seeds(19).coord = [-12 8 8];   seeds(19).r = 6;
seeds(20).name = 'Caudate_R'; seeds(20).coord = [12 8 8];    seeds(20).r = 6;
% 后扣带回
seeds(21).name = 'PCC';       seeds(21).coord = [0 -52 28];  seeds(21).r = 6;
% 伏隔核
seeds(22).name = 'NAcc_L';    seeds(22).coord = [-12 10 -8]; seeds(22).r = 6;

% FC 参数
params.TR = 0.9;
params.filter = [0.01 0.08];
params.detrend = true;
params.reslice_vox = [3 3 3];  % 降采样体素大小(mm)，MNI空间默认1.5mm太大会内存溢出
params.brain_mask = 'auto';  % 脑掩膜: 'auto'(自动从数据生成) 或 nii文件路径

target_bold = 'Ax_BOLD';

%% 扫描被试
fprintf('扫描被试...\n');
subj_dirs = dir(nifti_root);
subj_dirs = subj_dirs([subj_dirs.isdir]);
subj_dirs = subj_dirs(~ismember({subj_dirs.name}, {'.','..','DICOM','results', ...
    'conversion_report.xlsx','conversion_results.mat','preprocessed','preprocessed_v2'}));
fprintf('找到 %d 个被试\n', length(subj_dirs));

%% 建立分组映射
group_map = containers.Map();
if isempty(group_info)
    warning('group_info 为空，请填写分组信息，否则无法进行组比较');
end
% 优选手动配置
for i = 1:size(group_info, 1)
    group_map(group_info{i,1}) = group_info{i,2};
end
% 尝试从 Excel 补充
if exist(group_file, 'file')
    try
        opts = detectImportOptions(group_file);
        opts.VariableNamingRule = 'preserve';
        T = readtable(group_file, opts);
        for row = 1:size(T,1)
            row_vals = table2cell(T(row,:));
            subj_name = '';
            subj_group = '';
            for c = 1:length(row_vals)
                val = row_vals{c};
                if ischar(val) || isstring(val)
                    val = char(val);
                    if contains(val, 'MDD', 'IgnoreCase', true) || contains(val, 'BD', 'IgnoreCase', true)
                        subj_group = upper(strtrim(val));
                    elseif ~isempty(strtrim(val)) && isempty(subj_name)
                        for s = 1:length(subj_dirs)
                            if contains(subj_dirs(s).name, strtrim(val), 'IgnoreCase', true)
                                subj_name = subj_dirs(s).name;
                                break;
                            end
                        end
                    end
                end
            end
            if ~isempty(subj_name) && ~isempty(subj_group)
                group_map(subj_name) = subj_group;
            end
        end
        fprintf('从 Excel 读取了 %d 个分组\n', group_map.Count - size(group_info,1));
    catch ME
        fprintf('Excel 读取失败: %s\n', ME.message);
    end
end

% 未分组的标记为 Unknown
for s = 1:length(subj_dirs)
    if ~group_map.isKey(subj_dirs(s).name)
        group_map(subj_dirs(s).name) = 'Unknown';
    end
end

%% 查找预处理结果
fprintf('\n查找预处理结果...\n');
valid_subjects = {};
bold_files = {};

for s = 1:length(subj_dirs)
    subj_name = subj_dirs(s).name;
    subj_output = fullfile(output_root, subj_name);
    final_dir = fullfile(subj_output, 'FinalOutput');

    % 尝试多种可能的 4D 文件
    candidates = {
        fullfile(final_dir, 'w*.nii');
        fullfile(final_dir, 'wtemp_4d_dartel.nii');
        fullfile(final_dir, 'merged_4d.nii');
    };
    src_4d = '';
    for c = 1:length(candidates)
        f = dir(candidates{c});
        if ~isempty(f)
            src_4d = fullfile(f(1).folder, f(1).name);
            break;
        end
    end

    if isempty(src_4d)
        fprintf('  ⏭ %s: 无归一化数据\n', subj_name);
        continue;
    end

    valid_subjects{end+1} = subj_name;
    bold_files{end+1} = src_4d;
    fprintf('  ✓ %s [%s]: %s\n', subj_name, group_map(subj_name), src_4d);
end
fprintf('共 %d 个被试\n', length(valid_subjects));

if length(valid_subjects) < 2; error('被试数量不足'); end

%% 逐被试种子点 FC
fprintf('\n========================================\n');
fprintf('种子点 FC 计算\n');
fprintf('========================================\n');

for s = 1:length(valid_subjects)
    subj_name = valid_subjects{s};
    subj_fc_dir = fullfile(fc_root, subj_name);
    if ~exist(subj_fc_dir, 'dir'); mkdir(subj_fc_dir); end

    fprintf('\n[%d/%d] %s\n', s, length(valid_subjects), subj_name);

    % 降采样至 3mm（SPM coreg write + 轴对齐参考图像，正确处理旋转矩阵）
    src_4d = bold_files{s};
    resliced_4d = fullfile(subj_fc_dir, 'resampled_3mm.nii');
    if exist(resliced_4d, 'file')
        try
            check_bold_qc(resliced_4d, 10, 'error');
        catch ME
            fprintf('  QC fail, delete and rebuild: %s\n', ME.message);
            delete(resliced_4d);
        end
    end
    if ~exist(resliced_4d, 'file')
        fprintf('  降采样至 3mm...\n');

        % 1) 从原始数据的 world-space bbox 创建轴对齐 3mm 参考图像
        V = spm_vol(src_4d);
        corners_vx = [1 1 1; V(1).dim(1) 1 1; 1 V(1).dim(2) 1; V(1).dim(1) V(1).dim(2) 1;
                      1 1 V(1).dim(3); V(1).dim(1) 1 V(1).dim(3); 1 V(1).dim(2) V(1).dim(3); V(1).dim(1) V(1).dim(2) V(1).dim(3)]';
        corners_mm = V(1).mat * [corners_vx; ones(1, 8)];
        mn = min(corners_mm(1:3,:), [], 2);
        mx = max(corners_mm(1:3,:), [], 2);

        new_vox = params.reslice_vox(:);
        new_dim = floor((mx - mn) ./ new_vox)' + 1;
        new_mat = [new_vox(1) 0 0 mn(1);
                    0 new_vox(2) 0 mn(2);
                    0 0 new_vox(3) mn(3);
                    0 0 0 1];

        ref_3mm = fullfile(subj_fc_dir, 'ref_3mm.nii');
        ref_nii = nifti;
        ref_nii.dat = file_array(ref_3mm, [new_dim 1], 'FLOAT32');
        ref_nii.mat = new_mat;
        ref_nii.mat0 = new_mat;
        create(ref_nii);
        fprintf('    参考图像: %d×%d×%d, 体素 %.1f×%.1f×%.1f\n', ...
            new_dim(1), new_dim(2), new_dim(3), new_vox(1), new_vox(2), new_vox(3));

        % 2) SPM coreg write 重采样（逐 volume 处理 4D 数据）
        clear matlabbatch;
        matlabbatch{1}.spm.spatial.coreg.write.ref = {ref_3mm};
        matlabbatch{1}.spm.spatial.coreg.write.source = {src_4d};
        matlabbatch{1}.spm.spatial.coreg.write.roptions.interp = 1;
        matlabbatch{1}.spm.spatial.coreg.write.roptions.wrap = [0 0 0];
        matlabbatch{1}.spm.spatial.coreg.write.roptions.mask = 0;
        matlabbatch{1}.spm.spatial.coreg.write.roptions.prefix = 'r';
        spm_jobman('run', matlabbatch);

        % 3) 结果文件在源目录（带 r 前缀），复制到 FC 目录
        [src_dir, src_base, src_ext] = fileparts(src_4d);
        r_result = fullfile(src_dir, ['r' src_base src_ext]);
        if ~exist(r_result, 'file')
            error('降采样失败: %s 未生成', r_result);
        end
        % 用 system 命令复制（copyfile 在中文路径下 batch 模式可能失败）
        [copy_ok, ~] = system(['copy "' r_result '" "' resliced_4d '" > nul']);
        if copy_ok ~= 0
            error('降采样失败: copyfile 错误 %d', copy_ok);
        end
        delete(r_result);

        % 清理临时参考文件
        if exist(ref_3mm, 'file'); delete(ref_3mm); end

        if ~exist(resliced_4d, 'file')
            error('降采样失败: %s 移动失败', resliced_4d);
        end
    end
    check_bold_qc(resliced_4d, 10, 'error');
    bold_files{s} = resliced_4d;

    % 从降采样后的 3mm 数据生成脑掩膜
    V = spm_vol(resliced_4d);
    first_vol = spm_read_vols(V(1));
    mask_data = (first_vol > mean(first_vol(first_vol > 0)) * 0.3);
    fprintf('  3mm 脑掩膜: %d 体素\n', sum(mask_data(:)));

    % 逐种子点计算 FC（使用 y_SCA）
    for seed_idx = 1:length(seeds)
        seed = seeds(seed_idx);
        fprintf('  %s...', seed.name);

        % 种子点输出文件
        fc_file = fullfile(subj_fc_dir, ['FC_' seed.name '.nii']);

        % y_SCA 的 ROIDef 格式：{坐标; 半径} 或 nii 文件
        roi_def = {[seed.coord, seed.r]};

        try
            [FCBrain, Header] = y_SCA(...
                bold_files{s}, ...     % 4D 数据
                roi_def, ...           % 种子点定义
                fc_file, ...           % 输出文件
                '', ...                % 掩膜（空=全脑）
                0, ...                 % IsMultipleLabel
                params.detrend, ...    % 去趋势·
                params.filter, ...     % 带通滤波
                params.TR, ...         % TR
                '', ...                % TemporalMask
                'cut', ...             % ScrubbingMethod
                'BeforeFiltering', ... % ScrubbingTiming
                [], ...                % Header
                10);                   % CUTNUMBER
            fprintf(' ✓\n');
        catch ME
            fprintf(' 失败: %s\n', ME.message);
        end
    end
end

%% 导出 BrainNet .node 文件（从 MNI 空间 wzFC 提取各种子点 FC 值）
fprintf('\n导出 .node 文件...\n');
mni_root = fullfile(result_root, 'FC_Analysis_MNI');
node_dir = fullfile(fc_root, 'NodeFiles');
if ~exist(node_dir, 'dir'); mkdir(node_dir); end

for s = 1:length(valid_subjects)
    subj_name = valid_subjects{s};
    group = group_map(subj_name);

    % 每行: X Y Z 颜色值 大小 标签（BrainNet .node 标准 6 列格式）

    % 写入 .node 文件
    node_file = fullfile(node_dir, sprintf('%s_%s.node', subj_name, group));
    fid = fopen(node_file, 'w');
    for seed_idx = 1:length(seeds)
        seed = seeds(seed_idx);
        mni_file = fullfile(mni_root, subj_name, ['wzFC_' seed.name '.nii']);

        if ~exist(mni_file, 'file')
            mni_file = fullfile(fc_root, subj_name, ['zFC_' seed.name '.nii']);
        end
        if ~exist(mni_file, 'file')
            fprintf(fid, '%.1f %.1f %.1f %.4f %d %s\n', ...
                    seed.coord(1), seed.coord(2), seed.coord(3), 0, seed.r, seed.name);
            continue;
        end

        V = spm_vol(mni_file);
        vx = V.mat \ [seed.coord(:); 1];
        vx = round(vx(1:3));

        if any(vx < 1) || vx(1) > V.dim(1) || vx(2) > V.dim(2) || vx(3) > V.dim(3)
            fprintf(fid, '%.1f %.1f %.1f %.4f %d %s\n', ...
                    seed.coord(1), seed.coord(2), seed.coord(3), 0, seed.r, seed.name);
            continue;
        end

        [x, y, z] = ndgrid(max(1,vx(1)-1):min(V.dim(1),vx(1)+1), ...
                            max(1,vx(2)-1):min(V.dim(2),vx(2)+1), ...
                            max(1,vx(3)-1):min(V.dim(3),vx(3)+1));
        vals = spm_sample_vol(V, x(:), y(:), z(:), 1);
        fc_val = mean(vals(isfinite(vals)));

        fprintf(fid, '%.1f %.1f %.1f %.4f %d %s\n', ...
                seed.coord(1), seed.coord(2), seed.coord(3), fc_val, seed.r, seed.name);
    end
    fclose(fid);
    fprintf('  ✓ %s -> %s\n', subj_name, node_file);
end

% 组平均 .node
if exist(fullfile(mni_root, 'Group_Mean'), 'dir')
    node_file = fullfile(node_dir, 'MDD_mean.node');
    fid = fopen(node_file, 'w');
    for seed_idx = 1:length(seeds)
        seed = seeds(seed_idx);
        mni_file = fullfile(mni_root, 'Group_Mean', ['MDD_mean_wzFC_' seed.name '.nii']);
        if ~exist(mni_file, 'file')
            fprintf(fid, '%.1f %.1f %.1f %.4f %d %s\n', ...
                    seed.coord(1), seed.coord(2), seed.coord(3), 0, seed.r, seed.name);
            continue;
        end
        V = spm_vol(mni_file);
        vx = V.mat \ [seed.coord(:); 1];
        vx = round(vx(1:3));
        if any(vx < 1) || vx(1) > V.dim(1) || vx(2) > V.dim(2) || vx(3) > V.dim(3)
            fprintf(fid, '%.1f %.1f %.1f %.4f %d %s\n', ...
                    seed.coord(1), seed.coord(2), seed.coord(3), 0, seed.r, seed.name);
            continue;
        end
        [x, y, z] = ndgrid(max(1,vx(1)-1):min(V.dim(1),vx(1)+1), ...
                            max(1,vx(2)-1):min(V.dim(2),vx(2)+1), ...
                            max(1,vx(3)-1):min(V.dim(3),vx(3)+1));
        vals = spm_sample_vol(V, x(:), y(:), z(:), 1);
        fc_val = mean(vals(isfinite(vals)));
        fprintf(fid, '%.1f %.1f %.1f %.4f %d %s\n', ...
                seed.coord(1), seed.coord(2), seed.coord(3), fc_val, seed.r, seed.name);
    end
    fclose(fid);
    fprintf('  ✓ MDD_mean -> %s\n', node_file);
end
fprintf('Node 文件目录: %s\n', node_dir);

fprintf('\n========================================\n');
fprintf('FC 分析完成!\n');
fprintf('输出目录: %s\n', fc_root);
fprintf('========================================\n');


fMRI_path('remove');
