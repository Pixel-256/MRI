function info = subject_info(field)
% SUBJECT_INFO  Centralised subject names and group assignments
%   info = subject_info()          returns struct with all fields
%   subj = subject_info('subjects')    long names (e.g. 'Huang_Ji_P4312926_29631')
%   s    = subject_info('short')       short names (e.g. 'Huang_Ji')
%   g    = subject_info('groups')      {'MDD','MDD','BD','BD'}
%   gl   = subject_info('group_label') [1;1;2;2]
%   midx = subject_info('mdd_idx')     [1;2]
%   bidx = subject_info('bd_idx')      [3;4]
%
%  Edit THIS file when adding / renaming subjects — all 19 analysis scripts
%  pull from here, so changes propagate automatically.

persistent S
if isempty(S)
    S = struct();

    S.subjects   = {'Huang_Ji_P4312926_29631', ...
                    'Qian_Jin_Hao_P4354519_31578', ...
                    'Xiong_Yi_Qi_P4355644_31630', ...
                    'Zhang_Yan_P4314215_29685'};
    S.short      = {'Huang_Ji', 'Qian_Jin_Hao', 'Xiong_Yi_Qi', 'Zhang_Yan'};
    S.groups     = {'MDD', 'MDD', 'BD', 'BD'};
    S.group_label = [1; 1; 2; 2];

    S.n_subj  = 4;
    S.mdd_idx = find(strcmp(S.groups, 'MDD'));
    S.bd_idx  = find(strcmp(S.groups, 'BD'));
end

if nargin > 0
    info = S.(field);
else
    info = S;
end
end  % function subject_info
