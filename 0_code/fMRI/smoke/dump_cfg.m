S = load('D:\MRI\result\fMRI\GraphTheory\Figures\brainnet_aal90_cfg.mat');
fn = fieldnames(S);
fprintf('fields: %s\n', strjoin(fn, ', '));
for i = 1:numel(fn)
    v = S.(fn{i});
    fprintf('%s: class=%s size=%s\n', fn{i}, class(v), mat2str(size(v)));
    if isstruct(v)
        f2 = fieldnames(v);
        fprintf('  subfields: %s\n', strjoin(f2, ', '));
        for j = 1:numel(f2)
            w = v.(f2{j});
            if isnumeric(w)
                fprintf('    %s: class=%s size=%s min=%.4g max=%.4g\n', f2{j}, class(w), mat2str(size(w)), min(w(:)), max(w(:)));
            elseif ischar(w)
                fprintf('    %s: char len=%d "%s"\n', f2{j}, numel(w), w);
            elseif iscell(w)
                fprintf('    %s: cell size=%s\n', f2{j}, mat2str(size(w)));
            end
        end
    end
end
