%% setup.m — 环境验证脚本
% 运行此脚本检查依赖是否完整

fprintf('========================================\n');
fprintf('海马 fMRI 分析 — 环境验证\n');
fprintf('========================================\n\n');

root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'code', 'utils'));
addpath(fullfile(root, 'code'));

%% 1. 项目根目录
try
    proj = project_root();
    fprintf('✅ 项目根目录: %s\n', proj);
catch ME
    fprintf('❌ project_root 失败: %s\n', ME.message);
end

%% 2. SPM12
spm_dir = fullfile(root, 'toolbox', 'spm12');
if exist(spm_dir, 'dir')
    fprintf('✅ SPM12: %s\n', spm_dir);
else
    fprintf('❌ SPM12 未找到，请安装到 toolbox/spm12/\n');
end

%% 3. DPABI
dpabi_dir = fullfile(root, 'toolbox', 'dpabi');
if exist(dpabi_dir, 'dir')
    fprintf('✅ DPABI: %s\n', dpabi_dir);
else
    fprintf('❌ DPABI 未找到，请安装到 toolbox/dpabi/\n');
end

%% 4. dcm2niix
dcm2niix = fullfile(root, 'toolbox', 'dcm2niix', 'dcm2niix.exe');
if exist(dcm2niix, 'file')
    fprintf('✅ dcm2niix: %s\n', dcm2niix);
else
    % 也检查其他平台
    dcm2niix_nix = fullfile(root, 'toolbox', 'dcm2niix', 'dcm2niix');
    if exist(dcm2niix_nix, 'file')
        fprintf('✅ dcm2niix: %s\n', dcm2niix_nix);
    else
        fprintf('❌ dcm2niix 未找到，请安装到 toolbox/dcm2niix/\n');
    end
end

%% 5. GIFT
gift_dir = fullfile(root, 'toolbox', 'gift');
if exist(gift_dir, 'dir')
    fprintf('✅ GIFT: %s\n', gift_dir);
else
    fprintf('❌ GIFT 未找到，请安装到 toolbox/gift/\n');
end

%% 6. BCT
bct_dir = fullfile(root, 'toolbox', 'bct');
if exist(bct_dir, 'dir')
    fprintf('✅ BCT: %s\n', bct_dir);
else
    fprintf('❌ BCT 未找到，请安装到 toolbox/bct/\n');
end

%% 7. BrainNet
bn_dir = fullfile(root, 'toolbox', 'brainnet');
if exist(bn_dir, 'dir')
    fprintf('✅ BrainNet Viewer: %s\n', bn_dir);
else
    fprintf('❌ BrainNet 未找到，请安装到 toolbox/brainnet/\n');
end

%% 8. 数据
data_dir = fullfile(root, 'data', 'hippocampus', '海马fMRI');
if exist(data_dir, 'dir')
    d = dir(data_dir);
    d = d([d.isdir]);
    d = d(~ismember({d.name}, {'.','..'}));
    fprintf('✅ 数据目录: %s (%d 个文件夹)\n', data_dir, length(d));
else
    fprintf('❌ 数据目录未找到，请将数据放入 data/hippocampus/海马fMRI/\n');
end

%% 9. 分组信息
fprintf('\n--- 分组信息 ---\n');
try
    si = a_hip_subject_info();
    fprintf('  被试数: %d 人, %d 个 run\n', si.n_subj, si.n_run);
    fprintf('  Real: %d, Sham: %d\n', sum(strcmp(si.group,'Real')), sum(strcmp(si.group,'Sham')));
    if sum(strcmp(si.group,'Real')) == 0 && sum(strcmp(si.group,'Sham')) == 0
        fprintf('  ⚠️  分组未填写! 请编辑 a_hip_subject_info.m\n');
    end
catch ME
    fprintf('  ❌ a_hip_subject_info 加载失败: %s\n', ME.message);
end

%% 10. fMRI_path
fprintf('\n--- fMRI 路径 ---\n');
try
    fMRI_path('add');
    fMRI_path('remove');
    fprintf('✅ fMRI_path 正常\n');
catch ME
    fprintf('❌ fMRI_path 失败: %s\n', ME.message);
end

fprintf('\n========================================\n');
fprintf('验证完成!\n');
fprintf('========================================\n');
