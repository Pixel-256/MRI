# 功能连接 (FC) 分析工具与流程梳理

> 项目：青少年 MDD vs BD 多模态 MRI 研究
> 编制日期：2026-07-13

---

## 一、主流 FC 分析工具对比

### 1.1 工具总览

| 工具 | 类型 | 语言 | 特点 | 推荐度 |
|------|------|------|------|--------|
| **CONN** | SPM 工具箱 | MATLAB | 专业 FC 分析，GUI 友好 | ★★★★★ |
| **DPABI/DPARSF** | SPM 工具箱 | MATLAB | 静息态全流程，国产 | ★★★★★ |
| **SPM12** | 独立软件 | MATLAB | 通用 fMRI 分析 | ★★★★ |
| **FSL** | 独立软件 | Python/Shell | ICA 分析强 | ★★★★ |
| **Nilearn** | Python 库 | Python | 灵活，可编程 | ★★★★ |
| **AFNI** | 独立软件 | Python/C | 命令行强大 | ★★★ |
| **fMRIPrep** | BIDS App | Python | 预处理标准 | ★★★★ |

### 1.2 推荐选择

**对于您的课题，推荐使用 CONN 或 DPABI**：

| 理由 | 说明 |
|------|------|
| ✓ 您已有 SPM12 | CONN 和 DPABI 都基于 SPM |
| ✓ GUI 操作 | 降低学习成本 |
| ✓ 一站式流程 | 预处理 + 去噪 + FC 分析 |
| ✓ 组间比较 | 内置统计分析 |
| ✓ 学术认可度高 | 大量文献使用 |

---

## 二、FC 分析方法分类

### 2.1 按分析尺度

```
┌─────────────────────────────────────────────────────────────┐
│                      FC 分析方法                             │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  体素水平           ROI 水平            网络水平              │
│  (Voxel-wise)      (ROI-wise)         (Network-wise)       │
│                                                             │
│  ├─ 种子点 FC       ├─ ROI-to-ROI      ├─ ICA               │
│  ├─ 局部 FC         ├─ 全脑 FC 矩阵    ├─ 图论分析           │
│  └─ ALFF/ReHo       └─ 网络内/间 FC    └─ 动态 FC           │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

### 2.2 按分析目的

| 方法 | 目的 | 适用场景 |
|------|------|----------|
| **种子点 FC** | 特定 ROI 与全脑的连接 | 验证性研究（推荐） |
| **ROI-to-ROI** | 预定义 ROI 间的连接 | 网络分析 |
| **全脑 FC 矩阵** | 所有 ROI 间的连接 | 探索性研究 |
| **ICA** | 数据驱动的网络分解 | 网络识别 |
| **动态 FC** | 连接的时间变化 | 时间动态 |

---

## 三、种子点 FC 分析流程（推荐）

### 3.1 流程总览

```
预处理后 fMRI 数据
        │
        ▼
[Step 1] 种子点定义
        │
        ├──→ MRS 体素位置（您的数据）
        ├──→ AAL 图谱
        └──→ 文献坐标
        │
        ▼
[Step 2] 时间序列提取
        │
        ├──→ 计算种子点内平均时间序列
        └──→ 去除协变量（可选）
        │
        ▼
[Step 3] 相关分析
        │
        ├──→ Pearson 相关
        ├──→ Fisher Z 变换
        └──→ 生成 FC 图
        │
        ▼
[Step 4] 组间分析
        │
        ├──→ 单样本 t 检验（组内 FC 图）
        ├──→ 双样本 t 检验（MDD vs BD）
        └──→ 多重比较校正
        │
        ▼
[Step 5] 结果可视化
        │
        ├──→ 脑图叠加
        └──→ 统计表格
```

### 3.2 详细步骤

#### Step 1：种子点定义

**方法 A：使用 MRS 体素位置（推荐）**

```matlab
% 从 MRS 结果获取种子点坐标
% 听觉皮层 MRS 体素中心坐标（MNI）
seed_coords = {
    'L_Auditory', [-50, -20, 10];   % 左听觉皮层
    'R_Auditory', [50, -20, 10];    % 右听觉皮层
    'L_dlPFC',    [-42, 34, 30];    % 左 dlPFC
    'R_dlPFC',    [42, 34, 30];     % 右 dlPFC
    'L_Thalamus', [-10, -15, 10];   % 左丘脑
    'R_Thalamus', [10, -15, 10];    % 右丘脑
};

% 创建球形 ROI（半径 6mm）
radius = 6;  % mm
```

**方法 B：使用 AAL 图谱**

```matlab
% AAL 图谱区域编号
% 41: 左听觉皮层 (Heschl gyrus)
% 42: 右听觉皮层
% 75: 左 dlPFC (Superior frontal gyrus, dorsolateral)
% 76: 右 dlPFC

aal_atlas = 'D:\MRI\toolbox\AAL.nii';
```

**方法 C：使用文献坐标**

```matlab
% 从文献中获取的 MNI 坐标
% 例：听觉皮层 (Talairach: -45, -21, 11)
mni_coord = [-45, -21, 11];
```

#### Step 2：时间序列提取

```matlab
% 提取种子点平均时间序列
% 方法 1：SPM marsbar
roi = maroi('sphere', [x, y, z], radius);
Y = get_marsy(roi, images, 'mean');

% 方法 2：fslmeants（FSL 命令）
% fslmeants -i bold.nii -m seed_mask.nii -o time_series.txt

% 方法 3：Python nilearn
from nilearn.maskers import NiftiMasker
masker = NiftiMasker(mask_img=seed_mask)
time_series = masker.fit_transform(bold_img)
mean_ts = time_series.mean(axis=1)
```

#### Step 3：去噪（可选但推荐）

```matlab
% 去除协变量
confounds = [
    motion_params,        % 6 个头动参数 + 6 个导数
    wm_signal,            % 白质信号
    csf_signal,           % 脑脊液信号
    global_signal         % 全脑信号（可选）
];

% 回归去除协变量
filtered_ts = spm_filter('hp', raw_ts, [0.01, 0.1]);  % 带通滤波
cleaned_ts = regress_out(filtered_ts, confounds);
```

#### Step 4：相关分析

```matlab
% 计算 Pearson 相关
r_map = zeros(dim);
for i = 1:n_voxels
    r_map(i) = corr(seed_ts, voxel_ts(:, i));
end

% Fisher Z 变换
z_map = 0.5 * log((1 + r_map) ./ (1 - r_map));
```

#### Step 5：组间分析

```matlab
% 单样本 t 检验（组内 FC 图）
[~, ~, ~, stats] = ttest(z_maps);

% 双样本 t 检验（MDD vs BD）
[~, ~, ~, stats] = ttest2(z_maps_MDD, z_maps_BD);

% 多重比较校正
% 方法 1：FDR
[p_fdr] = mafdr(p_values, 'BHFDR', true);

% 方法 2：簇校正
% SPM12: spm_clusters
```

---

## 四、CONN 工具箱流程

### 4.1 安装和启动

```matlab
% 安装 CONN
% 1. 下载：https://www.nitrc.org/projects/conn
% 2. 解压到 SPM 工具箱目录
% 3. 启动：
conn
```

### 4.2 分析流程

```
CONN GUI
    │
    ├──→ [Setup] 数据导入
    │       ├──→ 结构像 (T1)
    │       ├──→ 功能像 (fMRI)
    │       └──→ ROI 定义
    │
    ├──→ [Preprocessing] 预处理
    │       ├──→ 标准化
    │       └──→ 平滑
    │
    ├──→ [Denoising] 去噪
    │       ├──→ 头动回归
    │       ├──→ CompCor
    │       └──→ 带通滤波
    │
    ├──→ [Analysis] 分析
    │       ├──→ 种子点 FC
    │       ├──→ ROI-to-ROI
    │       └──→ 全脑 FC
    │
    └──→ [Results] 结果
            ├──→ 组内分析
            ├──→ 组间比较
            └──→ 可视化
```

### 4.3 CONN 批处理脚本示例

```matlab
% CONN 批处理脚本
conn_batch;

% 设置项目
conn_project.filename = 'MRS_FC_project.mat';

% 设置被试
conn_batch.setup.nsubjects = 20;
conn_batch.setup.functional = {
    'D:\MRI\result\06_fMRI预处理\preprocessed\subj1\wra*.nii'
    % ... 其他被试
};
conn_batch.setup.structural = {
    'D:\MRI\result\06_fMRI预处理\preprocessed\subj1\*T1*.nii'
    % ... 其他被试
};

% 设置 ROI
conn_batch.setup.rois.names = {'L_Auditory', 'R_Auditory', 'L_dlPFC', 'R_dlPFC', 'L_Thalamus', 'R_Thalamus'};
conn_batch.setup.rois.files = {
    'D:\MRI\result\07_多模态整合\ROIs\L_Auditory.nii'
    % ... 其他 ROI
};

% 去噪设置
conn_batch.denoising.filter = [0.01, 0.1];  % 带通滤波
conn_batch.denoising.confounds.names = {'Motion', 'WhiteMatter', 'CSF'};

% 分析设置
conn_batch.analysis.type = 'seed-to-voxel';
conn_batch.analysis.measure = 'corr';  % Pearson 相关

% 运行
conn(conn_batch);
```

---

## 五、DPABI/DPARSF 流程

### 5.1 安装和启动

```matlab
% 安装 DPABI
% 1. 下载：https://rfmri.org/DPABI
% 2. 解压并添加到 MATLAB 路径
% 3. 启动：
DPABI
```

### 5.2 分析流程

```
DPABI GUI
    │
    ├──→ [DPARSF] 预处理
    │       ├──→ 去除前 N 个时间点
    │       ├──→ 层校正
    │       ├──→ 头动校正
    │       ├──→ 配准
    │       ├──→ 标准化
    │       └──→ 平滑
    │
    ├──→ [ReHo] 局部一致性
    ├──→ [ALFF/fALFF] 低频振幅
    ├──→ [VMHC] 镜像同源连接
    ├──→ [FC] 功能连接
    │       ├──→ 种子点 FC
    │       └──→ 全脑 FC
    │
    └──→ [Stat] 统计分析
            ├──→ 单样本 t 检验
            ├──→ 双样本 t 检验
            └──→ 相关分析
```

### 5.3 DPARSF 批处理设置

```matlab
% DPARSF 批处理设置
JobID = 'MRS_FC_analysis';

% 被试列表
DirFunSet = {
    'D:\MRI\result\06_fMRI预处理\NIfTI\subj1\005_Ax_BOLD'
    % ... 其他被试
};

% 预处理参数
RestSubjectID = {'subj1', 'subj2', ...};
FunImgFolders = {'Filtered_4D.nii'};  % 预处理后文件

% FC 分析参数
ROIDef = {
    'D:\MRI\result\07_多模态整合\ROIs\L_Auditory.nii'
    % ... 其他 ROI
};

% 运行
DPARSF_run(JobID);
```

---

## 六、Python Nilearn 流程

### 6.1 安装

```bash
pip install nilearn nibabel numpy scipy matplotlib
```

### 6.2 种子点 FC 分析代码

```python
"""
seed_fc_analysis.py
使用 Nilearn 进行种子点 FC 分析
"""
import numpy as np
import nibabel as nib
from nilearn import image, masking, plotting
from nilearn.maskers import NiftiMasker
from scipy import stats
import matplotlib.pyplot as plt

# 种子点定义
seeds = {
    'L_Auditory': (-50, -20, 10),
    'R_Auditory': (50, -20, 10),
    'L_dlPFC': (-42, 34, 30),
    'R_dlPFC': (42, 34, 30),
    'L_Thalamus': (-10, -15, 10),
    'R_Thalamus': (10, -15, 10),
}

# 创建球形 ROI
from nilearn.image import new_img_like
def create_sphere_roi(center, radius, ref_img):
    """创建球形 ROI"""
    coords = np.array(center)
    # 这里需要实现球形 ROI 创建逻辑
    # 或使用 nilearn 的 surface 工具
    pass

# 提取时间序列
def extract_timeseries(bold_img, mask_img):
    """提取时间序列"""
    masker = NiftiMasker(mask_img=mask_img, standardize=True)
    time_series = masker.fit_transform(bold_img)
    return time_series.mean(axis=1)  # 返回平均时间序列

# 计算 FC
def compute_fc(seed_ts, brain_ts):
    """计算 Pearson 相关"""
    r = np.corrcoef(seed_ts, brain_ts)[0, 1]
    return r

# Fisher Z 变换
def fisher_z(r):
    """Fisher Z 变换"""
    return 0.5 * np.log((1 + r) / (1 - r))

# 主分析流程
def main():
    # 加载数据
    bold_img = nib.load('preprocessed_bold.nii')
    t1_img = nib.load('T1.nii')

    # 对每个种子点计算 FC
    for seed_name, seed_coord in seeds.items():
        print(f"处理 {seed_name}...")

        # 创建种子点 mask
        seed_mask = create_sphere_roi(seed_coord, 6, bold_img)

        # 提取种子点时间序列
        seed_ts = extract_timeseries(bold_img, seed_mask)

        # 计算全脑 FC
        fc_map = np.zeros(bold_img.shape[:3])
        for i, j, k in np.ndindex(bold_img.shape[:3]):
            voxel_ts = bold_img.get_fdata()[i, j, k, :]
            if np.std(voxel_ts) > 0:
                fc_map[i, j, k] = compute_fc(seed_ts, voxel_ts)

        # Fisher Z 变换
        z_map = fisher_z(fc_map)

        # 保存结果
        result_img = nib.Nifti1Image(z_map, bold_img.affine)
        nib.save(result_img, f'FC_{seed_name}.nii')

if __name__ == '__main__':
    main()
```

### 6.3 组间比较代码

```python
"""
group_comparison.py
MDD vs BD 组间 FC 比较
"""
import numpy as np
from scipy import stats
from statsmodels.stats.multitest import multipletests

def group_comparison(fc_maps_MDD, fc_maps_BD):
    """双样本 t 检验"""
    t_stats, p_values = stats.ttest_ind(fc_maps_MDD, fc_maps_BD, axis=0)

    # FDR 校正
    _, p_fdr, _, _ = multipletests(p_values.flatten(), method='fdr_bh')
    p_fdr = p_fdr.reshape(p_values.shape)

    # 效应量 (Cohen's d)
    n1, n2 = len(fc_maps_MDD), len(fc_maps_BD)
    pooled_std = np.sqrt(((n1-1)*np.std(fc_maps_MDD, axis=0)**2 +
                          (n2-1)*np.std(fc_maps_BD, axis=0)**2) / (n1+n2-2))
    cohens_d = (np.mean(fc_maps_MDD, axis=0) - np.mean(fc_maps_BD, axis=0)) / pooled_std

    return {
        't_stats': t_stats,
        'p_values': p_values,
        'p_fdr': p_fdr,
        'cohens_d': cohens_d
    }
```

---

## 七、分析方法选择建议

### 7.1 对于您的课题

| 分析 | 方法 | 工具 | 原因 |
|------|------|------|------|
| **种子点 FC** | Pearson 相关 | CONN/DPABI | 验证性研究，假设明确 |
| **ROI-to-ROI** | 部分相关 | CONN | 探索 MRS 脑区间连接 |
| **组间比较** | 双样本 t 检验 | SPM/Python | MDD vs BD 差异 |
| **相关分析** | Pearson/Spearman | Python | GABA vs FC |

### 7.2 推荐分析组合

**核心分析（必须）**：
1. 以听觉皮层为种子点的 FC 分析
2. MDD vs BD 组间比较
3. GABA 与 FC 的相关分析

**扩展分析（加分）**：
4. 丘脑种子点 FC 分析
5. dlPFC 种子点 FC 分析
6. ROI-to-ROI 连接矩阵
7. 中介分析（GABA → FC → ASSR）

---

## 八、参考文献

1. Fox et al. (2005) The human brain is intrinsically organized into dynamic, anticorrelated functional networks. PNAS.
2. Power et al. (2012) Spurious but systematic correlations in functional connectivity MRI networks arise from subject motion. NeuroImage.
3. Whitfield-Gabrieli & Nieto-Castanon (2012) CONN: a functional connectivity toolbox for correlated and anticorrelated brain networks. Brain Connectivity.
4. Yan & Zang (2010) DPARSF: A MATLAB toolbox for "pipeline" data analysis of resting-state fMRI. Frontiers in Systems Neuroscience.
5. Nord et al. (2017) Impact of motion censoring on functional connectivity measures. NeuroImage.

---

*文档完成日期：2026-07-13*
