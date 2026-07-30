function nii_files = convert_dicom_to_nifti(dicom_dir, output_dir)
% CONVERT_DICOM_TO_NIFTI  Convert DICOM series to individual 3D NIfTI files
%   nii_files = convert_dicom_to_nifti(dicom_dir, output_dir)
%
%   Uses the bundled dcm2niix to convert DICOM → 4D NIfTI, then splits
%   into individual 3D volumes so the existing SPM pipeline can process
%   them one time-point at a time.
%
%   Inputs:
%       dicom_dir   — directory containing .dcm files (a DICOM series)
%       output_dir  — where to write the 3D .nii files
%   Output:
%       nii_files   — cell array of paths to the 3D .nii files

proj = project_root();
dcm2niix = fullfile(proj, 'toolbox', 'fMRI常用工具包', 'fMRI常用工具包', ...
                    'MRIcron_windows', 'MRIcron', 'Resources', 'dcm2niix.exe');

if ~exist(dcm2niix, 'file')
    error('dcm2niix not found at: %s', dcm2niix);
end
if ~exist(dicom_dir, 'dir')
    error('DICOM directory not found: %s', dicom_dir);
end
if ~exist(output_dir, 'dir')
    mkdir(output_dir);
end

% Create a temporary directory for dcm2niix output (4D + .json)
tmp_dir = fullfile(fileparts(tempname), sprintf('dcm_conv_%s', datestr(now, 'yyyymmddTHHMMSS')));
mkdir(tmp_dir);

% Run dcm2niix: -o output_dir -f filename_pattern -z n (no compress) source_dir
cmd = sprintf('"%s" -o "%s" -f "conv_%%s" -z n "%s"', dcm2niix, tmp_dir, dicom_dir);
[status, result] = system(cmd);
if status ~= 0
    rmdir(tmp_dir, 's');
    error('dcm2niix failed:\n%s', result);
end

% Find the converted 4D NIfTI
nii_4d = dir(fullfile(tmp_dir, 'conv_*.nii'));
if isempty(nii_4d)
    rmdir(tmp_dir, 's');
    error('No .nii produced by dcm2niix in %s', tmp_dir);
end

nii_4d_path = fullfile(nii_4d(1).folder, nii_4d(1).name);

% Split 4D into individual 3D volumes
V = spm_vol(nii_4d_path);
n_vols = numel(V);
nii_files = cell(n_vols, 1);

for i = 1:n_vols
    out_name = sprintf('vol_%04d.nii', i);
    out_path = fullfile(output_dir, out_name);
    vol_data = spm_read_vols(V(i));
    Vo = V(i);
    Vo.fname = out_path;
    Vo.n = [1 1];  % reset to single volume
    spm_write_vol(Vo, vol_data);
    nii_files{i} = out_path;
end

% Cleanup temporary directory
rmdir(tmp_dir, 's');
fprintf('  →  converted %d volumes to 3D NIfTI in %s\n', n_vols, output_dir);
end
