# fMRI 处理流程

## 数据

- Ax_BOLD 静息态 fMRI（TR=900ms, 600vol, 66层, 2mm）
- T1 结构像（3D_Sag_T1_BRAVO, 160层, 1mm）

---

## 流程

### Step 1: 预处理

**脚本**: `0_code/fMRI/batch_fMRI_preprocess_v2.m`

```matlab
% MATLAB Desktop 运行
>> batch_fMRI_preprocess_v2
```

处理：
- Slice timing → Realign → Coregister (EPI→T1) → Segment → Normalize → Smooth
- 输出: `result/fMRI_preproc/preprocessed_v2/<subj>/FinalOutput/`

---

### Step 2: DARTEL 归一化

**脚本**: `0_code/fMRI/batch_dartel_normalize.m`

```matlab
>> batch_dartel_normalize
```

创建组模板 → MNI 归一化（需 c1/c2 分割结果 + flowfield）
- 耗时: ~3h（首次创建模板）
- 输出: `FinalOutput/wtemp_4d_dartel.nii`

---

### Step 3: FC 计算

**脚本**: `0_code/fMRI/batch_fc_analysis.m`

```matlab
>> batch_fc_analysis
```

22 种子点全脑功能连接：
- DLPFC_L/R, ACC, sgACC, Thalamus_L/R
- Amygdala_L/R, Insula_L/R, Hippocampus_L/R
- mPFC, OFC_L/R, Precuneus, Auditory_L/R
- Caudate_L/R, PCC, NAcc_L

输出：
| 文件 | 路径 |
|------|------|
| FC 图 (DARTEL) | `FC_Analysis/<subj>/FC_*.nii` |
| ROI 时间序列 | `FC_Analysis/<subj>/ROI_FC_*.txt` |
| Node 文件 | `FC_Analysis/NodeFiles/<subj>_<group>.node` |

---

### Step 4: MNI 配准

**脚本**: `0_code/fMRI/batch_coreg_fc_to_mni.m`

```matlab
>> batch_coreg_fc_to_mni
```

将 DARTEL 空间 FC 图配准到 MNI 空间。
输出: `FC_Analysis_MNI/<subj>/wzFC_*.nii`

---

### Step 5: 连接矩阵

**脚本**: `0_code/fMRI/extract_edge_matrix.m`

```matlab
>> extract_edge_matrix
```

从 ROI 时间序列计算 22×22 种子间连接矩阵（Fisher Z）。
输出: `FC_Analysis/EdgeFiles/*_edge.edge`

---

### Step 6: 整理 BrainNet 文件

**脚本**: `0_code/fMRI/organize_brainnet_files.m`

```matlab
>> organize_brainnet_files
```

将 volume/node/edge 复制到统一目录。
输出: `result/BrainNet_Data/<subj_group>/`

---

### Step 7: 组比较

**脚本**: `0_code/fMRI/run_group_comp.m`

```matlab
>> run_group_comp
```

SPM 双样本 t-test（MDD vs BD），每个种子点独立跑。
输出: `result/FC_GroupStats/<seed>/`

---

### Step 8: BrainNet 出图

**脚本**: `0_code/fMRI/batch_brainnet_export.m`

```matlab
% 首次：先 GUI 调参数保存配置
>> addpath('D:\MRI\toolbox\fMRI常用工具包\fMRI常用工具包\BrainNet')
>> BrainNet
% Load Surface + Node/Edge/Volume
% 调好颜色/阈值 → Option → Save Config → BrainNet_cfg.mat

% 然后批处理
>> batch_brainnet_export
```

三种图：
| 类型 | 输入 | 说明 |
|------|------|------|
| 皮层图 | Surface + Volume | FC 全脑渲染 |
| 球形图 | Surface + Node | 种子点分布 |
| 球棍图 | Surface + Node + Edge | 种子网络 |

输出: `result/BrainNet_Figures/`

---

## 完整执行顺序

```
Step 1 预处理 (batch_fMRI_preprocess_v2)
  → Step 2 DARTEL (batch_dartel_normalize) [首次3h]
  → Step 3 FC (batch_fc_analysis) [~10min]
  → Step 4 MNI (batch_coreg_fc_to_mni) [~5min]
  → Step 5 Edge (extract_edge_matrix) [~1min]
  → Step 6 整理 (organize_brainnet_files) [~10s]
  → Step 7 组比较 (run_group_comp)
  → Step 8 BrainNet (batch_brainnet_export)
```

## 被试分组

| 被试 | 分组 |
|------|:----:|
| Huang_Ji_P4312926_29631 | MDD |
| Qian_Jin_Hao_P4354519_31578 | MDD |
| Xiong_Yi_Qi_P4355644_31630 | BD |
| Zhang_Yan_P4314215_29685 | BD |
