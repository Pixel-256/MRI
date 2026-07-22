# BrainNet Viewer 手动出图教程

## 数据位置

```
MNI 空间 FC 图（都在 `FC_Analysis_MNI\` 下）：
```
FC_Analysis_MNI\
├── Huang_Ji_P4312926_29631\
│   └── wzFC_DLPFC_L.nii ~ wzFC_Auditory_R.nii  (7 种子点)
├── Qian_Jin_Hao_P4354519_31578\wzFC_*.nii
├── Xiong_Yi_Qi_P4355644_31630\wzFC_*.nii
├── Zhang_Yan_P4314215_29685\wzFC_*.nii
└── Group_Mean\
    └── MDD_mean_wzFC_*.nii                     (MDD 平均)
```

完整路径示例：`<proj_root>/result/fMRI/intermediate/preproc/FC_Analysis_MNI/Huang_Ji_P4312926_29631/wzFC_DLPFC_L.nii`
```

## 出图步骤

### 1. 启动 BrainNet Viewer

在 MATLAB Desktop 命令窗口：

```matlab
addpath(fullfile(project_root, 'toolbox', 'fMRI常用工具包', 'fMRI常用工具包', 'BrainNet'))
addpath(fullfile(project_root, 'toolbox', 'fMRI常用工具包', 'fMRI常用工具包', 'BrainNet', 'Data', 'SurfTemplate'))
BrainNet
```

### 2. 加载文件

弹出窗口后，**File → Load Files**，有四个输入框：

| 输入框 | 操作 |
|--------|------|
| **Surface file** | `Browse` → 选 `BrainMesh_ICBM152.nv`（在 `BrainNet\Data\SurfTemplate\` 下） |
| **Data file (node)** | **留空**（不需要节点文件） |
| **Data file (edge)** | **留空**（不需要边文件） |
| **Data file (volume/mapping)** | `Browse` → 选 FC 图，如 `FC_Analysis_MNI\Huang_Ji_P4312926_29631\wzFC_DLPFC_L.nii` |

→ 点 `OK` 加载

### 3. 设置参数

**Option → Set Parameters**：

| 参数 | 推荐值 |
|------|--------|
| NMin / PMin (阈值) | `0.1` / `0.1`（只显示 `|z|>0.1` 的体素） |
| Color | 选红蓝双色（正=红，负=蓝） |
| ClusterSize | `0`（不过滤） |

颜色方案建议：
- 正相关：红/黄/橙
- 负相关：蓝/青

### 4. 选择视图

**View → Select View**：

| 视图 | 说明 |
|------|------|
| `FullView` | 8 视图（4 侧面 + 4 45°），适合展示全貌 |
| `MediumView` | 4 视图，简洁 |
| `SagittalView` | 矢状位 |
| `AxialView` | 轴向 |
| `CoronalView` | 冠状位 |

### 5. 输出图片

**File → Save as Image** → 选 PNG 格式

### 6. 重复

换下一个 Volume file，重复步骤 2-5。

## 建议出图清单

| # | 文件 | 说明 |
|---|------|------|
| 1 | `Huang_Ji/wzFC_DLPFC_L.nii` | MDD 个体 DLPFC_L |
| 2 | `Huang_Ji/wzFC_DLPFC_R.nii` | MDD 个体 DLPFC_R |
| 3 | `Huang_Ji/wzFC_ACC.nii` | MDD 个体 ACC |
| 4 | `Huang_Ji/wzFC_Thalamus_L.nii` | MDD 个体 Thalamus_L |
| 5 | `Huang_Ji/wzFC_Thalamus_R.nii` | MDD 个体 Thalamus_R |
| 6 | `Huang_Ji/wzFC_Auditory_L.nii` | MDD 个体 Auditory_L |
| 7 | `Huang_Ji/wzFC_Auditory_R.nii` | MDD 个体 Auditory_R |
| 8-14 | `Qian_Jin_Hao/wzFC_*.nii` | 同上，MDD 个体 |
| 15-21 | `Xiong_Yi_Qi/wzFC_*.nii` | 同上，MDD 个体 |
| 22-28 | `Zhang_Yan/wzFC_*.nii` | 同上，BD 个体 |
| 29-35 | `Group_Mean/MDD_mean_wzFC_*.nii` | MDD 组平均（重点） |

## 输出文件组织

建议输出到统一目录：

```
FC_Analysis/FC_Figures_BNV/
  ├── Huang_Ji_DLPFC_L.png
  ├── Huang_Ji_DLPFC_R.png
  ├── ...
  ├── Qian_Jin_Hao_DLPFC_L.png
  ├── ...
  ├── MDD_mean_DLPFC_L.png
  └── MDD_mean_DLPFC_R.png
  ...
```

## 注意事项

1. 先调好一个文件的参数（阈值/色标/视角），后面的保持统一参数以保持一致性
2. 建议所有图用 `MediumView` 统一视角，便于排版
3. 输出选 PNG 格式，300 DPI 以上
4. MDD 组平均图是最重要的——优先出
