# AAL-90 图论分析说明

## 一、图论网络分析原理

### 基本概念

将全脑划分为 90 个感兴趣区（ROI = 节点），两两 BOLD 时间序列的 Pearson 相关系数（Fisher Z 变换后）作为边的权重，构建一个 **90 × 90 的加权无向网络**。

| 概念 | 在图论中的含义 | 在脑网络中的含义 |
|------|---------------|-----------------|
| **节点 (node)** | 网络中的基本单元 | AAL-90 图谱的 90 个 ROI |
| **边 (edge)** | 节点之间的连接 | 功能连接强度（Fisher Z） |
| **权重 (weight)** | 连接的强弱 | 相关系数大小 |
| **度 (degree)** | 节点的连接数 | 该脑区与多少其他脑区有功能连接 |
| **模块 (module)** | 内部紧密连接的节点子集 | 功能网络（DMN, SN, CEN 等） |

### 稀疏度（Sparsity）

脑网络是密集连接的（90 节点之间最多 4005 条边），但许多弱连接包含大量生理噪声。**稀疏度阈值**仅保留最强的一部分边：

> 稀疏度 = 保留的边数 ÷ 总可能边数

例如稀疏度 0.15 → 仅保留权重最高的 15% 的边。

**为什么用多稀疏度 + AUC？**
- 不同稀疏度反映网络的不同拓扑特征
- 单一稀疏度的结果过于依赖阈值选择
- AUC（Area Under the Curve）跨 5%-40% 稀疏度积分，避免了阈值选择偏差，是神经科学图论的推荐做法

本分析在 **5%-40%** 范围以 **2% 步长**（共 18 个水平）逐级计算，最后用 **trapz** 求 AUC。

### BCT 指标计算

所有指标通过 **Brain Connectivity Toolbox（BCT, Rubinov & Sporns 2010）** 计算：

| 指标 | BCT 函数 | 公式 | 神经科学意义 |
|------|---------|------|------------|
| **聚类系数 C** | `clustering_coef_wu` | (2/k(k-1)) Σ (w̃ᵢⱼ w̃ᵢₕ w̃ⱼₕ)^⅓ | **局部信息处理效率**。高 C → 局部处理能力强 |
| **特征路径长度 L** | `charpath(distance_wei)` | (1/n(n-1)) Σ dᵢⱼ（d=1/w） | **全局信息传输速度**。低 L → 信息快速传递 |
| **全局效率 Eg** | `charpath(⋯,0,0)` | (1/n(n-1)) Σ 1/dᵢⱼ | **并行信息传输能力**。与 L 负相关 |
| **局部效率 Eloc** | `efficiency_wei(W,2)` | 邻居子图的全局效率均值 | **局部容错能力**。节点移除后局部功能保持程度 |
| **节点中心度 DC** | `strengths_und` | Σⱼ wᵢⱼ | **枢纽地位**。高 DC → 该节点是网络核心枢纽 |
| **节点效率 Ne** | 逆距离矩阵按行平均 | (1/(n-1)) Σⱼ≠ᵢ 1/dᵢⱼ | **节点在全网中的通信效率** |

**加权 vs 二值化**: 加权网络保留连接强度信息，但加权聚类系数（Onnela 算法）要求权重在 [0,1] 范围内。先用 `weight_conversion(W, 'normalize')` 归一化。

### 小世界属性

脑网络兼具**规则网络**的高聚类和**随机网络**的短路径（Watts & Strogatz, 1998）：

- **γ = C / C_rand**（聚类比）：>1 表示网络比随机网络更具聚类性
- **λ = L / L_rand**（路径比）：≈1 表示路径长度与随机网络相当
- **σ = γ / λ**（小世界指标）：>1 即为小世界网络

其中 C_rand 和 L_rand 来自 **30 次度保持随机化**（Maslov-Sneppen rewiring）的零分布均值。随机化时保留度分布但不保留权重，因此使用二值化网络。

### 统计方法

**组间比较**: 两独立样本 t 检验（MDD vs BD）

**多重比较校正** — **最大统计量置换检验 (max-stat FWE)**:

1. 在每个稀疏度水平计算所有 90 个节点的 t 统计量，取 AUC 整合
2. 对 AUC 值进行 t 检验，得到 90 个观测 t 值
3. **5000 次置换**: 随机打乱组标签 → 重新计算 90 个节点 t 值 → 记录最大 |t|
4. 构建 5000 个 max|t| 的零分布
5. p_FWE(节点 i) = 零分布中 max|t| ≥ |t_obs(i)| 的比例

> **⚠️ 当前样本量**: 仅 4 名被试（2 MDD + 2 BD），统计效力极低。p_FWE 校正后几乎不可能发现显著差异。**Cohen's d 效应量在这里比 p 值更有参考价值**（d = 0.2 小, 0.5 中, 0.8 大）。

### 脑解剖模块划分

AAL-90 按解剖位置分为 7 个模块，用于热图重排和结果解读：

| 模块 | ROI | 含括脑区 |
|------|-----|---------|
| **Frontal** | 1-30 | 前中央回、额上/中/下回、眶额、辅助运动区、脑岛等 |
| **Cingulate** | 31-36 | 前/中/后扣带回 |
| **MedTemporal** | 37-42 | 海马、海马旁回、杏仁核 |
| **Occipital** | 43-56 | 距状裂、楔叶、舌回、枕叶各亚区、梭状回 |
| **Parietal** | 57-70 | 后中央回、顶上/下叶、缘上回、角回、楔前叶 |
| **Subcortical** | 71-78 | 尾状核、壳核、苍白球、丘脑 |
| **Temporal** | 79-90 | 颞上/中/下回、颞极、Heschl 回 |

---

## 二、图表解读

### 1. 稀疏度曲线

**文件**: `GraphTheory/Figures/Sparsity_{C,L,Eg,Eloc,DC,sigma}.png`

**内容**: 6 张独立图，每个图显示一个全局指标随稀疏度（5%-40%）的变化。蓝色 = MDD，红色 = BD。阴影 = 均值 ± SEM。

**每个指标的典型解读**:

| 指标 | 曲线的正常形状 | 组间差异的可能含义 |
|------|-------------|------------------|
| **C (聚类系数)** | 随稀疏度增加而上升 | MDD 患者 C 降低 → 局部信息整合效率下降 |
| **L (路径长度)** | 随稀疏度增加而下降 | BD 患者 L 升高 → 全局信息传输受损 |
| **Eg (全局效率)** | 随稀疏度增加而上升 | 抑郁症常显示全局效率下降 |
| **Eloc (局部效率)** | 随稀疏度增加而上升 | 双相障碍可能有局部效率代偿性升高 |
| **DC (度中心度)** | 随稀疏度增加而线性上升 | 反映全脑整体连接强度的差异 |
| **σ (小世界)** | ≈1.0-1.4，随稀疏度缓慢波动 | 两组都应在 >1 水平 = 小世界网络 |

### 2. -log₁₀(p) 柱状图

**文件**: `GraphTheory/Figures/NodalLogp_{C_i,Ne_i,Eloc_i,DC_i}.png`

**内容**: 4 张独立图，每张显示 90 个节点在某个节点指标上的 **p_FWE 校正**后的 -log₁₀(p)。

| 元素 | 含义 |
|------|------|
| 灰色柱体 | p_FWE ≥ 0.05（不显著） |
| 红色柱体 | p_FWE < 0.05（显著） |
| 虚线 | p = 0.05 阈值线（y = 1.30） |
| `*` | 显著节点标记 |
| 底部彩色条带 | 7 个解剖模块的颜色标识 |
| 柱体上方文字 | 显著节点的 AAL 名称 |

**注意事项**：
- 使用 **p_FWE（置换校正）**，而非未校正 p 值
- 4 被试条件下校正后几乎不可能显著 → 看到全灰是**正常的**
- 标题和纵轴已标注 `_FWE` 以示区分

### 3. Hub 重叠图

**文件**: `GraphTheory/Figures/Hub_overlap.png`

**内容**: 90 个节点的 Degree Centrality AUC 值**降序排列**，标注 Top 10% Hub 的组特异性。

| 颜色 | 含义 |
|------|------|
| **紫色** | MDD 和 BD 两组共有的 Hub（shared） |
| **蓝色** | 仅在 MDD 组进入 Top 10% 的 Hub（MDD-specific） |
| **红色** | 仅在 BD 组进入 Top 10% 的 Hub（BD-specific） |
| **灰色** | 非 Hub 节点 |

**临床意义**:
- Shared hub → 大脑的核心枢纽，不受疾病影响
- MDD-specific hub → MDD 组代偿性增强的连接枢纽
- BD-specific hub → BD 组特异性增强的连接枢纽

**计算方法**: 对每组的 4 个被试（各 2 个 MDD + 2 个 BD，注意此处指全组分析中的亚组），取 DC AUC 的组均值，取 Top 9 个节点（90 × 10%），然后取交集/差集。

### 4. 模块热图

**文件**: `GraphTheory/Figures/FC_ModularHeatmap_{MDD,BD,Diff}.png`

**内容**: 3 张独立图，按 7 个解剖模块重排的 90×90 功能连接矩阵。MDD / BD 面板显示各组的平均 Fisher Z 连接，Diff 面板显示 MDD − BD 差值。

**怎么看**:
- 每个像素 = 一对 ROI 之间的 Fisher Z（atanh of Pearson r）
- 色轴 [-2, 2] 对称（Fisher Z 的 99% 分位数约 1.94）
- 黑线分隔 7 个模块
- 对角线上颜色最深的是**模块内部连接**（同一模块的 ROI 间连接更强）

**模块模式的典型特征**:
- 对角线附近块 > 非对角线块 → **模块化组织**
- 如果某模块内部连接颜色暗淡 → 该模块的内聚性受损
- Diff 面板中偏红 = MDD > BD，偏蓝 = MDD < BD

---

## 三、方法选择

### AAL-90  vs  22 种子点

| 维度 | 22 种子点 FC（Pipeline 1/2） | AAL-90 图论（Pipeline 3） |
|------|---------------------------|-------------------------|
| **方法性质** | 假设驱动（hypothesis-driven） | 数据驱动（data-driven） |
| **覆盖范围** | 22 个先验 ROI | 全脑 90 个 ROI |
| **分析目标** | 特定通路差异 | 全脑拓扑结构差异 |
| **组间比较** | 逐边缘置换（231 tests） | 节点级 + 全局指标（90 × 4 tests） |
| **互补性** | — | 图论指标提供了种子点分析无法捕捉的网络整体特征 |

### BCT vs GRETNA

BCT 是底层函数库，GRETNA 是 GUI 包装。本实现直接调用 BCT 函数，原因：
- 计算流程完全透明，可逐行审查
- 灵活控制阈值策略和随机化参数
- 无 GUI 依赖，便于批处理
- 结果与 GRETNA 可比的（底层算法相同）

---

## 四、文件清单

```
result/fMRI/GraphTheory/
├── Figures/
│   ├── Sparsity_{C,L,Eg,Eloc,DC,sigma}.png    ← 6 张稀疏度曲线
│   ├── NodalLogp_{C_i,Ne_i,Eloc_i,DC_i}.png    ← 4 张 -log₁₀(p) 图
│   ├── Hub_overlap.png                          ← Hub 重叠图
│   ├── FC_ModularHeatmap_{MDD,BD,Diff}.png      ← 3 张模块热图
│   └── BrainNet_sig_{DC,Ne}_{MDD,BD}.png        ← BrainNet 球棍图
├── Hippocampal/                                  ← 海马子分析
│   ├── Sparsity_Hippocampal_Ne.png               ← 海马节点效率稀疏度曲线
│   ├── Hippocampal_Ne_AUC.png                    ← 海马 Ne AUC 柱状图
│   ├── Hippocampal_nodal_efficiency.csv          ← 各被试原始值
│   └── Hippocampal_nodal_stats.csv               ← t 检验 + Cohen's d
├── Stats/
│   ├── GraphTheory_global_stats.csv              ← 全局指标统计
│   ├── GraphTheory_nodal_stats.csv               ← 节点指标统计
│   └── GraphTheory_README.md                     ← 本文件
└── intermediate/FC_GraphTheory/                  ← 中间数据 (a73a)
    ├── GraphMetrics.mat                          ← 完整图论指标
    ├── CorrelationMatrices.mat                   ← 90×90 连接矩阵
    ├── ROI_TimeSeries.mat                        ← ROI 时间序列
    └── AAL_resampled.nii                         ← 重采样 AAL 图谱
```

---

## 五、引用

- Tzourio-Mazoyer et al. (2002) *NeuroImage* 15:273-289 — AAL 图谱
- Watts & Strogatz (1998) *Nature* 393:440-442 — 小世界网络
- Rubinov & Sporns (2010) *NeuroImage* 52:1059-1069 — BCT
- Onnela et al. (2005) *Phys Rev E* 71:065103 — 加权聚类系数
- Maslov & Sneppen (2002) *Science* 296:910-913 — 度保持随机化
- Xia et al. (2013) *PLoS ONE* 8:e68910 — BrainNet Viewer
