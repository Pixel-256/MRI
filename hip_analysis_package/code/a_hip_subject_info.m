function info = a_hip_subject_info(field)
% A_HIP_SUBJECT_INFO  TI刺激海马子研究 - 被试信息
%
%   全部 MDD 患者，随机真刺激(Real) vs 假刺激(Sham)
%   12 个文件夹 (6人 × 前/后测)，A=前测，B=后测
%   设计: 2 (Real/Sham) × 2 (Pre/Post) mixed design
%
%   info = a_hip_subject_info()  returns full struct
%   subj = a_hip_subject_info('subjects')  12个文件夹名
%   grp  = a_hip_subject_info('group')     {'Real','Sham',...}
%   pre_idx / post_idx  → 前后测索引
%   pair                → 配对矩阵 [pre_idx post_idx; ...]

persistent S
if isempty(S)
    S = struct();

    % 12 个数据文件夹，按 前/后 配对排列
    S.subjects = {
        'Luo_ya_ting_P4414096_34596--A'    % Pair1 Pre
        'Luo_Ya_Ting_P4421457_34906--B'    % Pair1 Post
        'Xia_li_rong_P4411883_34466--A'    % Pair2 Pre
        'Xia_Li_Rong_P4421459_34905--B'    % Pair2 Post
        'Xiong_Peng_Yu_P4421460_34907--A'  % Pair3 Pre
        'Xiong_Peng_Yu_P4426232_35093--B'  % Pair3 Post
        'Xu_fang_shu_P3204532_34200--A'    % Pair4 Pre
        'Xu_Fang_Shu_P4416721_34654--B'    % Pair4 Post
        'Zhang_Xiao_Jie_P4408688_34197--A' % Pair5 Pre
        'Zhang_Xiao_Jie_P4417458_34700--B' % Pair5 Post
        'Zhou_He_P4436606_35573--A'        % Pair6 Pre
        'Zhou_He_P4444878_35933--B'        % Pair6 Post
    };

    % 被试短名（用于显示）
    S.short = {
        'Luo_ya_ting_Pre','Luo_ya_ting_Post'
        'Xia_li_rong_Pre','Xia_li_rong_Post'
        'Xiong_Peng_Yu_Pre','Xiong_Peng_Yu_Post'
        'Xu_fang_shu_Pre','Xu_fang_shu_Post'
        'Zhang_Xiao_Jie_Pre','Zhang_Xiao_Jie_Post'
        'Zhou_He_Pre','Zhou_He_Post'
    };

    % 分组从 Excel 读取（同事只需填表格，不用改代码）
    % 模板: 项目根目录/分组信息_template.xlsx → 复制为 分组信息.xlsx
    S.group = cell(1, 12);
    grp_file = fullfile(fileparts(fileparts(mfilename('fullpath'))), '分组信息.xlsx');
    if exist(grp_file, 'file')
        T = readtable(grp_file);
        for i = 1:height(T)
            name = strtrim(char(T.Subject{i}));
            grp  = strtrim(char(T.Group_Real_or_Sham{i}));
            for j = 1:12
                if contains(S.subjects{j}, name, 'IgnoreCase', true)
                    S.group{j} = grp;
                end
            end
        end
    else
        fprintf('⚠️  未找到 分组信息.xlsx，请在项目根目录放置\n');
        fprintf('   模板文件: 分组信息_template.xlsx → 复制并改名为 分组信息.xlsx\n');
    end

    % 配对索引
    S.pair = reshape(1:12, 2, 6)';  % [1 2; 3 4; 5 6; 7 8; 9 10; 11 12]
    S.pre_idx  = S.pair(:,1)';
    S.post_idx = S.pair(:,2)';

    S.n_subj = 6;   % 实际被试数
    S.n_run  = 12;  % 总扫描次数

    S.real_idx = find(strcmp(S.group, 'Real'));
    S.sham_idx = find(strcmp(S.group, 'Sham'));
end

if nargin > 0
    info = S.(field);
else
    info = S;
end
end
