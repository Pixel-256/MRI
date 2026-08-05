function ok = check_bold_qc(filename, min_std, mode)
%CHECK_BOLD_QC Fail loudly when a BOLD 4D file lost its functional signal.
%   ok = check_bold_qc(filename, min_std, mode)
%
%   filename : 4D NIfTI file (normalized BOLD / resampled data).
%   min_std  : minimum acceptable median temporal std over brain voxels
%              (default 10). uint8-saturated files show ~0.4-1.15.
%   mode     : 'error' (default) -> error() on failure; 'warn' -> warning().
%
%   Returns true if the file passes. This is the guard that prevents the
%   uint8-saturation artifact from silently propagating into FC analyses.

if nargin < 2 || isempty(min_std), min_std = 10; end
if nargin < 3, mode = 'error'; end

V = spm_vol(filename);
if isempty(V)
    error('check_bold_qc:no_volumes', 'no volumes in %s', filename);
end

ok = true;
reason = '';

dt = spm_type(V(1).dt(1));
if strcmpi(dt, 'uint8') || strcmpi(dt, 'uint1')
    ok = false;
    reason = sprintf('datatype=%s (uint8 saturated signal)', dt);
else
    n = numel(V);
    idx = unique(round(linspace(1, n, min(n, 20))));
    dat = spm_read_vols(V(idx));
    bm = dat(:, :, :, 1) > 0;                 % approximate brain mask
    if ~any(bm(:))
        ok = false;
        reason = 'no voxels above zero in first sampled volume';
    else
        sd = std(dat, 0, 4);
        med = median(sd(bm));
        if med < min_std
            ok = false;
            reason = sprintf('median brain temporal std=%.2f (< %g)', med, min_std);
        end
    end
end

if ~ok
    msg = sprintf('QC FAIL: %s -> %s', filename, reason);
    if strcmpi(mode, 'error')
        error('check_bold_qc:failed', '%s', msg);
    else
        warning('check_bold_qc:failed', '%s', msg);
    end
end
end
