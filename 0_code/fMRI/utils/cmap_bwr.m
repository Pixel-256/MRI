function cmap = cmap_bwr(n)
% 蓝-白-红发散色图，JAMA 风格正红 + 低饱和蓝
%   cmap = cmap_bwr;     % 默认 64 级
%   cmap = cmap_bwr(128); % 自定义级数

if nargin < 1; n = 64; end

c = [
    0.15 0.25 0.55   % 深蓝
    0.25 0.40 0.68
    0.40 0.55 0.80
    0.60 0.72 0.90
    0.80 0.88 0.95
    1.00 1.00 1.00   % 白
    0.98 0.82 0.75
    0.92 0.60 0.48
    0.82 0.35 0.25
    0.72 0.15 0.12   % JAMA 正红
];

cmap = interp1(linspace(0, 1, size(c,1)), c, linspace(0, 1, n));
cmap = max(0, min(1, cmap));
end
