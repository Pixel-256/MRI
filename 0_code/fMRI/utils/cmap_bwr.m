function cmap = cmap_bwr(n)
% 蓝-白-红发散色图 (The Lancet 配色)
%   cmap = cmap_bwr;     % 默认 64 级
%   cmap = cmap_bwr(128); % 自定义级数

if nargin < 1; n = 64; end

c = [
    0.00 0.20 0.58   % Deep Blue
    0.12 0.32 0.70
    0.28 0.45 0.80
    0.48 0.60 0.88
    0.72 0.80 0.95
    1.00 1.00 1.00   % White
    0.98 0.75 0.70   % Light Red (pink)
    0.95 0.45 0.38   % Mid Red
    0.92 0.20 0.15   % True Red
    0.85 0.05 0.04   % Deep Red
];

cmap = interp1(linspace(0, 1, size(c,1)), c, linspace(0, 1, n));
cmap = max(0, min(1, cmap));
end
