function M = graph_theory_metrics(A, varargin)
% GRAPH_THEORY_METRICS  Compute graph theory metrics for weighted adjacency matrix
%   M = graph_theory_metrics(A) returns metrics struct for weighted A (n×n).
%   A is Pearson correlation matrix (must be symmetric, diagonal = 0).
%
%   Metrics:
%     C / C_i      — Weighted clustering coefficient (Onnela et al. 2005)
%     L            — Characteristic path length (harmonic mean)
%     Eg / Ne      — Global efficiency / Nodal efficiency
%     Eloc / Eloc_i — Local efficiency
%     DC / DC_i    — Weighted degree centrality
%     gamma, lambda, sigma — Small-worldness (vs degree-preserving random)
%
%   Options:
%     'Sparsity', s       sparsity threshold 0-1 (default: 0.15)
%     'NRandom', n        random networks for small-world null (default: 30)
%     'NegativeEdges', s  'zero' (default), 'abs', 'keep'

    p = inputParser;
    addRequired(p, 'A', @(x) ismatrix(x) && size(x,1) == size(x,2));
    addParameter(p, 'Sparsity', 0.15, @(x) x > 0 && x < 1);
    addParameter(p, 'NRandom', 30, @(x) x > 0 && round(x) == x);
    addParameter(p, 'NegativeEdges', 'zero', @(s) any(strcmpi(s,{'zero','abs','keep'})));
    parse(p, A, varargin{:});
    opts = p.Results;

    n = size(A, 1);
    A = (A + A') / 2;       % symmetry
    A(1:n+1:end) = 0;       % zero diagonal

    switch lower(opts.NegativeEdges)
        case 'zero'; A(A < 0) = 0;
        case 'abs';  A = abs(A);
        case 'keep'; % keep signed
    end

    A_abs = abs(A);  % absolute for distance-based metrics

    % ---- Threshold by sparsity ----
    % Keep the top (Sparsity)-fraction of positive edges (by absolute weight)
    U = triu(A_abs, 1);
    all_vals = U(U > 0);
    if isempty(all_vals)
        M = empty_metrics(n); return;
    end
    all_vals = sort(all_vals, 'descend');
    n_pos = length(all_vals);
    n_keep = max(1, round(opts.Sparsity * n_pos));
    n_keep = min(n_keep, n_pos);
    thresh = all_vals(n_keep);

    B = double(A_abs >= thresh);    % binary adjacency
    W = A .* B;                     % weighted (signed)
    W_abs = A_abs .* B;             % absolute weighted
    k = sum(B, 2);                  % binary degree

    % ====================================================================
    % 1. Weighted clustering coefficient (Onnela et al. 2005)
    %    C_i = 1/(k_i*(k_i-1)) * Σ_{j≠h} (w̃_ij * w̃_ih * w̃_jh)^(1/3)
    %    where w̃ = w / max(w)
    % ====================================================================
    w_max = max(W_abs(:));
    if w_max == 0; w_max = eps; end
    W_norm = W_abs / w_max;
    W3 = W_norm .^ (1/3);

    C_i = zeros(n, 1);
    for i = 1:n
        nb = find(B(i, :));
        k_i = length(nb);
        if k_i < 2; continue; end

        w3_i = W_norm(i, nb) .^ (1/3);   % (w̃_ij)^(1/3) for neighbors j
        sub_w3 = W3(nb, nb);             % (w̃_jh)^(1/3) for neighbor pairs

        % Matrix: (w̃_ij * w̃_ih * w̃_jh)^(1/3) = w3_i(j) * w3_i(h) * sub_w3(j,h)
        contrib = (w3_i(:) * w3_i(:)') .* sub_w3;
        contrib(1:(k_i+1):end) = 0;       % zero diagonal (j == h)
        C_i(i) = sum(contrib(:)) / (k_i * (k_i - 1));
    end
    M.C = mean(C_i);
    M.C_i = C_i;

    % ====================================================================
    % 2. Global efficiency + characteristic path length
    %    Distance d_ij = 1 / w_ij (inverse weight)
    % ====================================================================
    D = dijkstra_all(W_abs);
    D(D == 0) = Inf;                     % exclude self
    invD = 1 ./ D;
    invD(isinf(invD)) = 0;
    invD(1:n+1:end) = 0;
    n_pairs = n * (n - 1);

    % Global efficiency
    M.Eg = sum(invD(:)) / n_pairs;

    % Nodal efficiency
    Ne = zeros(n, 1);
    for i = 1:n
        row = invD(i, :); row(i) = 0;
        Ne(i) = sum(row) / (n - 1);
    end
    M.Ne = Ne;

    % Characteristic path length (harmonic mean — handles disconnected)
    if sum(invD(:)) > 0
        M.L = n_pairs / sum(invD(:));
    else
        M.L = Inf;
    end

    % ====================================================================
    % 3. Local efficiency
    %    Eloc_i = efficiency of the subgraph induced by i's neighbors
    % ====================================================================
    Eloc_i = zeros(n, 1);
    for i = 1:n
        nb = find(B(i, :));
        k_i = length(nb);
        if k_i < 2; continue; end
        sub_W = W_abs(nb, nb);
        if all(sub_W(:) == 0); continue; end
        sub_D = dijkstra_all(sub_W);
        sub_iD = 1 ./ sub_D;
        sub_iD(isinf(sub_iD)) = 0;
        sub_iD(1:(k_i+1):end) = 0;
        Eloc_i(i) = sum(sub_iD(:)) / (k_i * (k_i - 1));
    end
    M.Eloc = mean(Eloc_i);
    M.Eloc_i = Eloc_i;

    % ====================================================================
    % 4. Degree centrality (weighted)
    % ====================================================================
    M.DC_i = sum(W_abs, 2);
    M.DC = mean(M.DC_i);

    % ====================================================================
    % 5. Small-worldness (vs degree-preserving random networks)
    % ====================================================================
    if opts.NRandom > 0
        Cr = zeros(opts.NRandom, 1);
        Lr = zeros(opts.NRandom, 1);
        for r = 1:opts.NRandom
            B_rand = random_rewire(B);
            k_rand = sum(B_rand, 2); k_rand(k_rand == 0) = 1;

            % Binary clustering
            c_acc = 0;
            for ii = 1:n
                nbrs = find(B_rand(ii, :));
                m = length(nbrs);
                if m >= 2
                    n_t = 0;
                    for jj = 1:m
                        for hh = jj+1:m
                            if B_rand(nbrs(jj), nbrs(hh)); n_t = n_t + 1; end
                        end
                    end
                    c_acc = c_acc + 2 * n_t / (m * (m - 1));
                end
            end
            Cr(r) = c_acc / n;

            % Path length
            Dr = dijkstra_all(double(B_rand));
            invDr = 1 ./ Dr;
            invDr(isinf(invDr) | isnan(invDr)) = 0;
            invDr(1:n+1:end) = 0;
            s = sum(invDr(:));
            if s > 0; Lr(r) = n_pairs / s; else; Lr(r) = Inf; end
        end
        good = isfinite(Cr) & Cr > 0 & isfinite(Lr) & Lr > 0;
        if any(good)
            M.C_rand = mean(Cr(good));
            M.L_rand = mean(Lr(good));
            M.gamma = M.C / M.C_rand;
            M.lambda = M.L / M.L_rand;
            M.sigma = M.gamma / M.lambda;
        else
            M.C_rand = NaN; M.L_rand = NaN;
            M.gamma = NaN; M.lambda = NaN; M.sigma = NaN;
        end
    else
        [M.C_rand, M.L_rand, M.gamma, M.lambda, M.sigma] = deal(NaN);
    end
end


% ========================================================================
% Dijkstra: weighted shortest paths (distance = 1/weight)
% ========================================================================
function D = dijkstra_all(W)
    n = size(W, 1);
    D = inf(n, n);
    for src = 1:n
        dist = inf(1, n);
        dist(src) = 0;
        visited = false(1, n);
        for ii = 1:n
            [~, u] = min(dist + visited * inf);
            if isinf(dist(u)); break; end
            visited(u) = true;
            for v = 1:n
                if W(u, v) > 0 && ~visited(v)
                    alt = dist(u) + 1 / W(u, v);
                    if alt < dist(v); dist(v) = alt; end
                end
            end
        end
        D(src, :) = dist;
    end
end


% ========================================================================
% Degree-preserving rewiring (Maslov-Sneppen algorithm)
% ========================================================================
function B_rand = random_rewire(B)
    n = size(B, 1);
    B_rand = B;
    [ei, ej] = find(triu(B_rand, 1));
    if length(ei) < 2; return; end
    n_attempts = min(length(ei) * 5, 2000);
    for iter = 1:n_attempts
        e1 = randi(length(ei));
        e2 = randi(length(ei));
        if e1 == e2; continue; end
        a = ei(e1); b = ej(e1);
        c = ei(e2); d = ej(e2);
        if length(unique([a b c d])) < 4; continue; end
        % Try swap a-c, b-d
        if B_rand(a,c) == 0 && B_rand(b,d) == 0
            B_rand(a,b)=0; B_rand(b,a)=0; B_rand(c,d)=0; B_rand(d,c)=0;
            B_rand(a,c)=1; B_rand(c,a)=1; B_rand(b,d)=1; B_rand(d,b)=1;
            ei(e1)=a; ej(e1)=c; ei(e2)=b; ej(e2)=d;
        end
    end
end


function M = empty_metrics(n)
    M.C = NaN; M.C_i = nan(n,1);
    M.L = Inf; M.Eg = NaN; M.Eloc = NaN;
    M.Eloc_i = nan(n,1); M.DC = NaN; M.DC_i = nan(n,1);
    M.Ne = nan(n,1); M.C_rand = NaN; M.L_rand = NaN;
    M.gamma = NaN; M.lambda = NaN; M.sigma = NaN;
end
