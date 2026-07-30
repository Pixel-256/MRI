%% batch_hip_all.m — 海马研究全流程
% 按顺序执行: 转换 → 预处理 → FC → ReHo → 图论 → ICA → ANOVA
% 每个步骤完成后自动进入下一步
%
% 用法: run('batch_hip_all.m')

fprintf('\n========================================\n');
fprintf('海马 fMRI 2×2 分析全流程\n');
fprintf('========================================\n\n');

root = fileparts(mfilename('fullpath'));

steps = {
    'a_hip_convert',        '1/7 DICOM→NIfTI'
    'a_hip_preprocess',     '2/7 预处理'
    'a_hip_fc',             '3/7 功能连接'
    'a_hip_reho_falff',     '4/7 ReHo/fALFF'
    'a_hip_graph_theory',   '5/7 图论'
    'a_hip_ica',            '6/7 ICA'
    'a_hip_anova2',         '7/7 2×2 ANOVA'
};

for i = 1:size(steps, 1)
    fprintf('\n---------- %s ----------\n', steps{i,2});
    try
        run(fullfile(root, [steps{i,1} '.m']));
        fprintf('✅ %s 完成\n', steps{i,1});
    catch ME
        fprintf('❌ %s 失败: %s\n', steps{i,1}, ME.message);
        fprintf('终止流程\n');
        return;
    end
end

fprintf('\n========================================\n');
fprintf('🎉 海马 2×2 分析全部完成!\n');
fprintf('========================================\n');
