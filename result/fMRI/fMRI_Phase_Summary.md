# fMRI 分析流程 — 阶段小结

**日期**: 2026-07-22
**状态**: 4 条 Pipeline 全部搭建并运行完成，已用 4 名被试（2 MDD + 2 BD）跑通全流程

---

## 最终目录结构

```
result/fMRI/
├── FC/                          ← 种子点 FC 分析结果
│   ├── Figures/                 ← 球棍图 + 皮层图 + cfg
│   └── Stats/                   ← CSV + README
├── GraphTheory/                 ← AAL-90 图论分析结果
│   ├── Figures/                 ← 13 张图
│   └── Stats/                   ← CSV + README
├── MRS/                         ← MRS 分析结果
├── intermediate/                ← 所有中间数据（不纳入 git）
│   ├── FC_GraphTheory/          ← GraphMetrics.mat 等
│   ├── FC_EdgeStats/            ← 边缘置换检验
│   ├── FC_GroupStats_PALM/      ← PALM + TFCE
│   ├── FC_ReHo_fALFF_ROIStats/  ← ReHo/fALFF 统计
│   ├── BrainNet_Data/           ← BrainNet 输入文件
│   └── preproc/                 ← 预处理全部文件
├── fMRI_Phase_Summary.md        ← 本文档
└── fMRI_Workflow.md             ← 完整操作手册
```

---

## 脚本架构（4 条 Pipeline）

### 共通预处理（a1–a6, 所有 Pipeline 共享）

| 步骤 | 脚本 | 产出 | 说明 |
|------|------|------|------|
| 1 | `a1` | 预处理 BOLD + T1 | SPM 标准流程 |
| 2 | `a2` | `wtemp_4d_dartel.nii` | DARTEL 归一化 |
| 3 | `a3.5` | ReHo + fALFF + 6mm 平滑 | 局部脑活动指标 |
| 4 | `a3` | `zFC_<seed>.nii` (~22) | 种子点全脑 FC |
| 5 | `a4` | `wzFC_<seed>.nii` | MNI 配准 |
| 6 | `a5` | `EdgeFiles/*_edge.edge` | 22×22 连接矩阵 (Fisher Z) |
| 7 | `a6` | `BrainNet_Data/` | 整理可视化文件 |

### Pipeline 1 — 种子点 FC Edge 分析

**核心问题**: 22 个种子点之间的连接在 MDD vs BD 中是否有差异？

| 步骤 | 脚本 | 产出 | 统计方法 |
|------|------|------|---------|
| 8 | `a71` | edge 置换检验 | 逐边缘 t 检验 + 5000 置换 + max-stat FWE |
| 9 | `a8` | 球棍图 (边阈 0.3) | BrainNet Viewer |
| 10 | `a9` | CSV + 热图 | MDD-BD 差异 + Cohen's d |

### Pipeline 2 — 全脑 PALM + ReHo/fALFF

**核心问题**: 每个种子点的全脑连接模式在 MDD vs BD 中是否有差异？

| 步骤 | 脚本 | 产出 | 统计方法 |
|------|------|------|---------|
| 8 | `a72a` | PALM T 图 (22 种子) | PALM + TFCE + 5000 置换 + 双尾 |
| 9 | `a72b` | ReHo/fALFF ROI 统计 | 22 ROI t 检验 + 5000 置换 + max-stat |
| 10 | `a72c` | 皮层图 (体素阈 3.1) | PALM T 图皮层渲染 |

### Pipeline 3 — AAL-90 图论分析

**核心问题**: 全脑网络拓扑结构（小世界、效率、枢纽）在 MDD vs BD 中是否有差异？

| 步骤 | 脚本 | 产出 | 统计方法 |
|------|------|------|---------|
| 8 | `a73a` | 图论指标 + 统计 CSV | BCT 6 指标 × 18 稀疏度 + AUC + 5000 置换 |
| 9 | `a73b` | 13 张可视化图 + BrainNet | 稀疏度曲线 / -log₁₀(p) / Hub / 热图 |

---

## 种子点（22 个，Pipeline 1/2 共用）

```
DLPFC_L/R    rACC          sgACC        Thalamus_L/R
Amygdala_L/R Insula_L/R   Hippocampus_L/R
mPFC         OFC_L/R      Precuneus    Auditory_L/R
Caudate_L/R  PCC          NAcc_L
```

覆盖：
- **认知控制**: DLPFC, Caudate
- **情绪/突显**: sgACC, Amygdala, Insula
- **默认模式**: mPFC, PCC, Precuneus
- **奖赏**: OFC, NAcc
- **感觉/运动**: Thalamus, Auditory
- **对照节点**: Auditory

---

## 已实现的功能

- [x] 全自动预处理 + DARTEL 归一化
- [x] 22 种子点全脑 FC + MNI 配准
- [x] ReHo + fALFF 计算 + 平滑
- [x] 22×22 edge 矩阵 + 置换检验 (max-stat FWE)
- [x] PALM 全脑体素级 TFCE + FWE
- [x] ReHo/fALFF ROI 置换检验
- [x] **AAL-90 图论指标**（C, L, Eg, Eloc, DC, Ne, σ）
- [x] **小世界分析**（γ, λ, σ vs 度保持随机网络）
- [x] **Hub 分析**（Top 10% DC 节点，shared/specific 分组）
- [x] **模块化热图**（7 解剖模块重排 + Fisher Z 色轴 [-2,2]）
- [x] Cohen's d 效应量报告
- [x] BrainNet 球棍图 + 皮层图（带阈值）
- [x] CSV + README 结构化输出（FC/ + GraphTheory/ 分离）
- [x] **GIFT 组 ICA**（Infomax, 30 成分, 两步 PCA）
- [x] **FNC 功能网络连接 + 置换检验**
- [x] **成分识别**（低频功率比 + 模板匹配）
- [x] **成分空间图 + 频谱图可视化**
- [x] **FNC 热图 + 差异柱状图**
- [x] CSV + README 结构化输出（ICA/ 分离）
- [x] git 版本控制（代码 + 最终输出）

---

## Pipeline 4 — ICA 分析（已完成）

**核心问题**: 数据驱动地分离出默认网络（DMN）、突显网络（SN）和执行网络（CEN），观察 MDD vs BD 在大尺度脑网络内部及网络间连接的差异。

**工具**: **GIFT v4.0.6.0**（已安装于 `D:\MRI\toolbox\fMRI常用工具包\gift\`）

### 分析流程

```
所有被试的 resampled_3mm.nii（59×94×93 @3mm, 590 vol, DARTEL-MNI）
         ↓
两步 PCA 降维：个体 590→45，组 45×4→30
         ↓
组空间 ICA（Infomax, 30 成分, 73 次迭代收敛）
         ↓
GICA 反重构 → 各被试 30 个成分时间序列
         ↓
FNC 分析：成分间 Pearson 相关 → Fisher Z
         ↓
组间比较：MDD vs BD，t 检验 + 5000 置换 + max-stat FWE
```

### 脚本

| 步骤 | 脚本 | 产出 | 说明 |
|------|------|------|------|
| 1 | `a74_ica_analysis.m` | 组 ICA + FNC 统计 | GIFT 批处理 → 成分图 → 时间序列 → FNC 置换检验 |
| 2 | `a74b_visualize_ica.m` | 可视化图表 | FNC 热图 / 成分空间图 / 频谱图 / 差异柱状图 |

### 产出文件

```
result/fMRI/ICA/
├── Figures/
│   ├── FNC_heatmap_{MDD,BD,Diff}.png    ← 3 张 FNC 热图
│   ├── FNC_diff_bar.png                  ← Top 20 FNC 差异柱状图
│   ├── ICA_comp_{IC*}_axial.png          ← 成分空间图（6 个候选成分）
│   ├── ICA_comp_{IC*}_spectrum.png       ← 成分频谱图（6 个候选成分）
│   └── FNC_sorted_heatmap.png            ← 按低频功率排序的热图
├── Stats/
│   ├── ICA_FNC_group_stats.csv           ← FNC 统计（435 边缘）
│   ├── ICA_FNC_group_mean.csv            ← MDD/BD 组均值
│   ├── ICA_FNC_pfwe_matrix.csv           ← p_FWE 矩阵
│   ├── ICA_component_mapping.csv         ← 成分识别映射
│   └── ICA_README.md                     ← 方法原理 + 图表解读
└── intermediate/ICA/                     ← GIFT 全部中间文件
```

### 算法参数

| 参数 | 值 | 说明 |
|------|-----|------|
| 算法 | Infomax (extended=0) | 亚高斯源假设（fMRI 标准） |
| 成分数 | 30 | 经典 fMRI ICA 设置 |
| 降维步数 | 2 | PC1: 590→45, PC2: 180→30 |
| 反重构 | GICA (type 4) | 组 ICA 标准反重构 |
| 标定 | Z-scores | 空间图归一化 |
| 预处理 | 强度归一化 | 各体素除以均值 |
| 置换 | 5000 次 max-stat FWE | 控制族系错误率 |

---

## 后续建议

- **正式分析**：收集更多被试后再运行所有 Pipeline
- **ICA 精修**：导入 Neuromark 模板进行约束 ICA（MOO-ICAR），实现自动化成分识别
- **ICA 稳定性**：用 ICASSO 多次运行 Infomax，筛选最稳定的成分
- **效应量 CI**：为 Cohen's d 添加 95% 置信区间
- **临床相关**：FC/图论/ICA 指标与量表（HDRS/YMRS）Spearman 相关
- **R 出版级图表**：用 ggplot2 精修柱状图、森林图
