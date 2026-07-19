function cmap = cmap_bwr(n)
% 蓝-白-红发散色图 (The Lancet 配色)
%   cmap = cmap_bwr;     % 默认 64 级
%   cmap = cmap_bwr(128); % 自定义级数

if nargin < 1; n = 64; end

c = [
    0.00 0.20 0.58   % Blue  -1.0
    0.12 0.30 0.66   % Blue  -0.6
    0.28 0.42 0.76   % Blue  -0.3
    0.48 0.58 0.86   % Blue  -0.1
    0.72 0.78 0.94   % Blue  -0.02
    1.00 1.00 1.00   % White  0.0  ← 居中
    0.97 0.78 0.72   % Pink   0.02
    0.88 0.50 0.38   % MidRed 0.1
    0.78 0.28 0.18   % Red    0.3
    0.70 0.22 0.14   % Red    0.6
    0.65 0.18 0.12   % Red    1.0（暗红，低暖调）
];

cmap = interp1(linspace(0, 1, size(c,1)), c, linspace(0, 1, n), 'pchip');
cmap = max(0, min(1, cmap));
end
