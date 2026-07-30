function info = subject_info(field)
% SUBJECT_INFO  Centralised subject names and group assignments
%   info = subject_info()          returns struct with all fields
%   subj = subject_info('subjects')    long names (e.g. 'Huang_Ji_P4312926_29631')
%   s    = subject_info('short')       short names (e.g. 'Huang_Ji')
%   g    = subject_info('groups')      {'MDD','BD',...}
%   gl   = subject_info('group_label') [1;2;...]
%   midx = subject_info('mdd_idx')
%   bidx = subject_info('bd_idx')
%
%  分组来源: 副本患者收集表.xlsx 磁共振 sheet，以 Excel 诊断为准
%  MDD = 不伴有精神病性症状的重度抑郁发作
%  BD  = 双相情感障碍，重度抑郁
%
%  Edit THIS file when adding / renaming subjects — all 19 analysis scripts
%  pull from here, so changes propagate automatically.

persistent S
if isempty(S)
    S = struct();

    % 原始 10 名被试
    orig_subj = {'Jiang_Ming_Hao_P4353262_31518','Qian_Jin_Hao_P4354519_31578',...
                 'Xiong_Yi_Qi_P4355644_31630','Yu_Miao_Miao_P4339581_30907',...
                 'Li_Shi_Ying_P4341888_31039','Duan_Xiao_Ya_P4345088_31152',...
                 'Huang_Ji_P4312926_29631','Zhang_Yan_P4314215_29685',...
                 'Huang_Zhang_Kai_P4315404_29748','Cheng_Qin_Ting_P4304019_29211'};
    orig_grp  = {'MDD','MDD','MDD','BD','BD','BD','MDD','BD','MDD','MDD'};

    % 海马数据: A(前测)→MDD, B(后测)→BD
    hip_subj = {'Luo_ya_ting_P4414096_34596_Pre','Luo_Ya_Ting_P4421457_34906_Post',...
                'Xia_li_rong_P4411883_34466_Pre','Xia_Li_Rong_P4421459_34905_Post',...
                'Xiong_Peng_Yu_P4421460_34907_Pre','Xiong_Peng_Yu_P4426232_35093_Post',...
                'Xu_fang_shu_P3204532_34200_Pre','Xu_Fang_Shu_P4416721_34654_Post',...
                'Zhang_Xiao_Jie_P4408688_34197_Pre','Zhang_Xiao_Jie_P4417458_34700_Post',...
                'Zhou_He_P4436606_35573_Pre','Zhou_He_P4444878_35933_Post'};
    hip_grp  = {'MDD','BD','MDD','BD','MDD','BD','MDD','BD','MDD','BD','MDD','BD'};

    S.subjects   = [orig_subj, hip_subj];
    S.groups     = [orig_grp,  hip_grp];
    S.group_label = ones(length(S.subjects), 1);
    S.group_label(ismember(S.subjects, S.subjects(strcmp(S.groups,'BD')))) = 2;

    S.short = S.subjects;  % 使用全名

    S.n_subj  = length(S.subjects);
    S.mdd_idx = find(strcmp(S.groups, 'MDD'));
    S.bd_idx  = find(strcmp(S.groups, 'BD'));
end

if nargin > 0
    info = S.(field);
else
    info = S;
end
end  % function subject_info
