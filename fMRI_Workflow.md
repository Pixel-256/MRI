# fMRI 操作手册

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

## Pipeline 1 — Seed-based FC Edge Analysis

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

**输出**: `result/fMRI/Figures/BrainNet/`

| 文件 | 说明 |
|------|------|
| `MDD_mean_network.png` | MDD 组全脑球棍图 |
| `BD_mean_network.png` | BD 组全脑球棍图 |
| ...以及其他热图 | |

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

**输出**: `result/fMRI/Figures/BrainNet/`

| 文件 | 说明 |
|------|------|
| `MDD_mean_cortex.png` | MDD 组全脑皮层图 |
| `BD_mean_cortex.png` | BD 组全脑皮层图 |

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
```

**GUI 操作步骤**: 两条 Pipeline 的 Step 10 各需首次调参
**其余全自动**: 无需 GUI
