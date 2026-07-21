# fMRI 操作手册

## 目录结构

```
result/fMRI/
├── FC/                          ← 种子点 FC 分析结果
│   ├── Figures/                 ← 球棍图 + 皮层图 + cfg
│   └── Stats/                   ← CSV + README
├── GraphTheory/                 ← AAL-90 图论分析结果
│   ├── Figures/                 ← 13 张图
│   └── Stats/                   ← CSV + README
├── ICA/                         ← 组 ICA + FNC 分析结果
│   ├── Figures/                 ← 成分图 + FNC 热图
│   └── Stats/                   ← CSV + README
├── intermediate/                ← 所有中间数据（不纳入 git）
│   ├── FC_GraphTheory/          ← GraphMetrics.mat 等
│   ├── FC_EdgeStats/            ← 边缘置换检验
│   ├── FC_GroupStats_PALM/      ← PALM + TFCE
│   ├── FC_ReHo_fALFF_ROIStats/  ← ReHo/fALFF 统计
│   ├── ICA/                     ← GIFT 组 ICA 中间文件
│   └── preproc/                 ← 预处理全部文件
├── MRS/                         ← MRS 分析结果
└── fMRI_Phase_Summary.md
```

## 原始数据

| 格式 | 位置 | 说明 |
|------|------|------|
| `.dcm` (DICOM) | `data/fMRI/<SubjectName>/<SeriesNum_SeriesName>/` | BOLD + T1 原始扫描 |
| `.nii` | `result/fMRI/intermediate/preproc/NIfTI/<subj>/<SeriesNum_SeriesName>/` | DICOM 转换后 |

被试目录名格式：`<英文名>_<中文拼音>_P<患者号>_<序列号>`

---

## Step 1 — 预处理

**脚本**: `0_code/fMRI/a1_batch_fMRI_preprocess.m`
**操作**: 在 MATLAB Desktop 中 F5 运行（全自动，无需 GUI）

**输入**: `NIfTI/<subj>/` 下的 BOLD + T1 NIfTI
**输出**: `preprocessed_v2/<subj>/FinalOutput/`

| 输出文件 | 说明 |
|---------|------|
| `r*.nii` | 头动校正后 BOLD |
| `mean*.nii` | 平均 BOLD |
| `c1/c2*.nii` | GM/WM 分割 |
| `rp_*.txt` | 头动参数 |
| `sr*.nii` | 归一化前 BOLD（slice-timed + realigned） |

---

## Step 2 — DARTEL 归一化

**脚本**: `0_code/fMRI/a2_batch_dartel_normalize.m`
**操作**: MATLAB Desktop F5（全自动，首次~3h）

**输入**: 前一步的 `c1/c2*.nii` + `sr*.nii`
**输出**: `preprocessed_v2/<subj>/FinalOutput/`

| 输出文件 | 说明 |
|---------|------|
| `wtemp_4d_dartel.nii` | MNI 空间 4D BOLD（~6GB） |
| `Template_1_6.nii` | DARTEL 组模板 |
| `u_rc1*.nii` | 流场文件 |

---

## Step 3 — ReHo + fALFF

**脚本**: `0_code/fMRI/a3_5_batch_reho_falff.m`
**操作**: MATLAB Desktop F5（全自动，~5min/被试）

**输入**: `preprocessed_v2/<subj>/FinalOutput/wtemp_4d_dartel.nii`
**输出**: `result/fMRI/intermediate/preproc/ReHo/`, `result/fMRI/intermediate/preproc/fALFF/`

| 输出 | 说明 |
|------|------|
| `<subj>_ReHo.nii` | 局部一致性（KCC，27 体素簇） |
| `<subj>_fALFF.nii` | 分数低频振幅 |
| `<subj>_ALFF.nii` | 低频振幅（原始，一般用 fALFF） |
| `brain_mask_mni.nii` | MNI 空间脑掩膜 |

---

## Step 4 — 种子点 FC 计算

**脚本**: `0_code/fMRI/a3_batch_fc_analysis.m`
**操作**: MATLAB Desktop F5（全自动，新增种子点约 40s/个）

**输入**: `wtemp_4d_dartel.nii`
**输出**: `result/fMRI/intermediate/preproc/FC_Analysis/`

| 输出文件 | 说明 |
|---------|------|
| `<subj>/zFC_<seed>.nii` | 全脑 FC 图（Fisher Z, DARTEL 空间） |
| `<subj>/FC_<seed>.nii` | 全脑 FC 图（原始值） |
| `<subj>/ROI_FC_<seed>.txt` | 种子点平均时间序列 |
| `NodeFiles/<subj>_<group>.node` | 种子坐标文件（BrainNet 球形图用） |

**22 个种子点**:
```
DLPFC_L/R    rACC         sgACC        Thalamus_L/R
Amygdala_L/R Insula_L/R   Hippocampus_L/R
mPFC         OFC_L/R      Precuneus    Auditory_L/R
Caudate_L/R  PCC          NAcc_L
```

---

## Step 5 — MNI 配准

**脚本**: `0_code/fMRI/a4_batch_coreg_fc_to_mni.m`
**操作**: MATLAB Desktop F5（全自动，~5min）

**输入**: `FC_Analysis/<subj>/zFC_*.nii`
**输出**: `result/fMRI/intermediate/preproc/FC_Analysis_MNI/<subj>/wzFC_*.nii`

| 输出 | 说明 |
|------|------|
| `wzFC_<seed>.nii` | MNI 空间 FC 图（61×73×61 @3mm） |
| `Group_Mean/MDD_mean_wzFC_*.nii` | MDD 组平均 |

---

## Step 6 — 连接矩阵

**脚本**: `0_code/fMRI/a5_extract_edge_matrix.m`
**操作**: MATLAB Desktop F5（全自动，~1min）

**输入**: `FC_Analysis/<subj>/ROI_FC_*.txt`
**输出**: `FC_Analysis/EdgeFiles/`

| 输出 | 说明 |
|------|------|
| `<subj>_<group>_edge.edge` | 22×22 加权矩阵（Fisher Z） |
| `<subj>_<group>_edge_binary.edge` | 22×22 二值矩阵（\|z\|>0.1） |

---

## Step 7 — 整理 BrainNet 文件

**脚本**: `0_code/fMRI/a6_organize_brainnet_files.m`
**操作**: MATLAB Desktop F5（全自动，~10s）

**输入**: FC_Analysis_MNI + NodeFiles + EdgeFiles
**输出**: `result/fMRI/intermediate/BrainNet_Data/`

```
BrainNet_Data/
├── Huang_Ji_P4312926_29631_MDD/
│   ├── wzFC_*.nii      ← 22 个全脑 FC 图
│   ├── *_MDD.node      ← 种子坐标
│   └── *_MDD_edge.edge ← 连接矩阵
├── Qian_Jin_Hao_*_MDD/
├── Xiong_Yi_Qi_*_BD/
├── Zhang_Yan_*_BD/
└── MDD_mean/
```

---

## Pipeline 3 — AAL-90 图论网络分析

### Step 8 — a73a: 图论指标计算 + 统计

**脚本**: `0_code/fMRI/a73a_graph_theory_aal90.m`
**操作**: MATLAB Desktop F5（全自动，含 ROI 提取，约 10min）

**输入**: `FC_Analysis/<subj>/resampled_3mm.nii`
**输出**: `result/fMRI/intermediate/FC_GraphTheory/`

| 输出 | 说明 |
|------|------|
| `GraphTheory_global_stats.csv` | 6 个全局指标 × MDD/BD 组间比较 |
| `GraphTheory_nodal_stats.csv` | 90 个节点 × 4 指标 × T/p_FWE/Cohen's d |
| `GraphMetrics.mat` | 完整指标（供 a73b 出图） |

**方法**: AAL-90 图谱提取时间序列 → 90×90 Pearson 相关 → BCT 图论指标（18 个稀疏度 5%-40%）→ AUC 整合 → 组间 t 检验 + 5000 置换 max-stat FWE 校正

---

### Step 9 — a73b: 图论可视化

**脚本**: `0_code/fMRI/a73b_visualize_graph_theory.m`
**操作**: MATLAB Desktop F5（全自动，~1min）

**输入**: a73a 输出的 GraphMetrics.mat + CorrelationMatrices.mat
**输出**: `FC_GraphTheory/Figures/`

| 图 | 说明 | 文件 |
|----|------|------|
| 稀疏度曲线 | 6 个指标 × 稀疏度趋势 MDD vs BD | `Sparsity_{C,L,Eg,Eloc,DC,sigma}.png` |
| -log₁₀(p) 柱状图 | 90 节点 × 4 指标，p_FWE 标显著 | `NodalLogp_{C_i,Ne_i,Eloc_i,DC_i}.png` |
| Hub 重叠 | Top 10% DC 节点，shared/specific 着色 | `Hub_overlap.png` |
| 模块热图 | 按 7 解剖模块排序，Fisher Z | `FC_ModularHeatmap_{MDD,BD,Diff}.png` |
| BrainNet | 仅显著节点 + top 40% 边 | `BrainNet_sig_{DC,Ne}_{MDD,BD}.png` |

**详细解读**: `result/fMRI/GraphTheory/Stats/GraphTheory_README.md`

### Step 8 — a71_edge_permutation: FC edge 置换检验

**脚本**: `0_code/fMRI/a71_edge_permutation.m`
**操作**: MATLAB Desktop F5（全自动，~30s）

**输入**: `FC_Analysis/EdgeFiles/<subj>_<grp>_edge.edge`（22×22 Fisher Z 矩阵）
**输出**: `result/fMRI/intermediate/FC_EdgeStats/`

| 输出 | 说明 |
|------|------|
| `edge_permutation.mat` | 完整结果（MATLAB） |
| `edge_permutation_stats.csv` | 231 个边缘 × T, p_unc, p_FWE |

**方法**: 逐边缘 t 检验 + 5000 次置换 + max-statistic 全矩阵 FWE 校正

---

### Step 9 — a8: BrainNet 球棍图 + 热图

**脚本**: `0_code/fMRI/a8_batch_brainnet_export.m`

首次需 GUI 调参保存配置，之后全自动出图。

#### 首次：GUI 手动调参 + 保存配置

```matlab
>> addpath('D:\MRI\toolbox\fMRI常用工具包\fMRI常用工具包\BrainNet')
>> BrainNet
```

弹出 BrainNet Viewer 窗口后，按以下顺序操作：

**① 加载文件**
```
File → Load Files
  Surface file → Browse → 选 BrainMesh_ICBM152.nv
    路径: ...\BrainNet\Data\SurfTemplate\BrainMesh_ICBM152.nv
  Data file (node) → 留空
  Data file (edge) → 留空
  Data file (volume/mapping) → Browse → 选一个 wzFC 文件
    路径: result\BrainNet_Data\MDD_mean\MDD_mean_wzFC_sgACC.nii
  → OK
```

**② 调参数**
```
Option → Volume → Mapping
  Display: Positive & Negative
  Positive Range: 0.1 ~ 1.0
  Negative Range: -1.0 ~ -0.1
  Colormap: 选一个红蓝双色的

Option → Layout
  View: MediumView（4 视图）

Option → Global
  Background Color: 白色
```

**③ 保存配置**
```
Option → Save Config → 保存到 D:\MRI\result\BrainNet_cfg.mat
```

**④ 关掉 GUI**

#### 之后：批处理出图

```matlab
>> a8_batch_brainnet_export
```

**输出**: `result/fMRI/FC/Figures/`

| 文件 | 说明 |
|------|------|
| `MDD/BD_mean_network.png` | 全脑球棍图 |
| `MDD/BD_mean_connectivity_heatmap.png` | 连接矩阵热图 |
| `brainnet_cfg.mat` | 球棍图配置（边阈值 0.15） |
| `cortex_*.png` | 全脑皮层图 |
| `brainnet_cortex_cfg.mat` | 皮层图配置（T 阈值 2.3） |

**详细解读**: `result/fMRI/FC/Stats/README.md`

---

### Step 10 — a9: 导出统计结果 CSV

**脚本**: `0_code/fMRI/a9_export_stats_results.m`
**操作**: MATLAB Desktop F5（全自动，~10s）

**输入**: `FC_EdgeStats/edge_permutation_stats.csv`
**输出**: `result/fMRI/intermediate/FC_EdgeStats/` 整理后的 CSV 表格

---

## Pipeline 2 — Whole-brain PALM Analysis

### Step 8 — a72a_palm_wholebrain: 全脑 PALM 置换检验

**脚本**: `0_code/fMRI/a72a_palm_wholebrain.m`
**操作**: MATLAB Desktop F5（全自动，~30min/种子）

**输入**: `FC_Analysis/<subj>/zFC_<seed>.nii`（全脑 FC 图）
**输出**: `result/fMRI/intermediate/FC_GroupStats_PALM/<seed>/`

| 输出 | 说明 |
|------|------|
| `MDD_vs_BD_vox_tstat.nii` | 体素级 T 统计图 |
| `MDD_vs_BD_tfce_tstat_fwep.nii` | TFCE-FWE 校正 p 值 |

**方法**: PALM 置换检验 + TFCE + 5000 次置换 + 双尾

---

### Step 9 — a72b_roi_permutation: ReHo/fALFF ROI 置换检验

**脚本**: `0_code/fMRI/a72b_roi_permutation.m`
**操作**: MATLAB Desktop F5（全自动，~30s）

**输入**: `ReHo/<subj>_ReHo_s6.nii`, `fALFF/<subj>_fALFF_s6.nii`
**输出**: `result/fMRI/intermediate/FC_ReHo_fALFF_ROIStats/`

| 输出 | 说明 |
|------|------|
| `ReHo_permutation.mat` / `fALFF_permutation.mat` | 完整结果 |
| `ReHo_roi_stats.csv` / `fALFF_roi_stats.csv` | 22 ROI × T, p_unc, p_FWE, 组均值 |

**方法**: 22 种子 ROI 提取均值 + 逐 ROI t 检验 + 5000 置换 + max-statistic 校正

---

### Step 10 — a72c_brainnet_cortex: BrainNet 皮层图

**脚本**: `0_code/fMRI/a72c_brainnet_cortex.m`
**操作**: MATLAB Desktop F5（全自动，需首次 GUI 调参）

首次需 GUI 调参（皮层图 cfg），步骤同 Pipeline 1 的 GUI 调参，但 Data file 选择 PALM 输出的统计图。

**输出**: `result/fMRI/FC/Figures/`

| 文件 | 说明 |
|------|------|
| `cortex_<seed>_MDDvsBD.png` | 各种子点全脑皮层 T 图 |

---

## 完整操作顺序（无脑版）

```
=== 共通预处理（两条 Pipeline 共享） ===

1. 把 DICOM 放到 data/fMRI/<subj>/ 下
          ↓
2. 打开 a1_batch_fMRI_preprocess.m → F5
          ↓ 等跑完
3. 打开 a2_batch_dartel_normalize.m → F5
          ↓ 等 ~3h
4. 打开 a3_5_batch_reho_falff.m → F5
          ↓ 等 ~5min/被试
5. 打开 a3_batch_fc_analysis.m → F5
          ↓ 等 ~10min
6. 打开 a4_batch_coreg_fc_to_mni.m → F5
          ↓ 等 ~5min
7. 打开 a5_extract_edge_matrix.m → F5
          ↓ ~1min
8. 打开 a6_organize_brainnet_files.m → F5
          ↓ ~10s

=== 选择 Pipeline ===

── Pipeline 1: Seed-based FC Edge Analysis ──

9.  打开 a71_edge_permutation.m → F5（~30s）
          ↓
10. 首次: BrainNet GUI 调参数（球棍图 cfg）
    以后: 打开 a8_batch_brainnet_export.m → F5
          ↓
11. 打开 a9_export_stats_results.m → F5（导出 CSV）

── Pipeline 2: Whole-brain PALM Analysis ──

9.  打开 a72a_palm_wholebrain.m → F5（~30min/种子）
          ↓
10. 打开 a72b_roi_permutation.m → F5（~30s, ReHo/fALFF ROI）
          ↓
11. 首次: BrainNet GUI 调参数（皮层图 cfg）
    以后: 打开 a72c_brainnet_cortex.m → F5

── Pipeline 3: AAL-90 Graph Theory Analysis ──

9.  打开 a73a_graph_theory_aal90.m → F5（~10min，含 ROI 提取 + 图论计算）
          ↓
10. 打开 a73b_visualize_graph_theory.m → F5（~1min，出图）
          ↓
11. 首次: BrainNet GUI 加载 AAL90_sig 文件调参
    以后: a73b 全自动出图（含 BrainNet）
```

**GUI 操作步骤**: 每条 Pipeline 首次需 GUI 调参保存 cfg
**其余全自动**: 无需 GUI

── Pipeline 4: 组 ICA 分析（GIFT）──

9.  打开 a74_ica_analysis.m → F5（~2min，GIFT 组 ICA + FNC 分析）
          ↓
10. 打开 a74b_visualize_ica.m → F5（~30s，出图）

**详细结果解读**:
- `result/fMRI/FC/Stats/README.md` — FC 分析方法 + 图表解读
- `result/fMRI/GraphTheory/Stats/GraphTheory_README.md` — 图论原理 + 各图解读
- `result/fMRI/ICA/Stats/ICA_README.md` — ICA + FNC 方法 + 各图解读
