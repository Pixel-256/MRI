# FC 功能连接分析说明

## 概述

本分析基于 22 个先验种子点，计算全脑功能连接（FC），通过两种互补的统计策略评估 MDD 与 BD 的组间差异。

| 策略 | 脚本 | 问题 |
|------|------|------|
| **Pipeline 1: FC Edge** | a71 → a8 → a9 | 种子点之间的连接是否有组间差异？ |
| **Pipeline 2: PALM + ReHo/fALFF** | a72a → a72b → a72c | 种子点全脑连接模式是否有差异？ |

---

## Pipeline 1 — Seed-based FC Edge Analysis

### 方法原理

**种子点功能连接（Seed-based FC）**: 选取特定脑区作为种子点，提取其 BOLD 时间序列均值，与全脑各体素时间序列计算 Pearson 相关系数，经 Fisher Z 变换得到该种子点的全脑功能连接图。

### 22 个种子点

覆盖与 MDD/BD 病理生理相关的核心环路：

| 网络/环路 | 种子点 | 左右 | 在 MDD/BD 中的意义 |
|-----------|--------|------|-------------------|
| 认知控制网络 (CEN) | DLPFC, Caudate | L/R | MDD 患者 DLPFC 对负性情绪的调控减弱 |
| 突显网络 (SN) | sgACC, Amygdala, Insula | L/R* | sgACC 过度活跃与 ruminative 思维相关 |
| 默认模式网络 (DMN) | mPFC, PCC, Precuneus | — | DMN 异常连接是 MDD 的核心特征 |
| 奖赏回路 | OFC, NAcc | L/R* | 快感缺失（anhedonia）的核心环路 |
| 丘脑-皮层环路 | Thalamus | L/R | 感觉门控和情绪信息中继 |
| 感觉对照 | Auditory | L/R | 作为对照节点，预期无组间差异 |
| 边缘系统 | Hippocampus | L/R | MDD 患者海马体积减小、功能异常 |
| 前扣带 | rACC | — | 情绪冲突监控 |

（*部分种子点仅单侧可用）

### 22 × 22 连接矩阵

每对种子点之间提取连接强度（zFC 值在另一种子点 ROI 内的均值），得到一个对称的 22×22 Fisher Z 矩阵，包含 231 个独立边缘。

### 边缘置换检验（max-stat FWE）

```
H₀: 该边缘的连接强度在 MDD 与 BD 之间无差异
```

1. 逐边缘两样本 t 检验（231 个边缘）
2. 随机打乱组标签 **5000 次**
3. 每次计算所有边缘的最大 |t|，构建零分布
4. 每个边缘的 p_FWE = 零分布中 max|t| ≥ 其观测 |t| 的比例
5. 同时报告 Cohen's d 效应量（独立于样本量）

> 注意：max-statistic 是 Family-Wise Error（FWE）校正的一种，控制**至少一个假阳性**的概率。比 Bonferroni 更宽松，比 FDR 更保守。

### 图表

**球棍图（ball-and-stick）**:
- `FC/Figures/MDD_mean_network.png` / `BD_mean_network.png`
- 球 = 种子点（位置 = MNI 坐标, 颜色/大小 = 连接强度）
- 棍 = 功能连接（颜色 = Fisher Z 值, 粗细 = 强度）
- 边阈值: 仅显示 Fisher Z > **0.3** 的连接
- cfg: `FC/Figures/brainnet_cfg.mat`

**差异热图**:
- `FC/Stats/FC_MDDvsBD_diff.png`
- 22×22 矩阵的 MDD 均值 − BD 均值
- 星号 `*` 标记未校正 p < 0.05 的边缘
- 色轴 [-1, 1]（Fisher Z）

**海马子分析** (`FC/Hippocampal/`):
- 海马种子点与 mPFC 的功能连接，MDD vs BD 组间 t 检验 + Cohen's d
- `Hippocampal_mPFC_FC.png` — 柱状图（含个体散点）
- `Hippocampal_mPFC_FC.csv` — 各被试原始 Fisher Z 值
- `Hippocampal_mPFC_stats.csv` — t 检验统计量 + 效应量

**CSV 输出**:
- `FC/Stats/FC_edge_permutation_stats.csv` — 231 个边缘的完整统计
- `FC/Stats/FC_MDDvsBD_diff.csv` — 差异矩阵

---

## Pipeline 2 — Whole-brain PALM + ReHo/fALFF

### PALM 置换检验

PALM（Permutation Analysis of Linear Models, Winkler et al. 2014）适用于 fMRI 组间分析。

**与 SPM GLM 参数方法的对比**:

| 特性 | SPM GLM（参数） | PALM（非参数置换） |
|------|----------------|-------------------|
| 分布假设 | 正态分布 | 无假设 |
| 小样本表现 | 易膨胀 | 偏保守但有效 |
| 多重比较校正 | 依赖 RFT | 天然置换 FWE |
| 可重复性 | 一般 | 较好 |

### TFCE（Threshold-Free Cluster Enhancement）

传统方法需要预设 `k > 10` 等团块阈值，TFCE 无需此参数：
- 每个体素的 TFCE 值 = 信号强度^2 × 团块大小^(2/3) 的积分
- 同时考虑体素级差异 + 空间聚簇范围
- 输出 TFCE 统计图 → 置换 5000 次 → FWE 校正 p 值

### 分析流程

```
每个种子点的 zFC_<seed>.nii
         ↓
设计矩阵: [1,0] MDD, [0,1] BD
对比: [1,-1] (MDD > BD) + [-1,1] (MDD < BD)
         ↓
PALM: 5000 置换 + TFCE + 双尾
         ↓
输出: MDD_vs_BD_vox_tstat.nii + MDD_vs_BD_tfce_tstat_fwep.nii
```

### 皮层图

- 每个种子生成一张皮层 T 图（`cortex_<seed>_MDDvsBD.png`）
- 投射到 `BrainMesh_ICBM152` 皮层表面
- 暖色簇 = MDD > BD → 该种子点的连接在 MDD 组更强
- 冷色簇 = MDD < BD → 该种子点的连接在 BD 组更强
- 体素阈值: |T| > **3.1**（未校正，探索性水平）
- cfg: `FC/Figures/brainnet_cortex_cfg.mat`

> T 阈值 3.1 大致对应 p < 0.001（未校正），是 fMRI 文献中常用的探索性阈值。

### ReHo 和 fALFF

**ReHo (Regional Homogeneity, Zang et al. 2004)**:
- 计算 27 体素簇内 BOLD 时间序列的 Kendall 一致性系数（KCC）
- 反映局部神经活动的时间同步性
- MDD 患者常在前额叶/扣带回显示 ReHo 改变

**fALFF (fractional ALFF, Zou et al. 2008)**:
- 低频段（0.01-0.08 Hz）功率 ÷ 全频段功率
- 反映局部脑区自发神经活动的相对强度
- fALFF 比 ALFF 对生理噪声（呼吸、心跳）更稳健

**柱状图**:
- `FC/Stats/ReHo_MDDvsBD_bar.png` / `fALFF_MDDvsBD_bar.png`
- 22 个种子 ROI 提取均值，MDD(蓝) vs BD(红) 分组条
- 星号标记未校正 p < 0.05 的 ROI

---

## 文件清单

```
result/fMRI/FC/
├── Figures/
│   ├── MDD_mean_network.png           ← 球棍图: MDD 组平均网络
│   ├── BD_mean_network.png            ← 球棍图: BD 组平均网络
│   ├── MDD_mean_connectivity_heatmap.png ← 连接矩阵热图
│   ├── BD_mean_connectivity_heatmap.png  ← 连接矩阵热图
│   ├── FC_MDDvsBD_diff.png            ← 差异热图
├── Hippocampal/                   ← 海马子分析
│   ├── Hippocampal_mPFC_FC.png    ← 海马-mPFC 连接柱状图
│   ├── Hippocampal_mPFC_FC.csv    ← 各被试原始值
│   └── Hippocampal_mPFC_stats.csv ← t 检验 + Cohen's d
│   ├── brainnet_cfg.mat               ← 球棍图配置 (边阈 0.3)
│   ├── brainnet_cortex_cfg.mat        ← 皮层图配置 (T 阈 3.1)
│   └── cortex_*.png                   ← 22+ 种子点皮层 T 图
├── Stats/
│   ├── FC_edge_permutation_stats.csv  ← 边缘置换统计
│   ├── FC_MDDvsBD_diff.csv            ← 差异矩阵
│   ├── ReHo_roi_stats.csv             ← ReHo ROI 统计
│   ├── fALFF_roi_stats.csv            ← fALFF ROI 统计
│   └── FC_README.md                   ← 本文件
└── intermediate/                      ← 中间数据
    ├── FC_EdgeStats/                  ← a71 输出
    ├── FC_GroupStats_PALM/            ← a72a 输出
    ├── FC_ReHo_fALFF_ROIStats/        ← a72b 输出
    └── BrainNet_Data/                 ← a6 输出
```

---

## 引用

- Seeley et al. (2007) *J Neurosci* 27:2349-2356 — 突显网络
- Raichle et al. (2001) *PNAS* 98:676-682 — 默认模式网络
- Winkler et al. (2014) *NeuroImage* 92:381-397 — PALM
- Smith & Nichols (2009) *NeuroImage* 44:83-98 — TFCE
- Zang et al. (2004) *NeuroImage* 22:394-400 — ReHo
- Zou et al. (2008) *J Neurosci Methods* 172:137-141 — fALFF
- Xia et al. (2013) *PLoS ONE* 8:e68910 — BrainNet Viewer
