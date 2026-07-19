function file_4d = merge_3d_to_4d(input_dir, output_file, pattern)
%MERGE_3D_TO_4D 合并 3D NIfTI 文件为 4D NIfTI
%   file_4d = merge_3d_to_4d(input_dir, output_file, pattern)
%
%   输入：
%       input_dir  - 输入目录
%       output_file - 输出 4D NIfTI 文件名
%       pattern    - 文件匹配模式（默认 '*.nii'）
%
%   输出：
%       file_4d    - 输出的 4D NIfTI 文件路径
%
%   使用方法：
%       file_4d = merge_3d_to_4d('D:\data\bold', 'merged_4d.nii', '*.nii');

if nargin < 3
    pattern = '*.nii';
end

% 查找所有文件
files = dir(fullfile(input_dir, pattern));
if isempty(files)
    error('未找到匹配的文件: %s', fullfile(input_dir, pattern));
end

nFiles = length(files);
fprintf('  找到 %d 个文件\n', nFiles);

% 读取第一个文件获取头信息
nii_header = nifti(fullfile(input_dir, files(1).name));
nDim1 = size(nii_header.dat, 1);
nDim2 = size(nii_header.dat, 2);
nDim3 = size(nii_header.dat, 3);

fprintf('  图像尺寸: %d x %d x %d\n', nDim1, nDim2, nDim3);
fprintf('  时间点数: %d\n', nFiles);

% 初始化 4D 矩阵
AllVolume = zeros(nDim1, nDim2, nDim3, nFiles, 'single');

% 读取所有文件
for f = 1:nFiles
    nii = nifti(fullfile(input_dir, files(f).name));
    AllVolume(:,:,:,f) = single(nii.dat());
    if mod(f, 100) == 0 || f == nFiles
        fprintf('    已读取 %d/%d 个文件\n', f, nFiles);
    end
end

% 保存为 4D NIfTI
nii_out = nii_header;
nii_out.dat = file_array(output_file, [nDim1, nDim2, nDim3, nFiles], 'single');
create(nii_out);
nii_out.dat(:,:,:,:) = AllVolume;

fprintf('  4D 文件已保存: %s\n', output_file);
file_4d = output_file;

end
