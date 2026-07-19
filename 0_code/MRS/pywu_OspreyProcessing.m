% Created by Zhangxuan Hu 2021.Feb
% Modified by Kaiyu Wang 2022.Sep
% Modified by PY Wu 2022.Sep: Modified from Gannet to Osprey
% This MRS batch processing is based on Osprey2.4.0 and SPM12 for GE MRS P-file data


close all;
clear all;clc

addpath(genpath('D:\EEG\0_MRI\Osprey\Toolbox_Osprey'))
addpath(genpath('D:\EEG\0_MRI\Osprey\Toolbox_spm12'))
addpath D:\EEG\0_MRI\Osprey\
%% General settings
dataFolder = 'D:\EEG\0_MRI\test_Tao\30491\30491';
flag_MEGAPRESS = 1; % 0 for PRESS and 1 for MEGA PRESS data
subjList = GetFileList(dataFolder);
% subjList = subjList(isfolder(subjList));
structFileName = '';

%% Processing
for s = 1:length(subjList)
    % Create job file
    fileList = GetFileList(fullfile(dataFolder,subjList{s}));
    for i = 1:length(fileList)
        if endsWith(fileList{i},'.7')
            pFileName = fullfile(dataFolder,subjList{s},fileList{i});
        elseif endsWith(fileList{i},'.nii')
            structFileName = fullfile(dataFolder,subjList{s},fileList{i});
        end
    end
    jobFileName = fullfile(dataFolder,['job_',subjList{s},'.m']);
    fileID = fopen(jobFileName,'wt');
    if flag_MEGAPRESS==0
        fprintf(fileID,'seqType = ''unedited'';\n');
        fprintf(fileID,'editTarget = {''none''};\n');
    elseif flag_MEGAPRESS==1
        fprintf(fileID,'seqType = ''MEGA'';\n');
        fprintf(fileID,'editTarget = {''GABA''};\n');
    end
    fprintf(fileID,'dataScenario = ''invivo'';\n');
    fprintf(fileID,'opts.SpecReg = ''RobSpecReg'';\n');
    fprintf(fileID,'opts.SubSpecAlignment.mets = ''L2Norm'';\n');
    fprintf(fileID,'opts.ECC.raw = 1;\n');
    fprintf(fileID,'opts.ECC.mm = 1;\n');
    fprintf(fileID,'opts.saveLCM = 1;\n');
    fprintf(fileID,'opts.savejMRUI = 1;\n');
    fprintf(fileID,'opts.saveVendor = 0;\n');
    fprintf(fileID,'opts.saveNII = 0;\n');
    fprintf(fileID,'opts.savePDF = 1;\n');
    fprintf(fileID,'opts.fit.method = ''Osprey'';\n');
    fprintf(fileID,'opts.fit.includeMetabs = {''default''};\n');
    fprintf(fileID,'opts.fit.style = ''Separate'';\n');
    fprintf(fileID,'opts.fit.range = [0.5 4];\n');
    fprintf(fileID,'opts.fit.rangeWater = [2.0 7.4];\n');
    fprintf(fileID,'opts.fit.bLineKnotSpace = 0.4;\n');
    fprintf(fileID,'opts.fit.fitMM = 1;\n');
    fprintf(fileID,'clear files files_ref files_w files_nii files_mm\n');
    formatSpec = 'data_folder = ''%s'';\n';
    fprintf(fileID,formatSpec,dataFolder);
    formatSpec = 'files = {''%s''};\n';
    fprintf(fileID,formatSpec,pFileName);
    fprintf(fileID,'files_ref = {};\n');
    fprintf(fileID,'files_w = {};\n');
    fprintf(fileID,'files_mm = {};\n');
    formatSpec = 'files_nii = {''%s''};\n';
    fprintf(fileID,formatSpec,structFileName);
    fprintf(fileID,'files_seg = {};\n');
    fprintf(fileID,'file_stat = '''';\n');
    formatSpec = 'outputFolder = ''%s'';\n';
    fprintf(fileID,formatSpec,fullfile(dataFolder,subjList{s},'results'));
    fclose(fileID);
    
    % MRS processing
    MRSCont = OspreyJob(jobFileName);
    MRSCont = OspreyLoad(MRSCont);
    MRSCont = OspreyProcess(MRSCont);
    MRSCont = OspreyFit(MRSCont);
    if ~isempty(structFileName)
        MRSCont = OspreyCoreg(MRSCont);
        MRSCont = OspreySeg(MRSCont);
    end
    MRSCont = OspreyQuantify(MRSCont);
    MRSCont = OspreyOverview(MRSCont); %#ok<*NASGU>
    delete(jobFileName);
end