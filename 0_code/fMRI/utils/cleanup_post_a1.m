%% cleanup_post_a1.m
% Delete every post-a1 intermediate / derived FC artifact so the pipeline can
% be re-run cleanly from the (intact) a1 outputs.
%
% Keeps: NIfTI raw data, preprocessed_v2 srvol_*.nii / rp.txt / FD_Power.txt
% (a1 outputs), per-subject ALFF/ReHo (a1 outputs), T1Img segmentation,
% RealignParameter, result/fMRI/FC/FC_README.md, and test_Tao (simulation).
%
% Run: matlab -batch "addpath('D:\MRI\0_code\fMRI'); cleanup_post_a1"

addpath(fileparts(mfilename('fullpath')));  % utils/ (contains project_root.m)
addpath(fullfile(fileparts(mfilename('fullpath')), '..'));
proj = project_root();
root = fullfile(proj, 'result', 'fMRI');
assert(strncmp(root, proj, numel(proj)) == 1, 'unexpected root');

fprintf('Cleaning post-a1 intermediates under %s\n', root);

% --- whole directories / files ---
targets = {
    fullfile(root, 'intermediate', 'FC_EdgeStats')
    fullfile(root, 'intermediate', 'FC_GraphTheory')
    fullfile(root, 'intermediate', 'FC_ReHo_fALFF_ROIStats')
    fullfile(root, 'intermediate', 'BrainNet_Data')
    fullfile(root, 'intermediate', 'FC_GroupStats_PALM')
    fullfile(root, 'intermediate', 'preproc', 'FC_Analysis')
    fullfile(root, 'intermediate', 'preproc', 'FC_Analysis_MNI')
    fullfile(root, 'intermediate', 'preproc', 'fALFF')
    fullfile(root, 'intermediate', 'preproc', 'ReHo')
    fullfile(root, 'intermediate', 'preproc', 'brain_mask_3mm.nii')
    fullfile(root, 'FC', 'Stats')
    fullfile(root, 'FC', 'Figures')
    fullfile(root, 'FC', 'Hippocampal')
    fullfile(root, 'FC', 'Auditory_ROI')
    fullfile(root, 'FC', 'Auditory_Figures')
};
for i = 1:numel(targets)
    p = targets{i};
    if exist(p, 'dir')
        rmdir(p, 's');
        fprintf('  deleted dir : %s\n', p);
    elseif exist(p, 'file')
        delete(p);
        fprintf('  deleted file: %s\n', p);
    end
end

% --- post-a1 files inside each subject's FinalOutput ---
pv = fullfile(root, 'intermediate', 'preproc', 'preprocessed_v2');
d = dir(pv);
d = d([d.isdir]);
for i = 1:numel(d)
    fo = fullfile(pv, d(i).name, 'FinalOutput');
    if ~exist(fo, 'dir'), continue; end
    pats = {'temp_4d*.nii', 'merged_4d*.nii', 'wtemp_4d*.nii', ...
            'batch_dartel*.mat', 'batch_dartel_template.mat'};
    for j = 1:numel(pats)
        f = dir(fullfile(fo, pats{j}));
        for k = 1:numel(f)
            fp = fullfile(fo, f(k).name);
            if exist(fp, 'file')
                delete(fp);
                fprintf('  deleted file: %s\n', fp);
            end
        end
    end
    % normalized 3D volumes (w prefix), if any
    f = dir(fullfile(fo, 'w*.nii'));
    for k = 1:numel(f)
        fp = fullfile(fo, f(k).name);
        if exist(fp, 'file')
            delete(fp);
            fprintf('  deleted file: %s\n', fp);
        end
    end
end

fprintf('Done. Kept a1 outputs (srvol/T1Img/ALFF/ReHo/RealignParameter).\n');
