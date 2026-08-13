S = load('D:\MRI\result\fMRI\intermediate\preproc\preprocessed_v2\batch_dartel_template_group.mat');
fn = fieldnames(S);
fprintf('fields: %s\n', strjoin(fn, ', '));
for i = 1:numel(fn)
    v = S.(fn{i});
    fprintf('%s class=%s size=%s\n', fn{i}, class(v), mat2str(size(v)));
end
