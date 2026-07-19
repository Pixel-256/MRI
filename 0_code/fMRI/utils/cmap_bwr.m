function cmap = cmap_bwr(n)
% 蓝-白-红发散色图，JAMA 风格正红 + JAMA 风格正蓝
%   cmap = cmap_bwr;     % 默认 64 级
%   cmap = cmap_bwr(128); % 自定义级数

if nargin < 1; n = 64; end

c = [
    0.10 0.18 0.55   % 深蓝 (JAMA 蓝)
    0.22 0.35 0.70
    0.38 0.52 0.82
    0.55 0.68 0.90
    0.78 0.85 0.95
    1.00 1.00 1.00   % 白
    0.95 0.84 0.78
    0.88 0.66 0.55
    0.78 0.45 0.35
    0.65 0.30 0.22   % 红 (低饱和)
];

cmap = interp1(linspace(0, 1, size(c,1)), c, linspace(0, 1, n));
cmap = max(0, min(1, cmap));
end
