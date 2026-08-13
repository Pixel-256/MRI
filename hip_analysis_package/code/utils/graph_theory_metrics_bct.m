function M = graph_theory_metrics_bct(A, varargin)
% GRAPH_THEORY_METRICS_BCT  Compute graph theory metrics using BCT
%   M = graph_theory_metrics_bct(A) — 与 graph_theory_metrics 接口完全一致
%   底层调用 Brain Connectivity Toolbox (BCT) 函数
%
%   A: Pearson correlation matrix (n×n, symmetric, zero diagonal)
%
%   Options (Name-Value):
%     'Sparsity', s       sparsity threshold 0-1 (default: 0.15)
%     'NRandom', n        random networks for small-world null (default: 30)
%     'NegativeEdges', s  'zero' (default), 'abs', 'keep'
%
%   BCT conventions:
%     - Eg = charpath(D, 0, 0): 排除非连通节点对 (与 BCT efficiency_wei 一致)
%     - L  = charpath(D, 0, 0): 仅连通对路径长度（避免 Inf 影响 AUC 分析）
%     - Eloc = efficiency_wei(W, 2): BCT modified local efficiency
%     - Small-world: 用二值化网络 + randmio_und_connected

    p = inputParser;
    addRequired(p, 'A', @(x) ismatrix(x) && size(x,1) == size(x,2));
    addParameter(p, 'Sparsity', 0.15, @(x) x > 0 && x < 1);
    addParameter(p, 'NRandom', 30, @(x) x > 0 && round(x) == x);
    addParameter(p, 'NegativeEdges', 'zero', @(s) any(strcmpi(s,{'zero','abs','keep'})));
    parse(p, A, varargin{:});
    opts = p.Results;

    n = size(A, 1);
    A = (A + A') / 2;
    A(1:n+1:end) = 0;

    switch lower(opts.NegativeEdges)
        case 'zero'; A(A < 0) = 0;
        case 'abs';  A = abs(A);
        case 'keep'; % keep signed
    end
    A_abs = abs(A);

    % ---- Threshold by sparsity ----
    U = triu(A_abs, 1);
    all_vals = sort(U(U > 0), 'descend');
    if isempty(all_vals)
        M = empty_metrics(n); return;
    end
    n_pos = length(all_vals);
    n_keep = max(1, min(round(opts.Sparsity * n_pos), n_pos));
    thresh = all_vals(n_keep);

    B = double(A_abs >= thresh);
    W = A_abs .* B;                       % absolute weighted
    W_nrm = weight_conversion(W, 'normalize');  % [0,1] for clustering

    % ====================================================================
    % 1. Weighted clustering coefficient (BCT)
    % ====================================================================
    C_i = clustering_coef_wu(W_nrm);
    M.C = mean(C_i);
    M.C_i = C_i;

    % ====================================================================
    % 2. Distance matrix (BCT)
    % ====================================================================
    L_mat = 1 ./ W;                       % length = 1/weight
    L_mat(1:n+1:end) = 0;
    L_mat(~isfinite(L_mat)) = Inf;
    D = distance_wei(L_mat);

    % ====================================================================
    % 3. Global efficiency (BCT convention: exclude infinite distances)
    % ====================================================================
    [~, M.Eg] = charpath(D, 0, 0);        % matches efficiency_wei(W)

    % ====================================================================
    % 4. Characteristic path length (仅连通对，避免 Inf 破坏 AUC)
    % ====================================================================
    M.L = charpath(D, 0, 0);

    % ====================================================================
    % 5. Nodal efficiency (from distance matrix, exclude Inf)
    % ====================================================================
    invD = 1 ./ D;
    invD(isinf(invD)) = 0;
    invD(1:n+1:end) = 0;
    Ne = zeros(n, 1);
    for i = 1:n
        Ne(i) = sum(invD(i, :)) / (n - 1);
    end
    M.Ne = Ne;

    % ====================================================================
    % 6. Local efficiency — modified version (BCT recommended)
    % ====================================================================
    Eloc_i = efficiency_wei(W, 2);
    M.Eloc = mean(Eloc_i);
    M.Eloc_i = Eloc_i;

    % ====================================================================
    % 7. Degree centrality (weighted strength)
    % ====================================================================
    M.DC_i = strengths_und(W)';
    M.DC = mean(M.DC_i);

    % ====================================================================
    % 8. Small-worldness (二值化 + 度保持随机网络)
    % ====================================================================
    if opts.NRandom > 0
        B_bin = double(W > 0);
        if sum(B_bin(:)) == 0
            [M.C_rand, M.L_rand, M.gamma, M.lambda, M.sigma] = deal(NaN);
        else
            % 原始网络二值化聚类系数 + 路径长度
            C_bin = clustering_coef_bu(B_bin);
            C_orig = mean(C_bin);
            D_bin = distance_bin(B_bin);
            L_orig = charpath(D_bin, 0, 0);  % 排除 Inf

            % 随机网络（度保持）
            ITER = 10;
            Cr = zeros(opts.NRandom, 1);
            Lr = zeros(opts.NRandom, 1);
            for r = 1:opts.NRandom
                R = randmio_und_connected(B_bin, ITER);
                C_r = clustering_coef_bu(R);
                Cr(r) = mean(C_r);
                Dr = distance_bin(R);
                Lr(r) = charpath(Dr, 0, 0);
            end

            M.C_rand = mean(Cr(isfinite(Cr) & Cr > 0));
            M.L_rand = mean(Lr(isfinite(Lr) & Lr > 0));
            M.gamma = C_orig / max(M.C_rand, eps);
            M.lambda = L_orig / max(M.L_rand, eps);
            M.sigma = M.gamma / max(M.lambda, eps);
        end
    else
        [M.C_rand, M.L_rand, M.gamma, M.lambda, M.sigma] = deal(NaN);
    end
end

function M = empty_metrics(n)
    M.C = NaN; M.C_i = nan(n,1);
    M.L = Inf; M.Eg = NaN; M.Eloc = NaN;
    M.Eloc_i = nan(n,1); M.DC = NaN; M.DC_i = nan(n,1);
    M.Ne = nan(n,1); M.C_rand = NaN; M.L_rand = NaN;
    M.gamma = NaN; M.lambda = NaN; M.sigma = NaN;
end
