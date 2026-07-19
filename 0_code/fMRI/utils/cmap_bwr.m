function cmap = cmap_bwr(n)
% 蓝-白-红发散色图 (The Lancet 配色)
%   cmap = cmap_bwr;     % 默认 64 级
%   cmap = cmap_bwr(128); % 自定义级数

if nargin < 1; n = 64; end

c = [
    0.00 0.27 0.55   % #00468B Lancet Blue
    0.15 0.40 0.68
    0.32 0.52 0.78
    0.50 0.65 0.88
    0.75 0.82 0.95
    1.00 1.00 1.00   % White
    0.98 0.85 0.78
    0.95 0.55 0.40
    0.93 0.25 0.12
    0.93 0.00 0.00   % #ED0000 Lancet Red
];

cmap = interp1(linspace(0, 1, size(c,1)), c, linspace(0, 1, n));
cmap = max(0, min(1, cmap));
end
