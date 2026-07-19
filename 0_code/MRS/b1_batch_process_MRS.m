% batch_process_MRS.m
% 批处理 D:\MRI\data\MRS 下所有未处理的 .7 文件
% 基于 pywu_OspreyProcessing.m，核心处理步骤完全不变
% 如果 series 目录下已有 results 文件夹则跳过
%
% 用法：在 MATLAB 中运行此脚本，工作目录设为 D:\MRI\Osprey

close all; clear all; clc;

%% ===== 路径设置 =====
ospreyRoot = 'D:\MRI\Osprey\';  % 自动获取脚本所在目录
addpath(genpath(fullfile(ospreyRoot, 'Toolbox_Osprey')));
addpath(genpath(fullfile(ospreyRoot, 'Toolbox_SPM12')));
addpath(ospreyRoot);

dataFolder = 'D:\MRI\data\MRS';

%% ===== 扫描所有待处理的 .7 文件 =====
% 结构：dataFolder/<subjID>/<seriesNum>/P#####.7
% 已处理标志：同级目录下存在 results/ 文件夹且非空

subjList = GetFileList(dataFolder);

% 排除非被试目录（如 .xlsx 文件、报错文件夹等）
validSubj = {};
for s = 1:length(subjList)
    subjPath = fullfile(dataFolder, subjList{s});
    if isfolder(subjPath) && ~isempty(regexp(subjList{s}, '^\d+$', 'once'))
        validSubj{end+1} = subjList{s}; %#ok<SAGROW>
    end
end
subjList = validSubj;

fprintf('========================================\n');
fprintf('  MRS 批处理脚本 (Osprey 2.4.0)\n');
fprintf('  数据目录: %s\n', dataFolder);
fprintf('  发现 %d 个被试目录\n', length(subjList));
fprintf('========================================\n\n');

% 收集所有待处理任务
tasks = [];  % struct array: subjID, seriesNum, pFile, niiFile, resultsDir
skipped = 0;

for s = 1:length(subjList)
    subjID = subjList{s};
    subjPath = fullfile(dataFolder, subjID);
    seriesList = GetFileList(subjPath);

    for i = 1:length(seriesList)
        seriesPath = fullfile(subjPath, seriesList{i});
        if ~isfolder(seriesPath)
            continue;
        end

        % 检查 results 是否已存在且非空
        resultsDir = fullfile(seriesPath, 'results');
        if isfolder(resultsDir)
            rFiles = dir(resultsDir);
            rFiles = rFiles(~ismember({rFiles.name}, {'.', '..'}));
            if ~isempty(rFiles)
                skipped = skipped + 1;
                fprintf('[跳过] %s/%s — results 已存在 (%d 个文件)\n', ...
                    subjID, seriesList{i}, length(rFiles));
                continue;
            end
        end

        % 查找 .7 文件
        d7 = dir(fullfile(seriesPath, '*.7'));
        if isempty(d7)
            continue;
        end
        pFile = fullfile(seriesPath, d7(1).name);

        % 查找 .nii 结构像（可能在 series 目录或 subject 根目录）
        niiFile = '';
        niiD = dir(fullfile(seriesPath, '*.nii'));
        if ~isempty(niiD)
            niiFile = fullfile(seriesPath, niiD(1).name);
        else
            niiD2 = dir(fullfile(subjPath, '*.nii'));
            if ~isempty(niiD2)
                niiFile = fullfile(subjPath, niiD2(1).name);
            end
        end

        % 记录任务
        task.subjID = subjID;
        task.seriesNum = seriesList{i};
        task.pFile = pFile;
        task.niiFile = niiFile;
        task.resultsDir = resultsDir;
        tasks = [tasks, task]; %#ok<AGROW>
    end
end

fprintf('----------------------------------------\n');
fprintf('  待处理: %d 个序列\n', length(tasks));
fprintf('  已跳过: %d 个序列 (已有 results)\n', skipped);
fprintf('----------------------------------------\n\n');

if isempty(tasks)
    fprintf('所有序列均已处理完毕，无需运行。\n');
    return;
end

%% ===== 批处理主循环 =====
successCount = 0;
failCount = 0;
failedTasks = {};

for t = 1:length(tasks)
    task = tasks(t);
    fprintf('\n========== [%d/%d] %s/%s ==========\n', ...
        t, length(tasks), task.subjID, task.seriesNum);
    fprintf('  P-file: %s\n', task.pFile);

    try
        % 确保 results 目录存在
        if ~isfolder(task.resultsDir)
            mkdir(task.resultsDir);
        end

        % 生成 job 文件（内容与原脚本完全一致）
        jobFileName = fullfile(dataFolder, ['job_', task.subjID, '_', task.seriesNum, '.m']);
        fileID = fopen(jobFileName, 'wt');

        % --- 序列类型 ---
        fprintf(fileID, 'seqType = ''MEGA'';\n');
        fprintf(fileID, 'editTarget = {''GABA''};\n');
        fprintf(fileID, 'dataScenario = ''invivo'';\n');

        % --- 处理选项（与原脚本完全一致）---
        fprintf(fileID, 'opts.SpecReg = ''RobSpecReg'';\n');
        fprintf(fileID, 'opts.SubSpecAlignment.mets = ''L2Norm'';\n');
        fprintf(fileID, 'opts.ECC.raw = 1;\n');
        fprintf(fileID, 'opts.ECC.mm = 1;\n');
        fprintf(fileID, 'opts.saveLCM = 1;\n');
        fprintf(fileID, 'opts.savejMRUI = 1;\n');
        fprintf(fileID, 'opts.saveVendor = 0;\n');
        fprintf(fileID, 'opts.saveNII = 0;\n');
        fprintf(fileID, 'opts.savePDF = 1;\n');
        fprintf(fileID, 'opts.fit.method = ''Osprey'';\n');
        fprintf(fileID, 'opts.fit.includeMetabs = {''default''};\n');
        fprintf(fileID, 'opts.fit.style = ''Separate'';\n');
        fprintf(fileID, 'opts.fit.range = [0.5 4];\n');
        fprintf(fileID, 'opts.fit.rangeWater = [2.0 7.4];\n');
        fprintf(fileID, 'opts.fit.bLineKnotSpace = 0.4;\n');
        fprintf(fileID, 'opts.fit.fitMM = 1;\n');

        % --- 文件路径 ---
        fprintf(fileID, 'clear files files_ref files_w files_nii files_mm\n');
        fprintf(fileID, 'data_folder = ''%s'';\n', dataFolder);
        fprintf(fileID, 'files = {''%s''};\n', task.pFile);
        fprintf(fileID, 'files_ref = {};\n');
        fprintf(fileID, 'files_w = {};\n');
        fprintf(fileID, 'files_mm = {};\n');

        if ~isempty(task.niiFile)
            fprintf(fileID, 'files_nii = {''%s''};\n', task.niiFile);
        else
            fprintf(fileID, 'files_nii = {};\n');
        end

        fprintf(fileID, 'files_seg = {};\n');
        fprintf(fileID, 'file_stat = '''';\n');
        fprintf(fileID, 'outputFolder = ''%s'';\n', task.resultsDir);
        fclose(fileID);

        % --- Osprey 核心处理流程（与原脚本完全一致）---
        fprintf('  1/6 OspreyJob...\n');
        MRSCont = OspreyJob(jobFileName);

        fprintf('  2/6 OspreyLoad...\n');
        MRSCont = OspreyLoad(MRSCont);

        fprintf('  3/6 OspreyProcess...\n');
        MRSCont = OspreyProcess(MRSCont);

        fprintf('  4/6 OspreyFit...\n');
        MRSCont = OspreyFit(MRSCont);

        if ~isempty(task.niiFile)
            fprintf('  5/6 OspreyCoreg + OspreySeg...\n');
            MRSCont = OspreyCoreg(MRSCont);
            MRSCont = OspreySeg(MRSCont);
        else
            fprintf('  5/6 跳过 Coreg/Seg（无结构像）\n');
        end

        fprintf('  6/6 OspreyQuantify + OspreyOverview...\n');
        MRSCont = OspreyQuantify(MRSCont);
        MRSCont = OspreyOverview(MRSCont);

        % 清理临时 job 文件
        delete(jobFileName);

        successCount = successCount + 1;
        fprintf('  ✓ 完成！结果保存在: %s\n', task.resultsDir);

    catch ME
        failCount = failCount + 1;
        failedTasks{end+1} = task; %#ok<SAGROW>
        fprintf('  ✗ 失败: %s\n', ME.message);
        % 清理可能残留的 job 文件
        if exist('jobFileName', 'var') && exist(jobFileName, 'file')
            delete(jobFileName);
        end
    end
end

%% ===== 汇总报告 =====
fprintf('\n========================================\n');
fprintf('  批处理完成\n');
fprintf('  成功: %d\n', successCount);
fprintf('  失败: %d\n', failCount);
fprintf('  跳过: %d\n', skipped);
fprintf('========================================\n');

if ~isempty(failedTasks)
    fprintf('\n失败列表:\n');
    for f = 1:length(failedTasks)
        fprintf('  %s/%s — %s\n', ...
            failedTasks{f}.subjID, failedTasks{f}.seriesNum, failedTasks{f}.pFile);
    end
end

fprintf('\n全部完成！\n');
