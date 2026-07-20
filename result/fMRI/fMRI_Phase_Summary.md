# fMRI 分析流程 — 阶段小结

**日期**: 2026-07-20
**状态**: 脚本框架完成，已用 4 名被试（2 MDD + 2 BD）跑通全流程

---

## 目录结构

```
D:\MRI\
├── 0_code/fMRI/                  ← MATLAB + R 分析脚本
├── result/
│   ├── MRS/                      ← MRS 分析结果
│   │   └── ...（本文不涉及）
│   └── fMRI/
│       ├── Stats/                ← 最终统计输出 CSV
│       ├── Figures/BrainNet/     ← 最终可视化 PNG
│       └── intermediate/         ← 中间结果（不纳入 git）
│           ├── preproc/          ← 预处理 + FC 中间文件
│           ├── FC_EdgeStats/     ← edge 置换检验
│           ├── FC_GroupStats_PALM/← 全脑 PALM (22 种子)
│           ├── BrainNet_Data/    ← BrainNet 输入文件
│           └── FC_ReHo_fALFF_ROIStats/
└── fMRI_Workflow.md             ← 完整操作手册
```

---

## 脚本架构

### 共通预处理（a1–a6）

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

| 步骤 | 脚本 | 产出 | 统计方法 |
|------|------|------|---------|
| 8 | `a71` | edge 置换检验 | 逐边缘 t 检验 + 5000 次置换 + max-stat FWE |
| 9 | `a8` | 球棍图 + 连接矩阵热图 | BrainNet Viewer |
| 10 | `a9` | CSV + 差异热图 | MDD-BD 差异 + Cohen's d |

### Pipeline 2 — 全脑 PALM + ROI 分析

| 步骤 | 脚本 | 产出 | 统计方法 |
|------|------|------|---------|
| 8 | `a72a` | 全脑 PALM T 图 (22 种子) | PALM + TFCE + 5000 置换 + 双尾 |
| 9 | `a72b` | ReHo/fALFF ROI 统计 | 22 ROI 逐 t 检验 + 5000 置换 + max-stat |
| 10 | `a72c` | BrainNet 皮层图 | PALM T 图皮层渲染 |

### 出图工具

| 工具 | 脚本 | 用途 |
|------|------|------|
| MATLAB | `a9` | 连接矩阵热图 + 差异热图 + 快速柱状图 |
| R | `plot_stats.R` | ggplot2 出版级柱状图 + 效应量森林图 |
| BrainNet | `a8`/`a72c` | 球棍图 + 皮层图 |

---

## 种子点（22 个）

```
DLPFC_L/R    rACC          sgACC        Thalamus_L/R
Amygdala_L/R Insula_L/R   Hippocampus_L/R
mPFC         OFC_L/R      Precuneus    Auditory_L/R
Caudate_L/R  PCC          NAcc_L
```

覆盖：
- **认知控制**: DLPFC, Caudate
- **情绪/突显**: sgACC, Amygdala, Insula
- **默认模式**: mPFC, PCC, Precuneus, Angular (计划)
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
- [x] Cohen's d 效应量
- [x] BrainNet 球棍图 + 皮层图
- [x] MDD-BD 差异热图（标显著）
- [x] CSV 导出（可直接喂给 R）
- [x] R ggplot2 柱状图 + 森林图
- [x] git 版本控制（代码 + 最终输出）

---

## 后续建议（数据充足后）

- 正式分析前先确定 **多重比较校正策略**（max-stat vs FDR）
- 可补充 **Angular Gyrus** 补齐 DMN 三角
- 可补充 **fALFF/ReHo 全脑体素分析**（当前只做了 ROI 提取）
- **效应量报告**：Cohen's d + 95% CI（CSV 已含 d，CI 待加）
- **临床相关性**：FC 强度与量表（HDRS/YMRS 等）Spearman 相关
- **图表优化**：用 R 出出版级柱状图、森林图、相关性散点图
