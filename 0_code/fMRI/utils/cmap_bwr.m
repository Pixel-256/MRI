function cmap = cmap_bwr(n)
% 蓝-白-红发散色图 (The Lancet 配色)
%   cmap = cmap_bwr;     % 默认 64 级
%   cmap = cmap_bwr(128); % 自定义级数

if nargin < 1; n = 64; end

c = [
    0.00 0.20 0.58   % Blue -1.0
    0.12 0.30 0.66   % Blue -0.6
    0.28 0.42 0.76   % Blue -0.3
    0.48 0.58 0.86   % Blue -0.1
    0.72 0.78 0.94   % Blue -0.02
    1.00 1.00 1.00   % White  0.0
    0.97 0.76 0.76   % Pink   0.02
    0.90 0.45 0.38   % MidRed 0.1
    0.82 0.22 0.12   % Red    0.3
    0.76 0.10 0.05   % Red    0.6
    0.70 0.03 0.02   % Red    1.0 (R=0.7)
];

% 非线性位置：近白区慢变（值->白），远白区快变（值->鲜艳）
pos = [0, 0.08, 0.16, 0.25, 0.37, 0.50, 0.58, 0.66, 0.78, 0.90, 1.0];
cmap = interp1(pos, c, linspace(0, 1, n), 'pchip');
cmap = max(0, min(1, cmap));
end
