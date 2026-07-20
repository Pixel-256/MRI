# 静息态 BOLD fMRI 预处理流程报告

> 项目：青少年 MDD vs BD 多模态 MRI 研究
> 编制日期：2026-07-11
> 工具平台：SPM12 (MATLAB) 为主，Python 辅助

---

## 一、数据概况

### 1.1 被试信息

共 12 名被试，包含英文编号（5人）和中文编号（7人）两组：

| 编号 | 姓名 | 组别 |
|------|------|------|
| P4304019_29211 | Cheng Qin Ting | MDD/BD |
| P4353262_31518 | Jiang Ming Hao | MDD/BD |
| P4354519_31578 | Qian Jin Hao | MDD/BD |
| P4355644_31630 | Xiong Yi Qi | MDD/BD |
| P4339581_30907 | Yu Miao Miao | MDD/BD |
| 余淼淼 | 余淼淼 | MDD/BD |
| 徐默涵 | 徐默涵 | MDD/BD |
| 李诗颖 | 李诗颖 | MDD/BD |
| 段晓雅 | 段晓雅 | MDD/BD |
| 章琰 | 章琰 | MDD/BD |
| 黄吉 | 黄吉 | MDD/BD |
| 黄章凯 | 黄章凯 | MDD/BD |

### 1.2 扫描序列

| 序列名称 | 类型 | 参数 | 说明 |
|----------|------|------|------|
| Ax_BOLD | 静息态 BOLD | TR=900ms, 600vol, 66层, 2mm等体素 | **主要分析数据** |
| BOLD_AP / BOLD_PA | 反相位编码 | 与Ax_BOLD相同 | 畸变校正（Topup） |
| 3D_Sag_T1_BRAVO | T1结构像 | 160层, 1mm | 空间配准与分割 |
| OAx_NODDI | 多壳弥散 | b=0/1000/2000/3000 | 白质分析（本流程不涉及）|
| eASL_7delays | ASL | 7延迟 | 脑血流（本流程不涉及）|

### 1.3 扫描参数详情（基于 paulo系列解读.docx）

**静息态 BOLD 序列参数**：
- **TR**: 900 ms
- **层厚**: 2.00 mm
- **HyperBand (多波束加速因子)**: 6
- **实际采集层数**: 66层（HyperBand后）
- **总时间点**: 600 volumes

**T1 结构像参数 (IR-FSPGR)**：
- **Flip Angle**: 11°
- **TE**: Min Full
- **TI (反转时间)**: 400 ms
- **层厚**: 1.00 mm

**畸变校正 (Topup)**：
- **TR**: 8000 ms
- **层厚**: 2.00 mm
- **用于**: 静息态 fMRI 图像畸变校正

**注意**: 
- HyperBand 因子 = 6 意味着同时激发6个层面
- 需要确认实际的层采集顺序（可能与标准交替采集不同）

### 1.4 两个静息态序列的处理

**问题**：扫描协议中包含两个静息态序列 (rs fMRI1 & rs fMRI2)

**处理策略**：
1. **方案A（推荐）**：分别处理两个序列，比较结果一致性
2. **方案B**：合并两个序列（需要确保参数一致）
3. **方案C**：只使用第一个序列（如果质量更好）

**注意事项**：
- 两个序列的扫描参数应该相同（TR=900ms, 2mm）
- 需要检查两个序列的头动情况
- 如果头动差异大，选择头动较小的序列

### 1.3 数据格式

- **格式A**（英文编号被试）：直接文件夹结构，序列名称为子目录，内含编号 `.dcm` 文件
  - 例：`Cheng_Qin_Ting_P4304019_29211/005_Ax_BOLD/00001.dcm`
  - Ax_BOLD：约 39,600 个 DICOM 文件（600vol × 66层）
  - BOLD_AP/PA：约 462 个文件

- **格式B**（部分中文编号被试）：DICOMDIR 光盘结构（PA0/ST0/SE*/IM*）
  - 例：`李诗颖/DICOM/PA0/...`

---

## 二、预处理流程设计

### 2.1 流程总览

```
原始 DICOM 数据
    │
    ▼
[Step 1] DICOM → NIfTI 转换 (dcm2nii) ✅ 已完成
    │
    ▼
[Step 2] 去除前 n 个时间点 (Remove Initial Volumes)
    │
    ▼
[Step 3] 时间层校正 (Slice Timing Correction)
    │
    ▼
[Step 4] 头动校正 (Realignment)
    │
    ▼
[Step 5] 畸变校正 (Topup) [使用 FSL]
    │
    ▼
[Step 6] 配准到 T1 (Coregistration)
    │
    ▼
[Step 7] 分割 (Segmentation)
    │
    ▼
[Step 8] 标准化 (Normalization)
    │
    ▼
[Step 9] 生成不同分析流数据
    │
    ├──→ ALFF/fALFF: 不滤波，轻微平滑
    ├──→ ReHo: 滤波(0.01-0.08Hz)，不平滑
    └──→ FC: 滤波(0.01-0.08Hz)，平滑(6mm)，去协变量
```

### 2.2 各步骤详解

#### Step 1: DICOM → NIfTI 转换

**工具**：dcm2niix（命令行工具）

**目的**：将 DICOM 格式转换为 NIfTI 格式，便于后续处理

**命令示例**：
```bash
dcm2niix -o output_dir -f "%p_%t_%s" input_dir
```

**注意事项**：
- 格式A数据：直接对序列子目录运行
- 格式B数据：需先找到正确的 SE 目录（DICOMDIR结构）
- 检查输出的 `.nii` 和 `.json` 文件是否完整
- JSON文件包含TR、TE等关键参数

#### Step 2: 去除前 n 个时间点

**工具**：SPM12 / FSL

**目的**：去除扫描开始时的不稳定信号（T1平衡效应）

**推荐参数**：
- 去除前 **5-10 个时间点**（约5-10秒）
- 本数据 TR=900ms，建议去除 **5个时间点**（4.5秒）
- 剩余 595 个时间点用于分析

**MATLAB 代码思路**：
```matlab
% 使用 spm_select 选择 NIfTI 文件
% 使用 spm_imcalc 裁剪前 n 个时间点
```

#### Step 3: 时间层校正 (Slice Timing Correction)

**工具**：SPM12

**目的**：校正同一 TR 内不同层面采集时间的差异

**参数设置**：
```
Num Slices: 66          # 轴位66层（HyperBand加速后）
TR: 0.9                 # 900ms
TA: 0.9 - 0.9/66        # 约0.886s
Slice Order: [需确认]    # HyperBand模式下需要特殊处理
Ref Slice: 33           # 中间层作为参考
```

**⚠️ HyperBand 特殊注意事项**：
- 本数据使用 **HyperBand (多波束加速)** 因子 = 6
- 这意味着同时激发 6 个层面，层采集顺序与标准交替采集不同
- **必须从 DICOM 头信息确认实际层采集顺序**
- 如果层序错误，会导致严重的预处理伪影

**如何确认层采集顺序**：
```matlab
% 从 DICOM 文件读取层信息
dcm_file = spm_select('FPList', dicom_dir, '^.*\.dcm$');
info = dicominfo(dcm_file(1,:));
slice_timing = info.Private_0019_1029;  % GE 扫描仪的层时间信息
```

**注意事项**：
- 需确认实际扫描的层采集顺序（从 DICOM 头信息或扫描协议获取）
- 如果 TR 很短（<1000ms），层校正的影响相对较小

#### Step 4: 头动校正 (Realignment)

**工具**：SPM12

**目的**：校正被试在扫描过程中的头部运动

**参数设置**：
```
Quality: 0.9           # 质量参数
Separation: [2 2]      # 体素间距
Num Passes: 1          # 迭代次数
```

**输出**：
- 校正后的 4D NIfTI 数据
- 头动参数文件（6个参数：3个平移 + 3个旋转）
- **关键质控指标**：
  - 平移 > 3mm 或旋转 > 3° 需标记
  - 本研究 2mm 等体素，建议阈值 **2mm**
  - FD (Framewise Displacement) > 0.5mm 的时间点需剔除

**MATLAB 代码思路**：
```matlab
matlabbatch{1}.spm.spatial.realign.estwrite.data = {cell_of_nifti_files};
matlabbatch{1}.spm.spatial.realign.estwrite.roptions.which = [2 1];
```

#### Step 5: 畸变校正 (Distortion Correction)

**工具**：FSL Topup

**目的**：校正 EPI 序列的几何畸变

**数据要求**：
- 需要 **BOLD_AP** 和 **BOLD_PA**（反相位编码方向）
- 与 Ax_BOLD 相同的 TR 和层数
- 本数据已有专门的 Topup 序列

**FSL Topup 流程**：
```bash
# 1. 将 DICOM 转换为 NIfTI（如果尚未转换）
dcm2niix -o topup_ap BOLD_AP/
dcm2niix -o topup_pa BOLD_PA/

# 2. 合并 AP 和 PA 数据
fslmerge -t merged_bold topup_ap.nii topup_pa.nii

# 3. 创建 acq_params.txt
# 需要从 DICOM 头信息确认相位编码方向和读出时间
echo "0 -1 0 0.05" > acq_params.txt  # AP 方向
echo "0  1 0 0.05" >> acq_params.txt  # PA 方向

# 4. 运行 Topup
topup --imain=merged_bold --datain=acq_params.txt --out=my_topup

# 5. 应用校正到静息态数据
applytopup --imain=bold.nii --inindex=1 --topup=my_topup --out=bold_topup.nii
```

**acq_params.txt 参数说明**：
```
0 -1 0 0.05    # AP 方向 (x=0, y=-1, z=0, readout_time=0.05s)
0  1 0 0.05    # PA 方向 (x=0, y=1, z=0, readout_time=0.05s)
```

**⚠️ 重要**：
- readout_time 需要从 DICOM 头信息计算：`readout_time = (读出矩阵 × 像素大小) / 带宽`
- 如果参数不正确，畸变校正效果会很差
- 建议使用 FSL 的 `dicom_hdr` 命令查看 DICOM 头信息

#### Step 6: 配准与标准化

**工具**：SPM12

**目的**：将功能图像配准到结构图像，并标准化到 MNI 空间

**6.1 配准到 T1 结构像 (Coregistration)**：
```
Reference Image: 3D_Sag_T1_BRAVO (T1)
Source Image: 平均功能图像 (Mean EPI)
```

**6.2 分割 (Segmentation)**：
```
Tissue Classes: 
  - Grey Matter (GM)
  - White Matter (WM) 
  - CSF
Output: Forward/Inverse Deformation Fields
```

**6.3 归一化到 MNI 空间 (Normalization)**：
```
Template: MNI152_T1_2mm.nii
Bounding Box: [-78 -112 -70; 78 76 85]
Voxel Size: [2 2 2] mm
```

**MATLAB 代码思路**：
```matlab
% 配准
matlabbatch{1}.spm.spatial.coreg.estwrite.ref = {t1_file};
matlabbatch{1}.spm.spatial.coreg.estwrite.source = {mean_epi};

% 分割
matlabbatch{2}.spm.spatial.preproc.channel.vols = {t1_file};
matlabbatch{2}.spm.spatial.preproc.tissue(1).tpm = {[...,'grey matter']};

% 归一化
matlabbatch{3}.spm.spatial.norm.write.subj.def = {deformation_field};
matlabbatch{3}.spm.spatial.norm.write.resample = {epi_files};
```

#### Step 7: 空间平滑

**工具**：SPM12

**目的**：提高信噪比，补偿个体间解剖差异

**参数设置**：
```
FWHM: [6 6 6] mm      # 6mm 半高全宽
数据体素: 2mm
平滑核 = 3 × 体素 = 6mm
```

**注意事项**：
- 平滑核通常为体素大小的 **2-3 倍**
- 对于 2mm 体素，6mm 平滑核 = 3倍体素
- 后续分析方法不同，平滑要求也不同：
  - ALFF/fALFF：可不平滑或轻微平滑
  - ReHo：不建议平滑（会降低局部一致性）
  - FC：推荐 6-8mm 平滑

#### Step 8: 质量控制

**8.1 头动检查**：
```python
# 读取头动参数文件
# 检查：平移 < 2mm，旋转 < 2°
# 计算 FD (Framewise Displacement)
# FD > 0.5mm 的时间点比例 > 20% 需排除
```

**8.2 信号质量检查**：
```python
# 计算全脑 SNR
# 检查时间序列是否有明显漂移
# 检查是否存在 ghosting artifact
```

**8.3 被试排除标准**：
- 头动：最大平移 > 3mm 或最大旋转 > 3°
- FD：平均 FD > 0.2mm
- 信号：SNR < 50（经验值）
- 结构像：T1 质量差（李诗颖、段晓雅 T1 不完整）

---

## 三、后续功能分析

### 3.1 局部功能活动分析

#### fALFF (fractional Amplitude of Low Frequency Fluctuation)

**原理**：直接分析 BOLD 信号低频振荡的振幅，不进行滤波处理

**参数**：
- 频段：0.01-0.08 Hz（低频）
- 全频段：0-0.25 Hz
- 输出：fALFF 值 = 低频振幅 / 全频段振幅

**特点**：
- 利用所有频域信息
- 侧重脑局部功能活动分析
- 对生理噪声（呼吸、心跳）更稳健

#### ReHo (Regional Homogeneity)

**原理**：计算每个体素与其邻近 26 个体素时间序列的同步性（Kendall's W）

**参数**：
- 邻域：26 个体素（面邻接）
- 数据：滤波后、未平滑
- 输出：ReHo 值 = Kendall's W

**特点**：
- 对局部结构和血流动力学差异不敏感
- 数据不能进行平滑处理
- 完全针对脑局部功能活动分析

### 3.2 功能连接分析

#### FC (Functional Connectivity)

**原理**：基于 ROI 或全脑的 Pearson 相关分析

**流程**：
1. 确定 ROI（基于脑图谱，如 AAL-116）
2. 提取 ROI 内平均时间序列
3. 计算 ROI 间 Pearson 相关系数
4. Fisher's r-to-z 变换

**分析类型**：
- **种子点 FC**：选择特定 ROI，计算与全脑的相关
- **全脑 FC 矩阵**：AAL-116 图谱，116×116 连接矩阵
- **网络 FC**：默认模式网络 (DMN)、执行控制网络等

### 3.3 脑网络分析

#### ICA (Independent Component Analysis)

**原理**：数据驱动的脑网络分解方法

**工具**：FSL MELODIC / GIFT

**应用**：
- 识别静息态网络（DMN、SMN、DAN 等）
- 比较组间网络差异
- 去除非神经信号伪影

---

## 四、针对本课题的特别考虑

### 4.1 青少年被试特点

- **头动控制**：青少年被试头动可能较大，需更严格的头动阈值
- **T1 质量**：李诗颖、段晓雅 T1 结构像不完整（34/38层 vs 应160层），影响配准
- **发育因素**：青少年脑发育尚未完成，标准化需考虑年龄特异性模板

### 4.2 MDD vs BD 比较

**重点关注脑区**（基于文献）：
- **前额叶皮层**：executive function, emotion regulation
- **前扣带回 (ACC)**：conflict monitoring, error detection
- **杏仁核**：emotion processing
- **海马**：memory, stress response
- **丘脑**：sensory gating（与 MRS GABA 相关）

**推荐分析策略**：
1. **全脑探索**：ALFF/fALFF, ReHo  voxel-wise 比较
2. **ROI 分析**：基于文献的感兴趣区
3. **FC 分析**：DMN, CEN, SN 三网络连接
4. **多模态整合**：MRS GABA 与 FC 的相关分析

### 4.3 与 MRS 数据整合

**整合思路**：
- MRS 脑区（dlPFC, Auditory, Thalamus）作为 FC 分析的种子点
- 比较 MDD vs BD 在这些脑区的 FC 模式差异
- 分析 GABA 水平与 FC 强度的相关性

---

## 五、工具选择与实现

### 5.1 推荐工具链

| 步骤 | 工具 | 语言 | 备注 |
|------|------|------|------|
| DICOM→NIfTI | dcm2niix | 命令行 | 最佳兼容性 |
| 时间层校正 | SPM12 | MATLAB | 主要工具 |
| 头动校正 | SPM12 | MATLAB | 主要工具 |
| 畸变校正 | FSL Topup | 命令行 | 需反相位编码数据 |
| 配准 | SPM12 | MATLAB | 主要工具 |
| 分割 | SPM12 | MATLAB | 主要工具 |
| 归一化 | SPM12 | MATLAB | 主要工具 |
| 平滑 | SPM12 | MATLAB | 主要工具 |
| 质量控制 | Python | Python | matplotlib, nibabel |
| ALFF/fALFF | DPARSF/DPABI | MATLAB | 自动化流程 |
| ReHo | DPARSF/DPABI | MATLAB | 自动化流程 |
| FC 分析 | CONN | MATLAB | 功能连接工具箱 |

### 5.2 两种实现路径

#### 路径 A：SPM12 手动流程（推荐学习）

**优点**：每步可控，便于理解原理
**缺点**：步骤多，耗时

```matlab
% 批处理脚本框架
% Step 1: 层校正
matlabbatch{1}.spm.temporal.st.scans = {...};

% Step 2: 头动校正
matlabbatch{2}.spm.spatial.realign.estwrite.data = ...

% Step 3: 配准
matlabbatch{3}.spm.spatial.coreg.estwrite.ref = ...

% Step 4: 分割
matlabbatch{4}.spm.spatial.preproc.channel.vols = ...

% Step 5: 归一化
matlabbatch{5}.spm.spatial.norm.write.subj.def = ...

% Step 6: 平滑
matlabbatch{6}.spm.spatial.smooth.data = ...
```

#### 路径 B：DPARSF/DPABI 自动化流程（推荐分析）

**优点**：一键完成，内置质量控制
**缺点**：黑箱操作，灵活性较低

**DPARSF 支持的分析**：
- ALFF/fALFF
- ReHo
- FC
- VMHC (Voxel-Mirrored Homotopic Connectivity)
- ReHo + ALFF 组合分析

### 5.3 Python 辅助脚本

**用途**：
- 数据组织与文件管理
- 质量控制可视化
- 统计分析与结果展示

**推荐库**：
```python
# 数据读取
import nibabel as nib
import nilearn

# 质量控制
from nilearn import plotting, image
import matplotlib.pyplot as plt

# 统计分析
from scipy import stats
import pandas as pd
```

---

## 六、批处理脚本框架

### 6.1 MATLAB 批处理主脚本

```matlab
%% fMRI 预处理批处理脚本
% 项目：MDD vs BD 青少年静息态 fMRI 研究
% 日期：2026-07-11

%% 参数设置
base_dir = 'D:\MRI\data\fMRI';
output_dir = 'D:\MRI\result\06_fMRI预处理\processed';
n_removed = 5;           % 去除前5个时间点
slice_order = 'interleaved';
num_slices = 66;
TR = 0.9;
smooth_fwhm = [6 6 6];  % 6mm 平滑核

%% 被试列表
subjects = {
    'Cheng_Qin_Ting_P4304019_29211'
    'Jiang_Ming_Hao_P4353262_31518'
    'Qian_Jin_Hao_P4354519_31578'
    'Xiong_Yi_Qi_P4355644_31630'
    'Yu_Miao_Miao_P4339581_30907'
    '余淼淼weiwanc'
    '徐默涵'
    '李诗颖'
    '段晓雅'
    '章琰'
    '黄吉'
    '黄章凯'
};

%% 批处理循环
for s = 1:length(subjects)
    subj_id = subjects{s};
    fprintf('Processing subject %d/%d: %s\n', s, length(subjects), subj_id);
    
    % 构建路径
    subj_dir = fullfile(base_dir, subj_id);
    
    % 检查数据完整性
    % [需要检查: Ax_BOLD, 3D_Sag_T1_BRAVO]
    
    % Step 1: DICOM to NIfTI (dcm2niix)
    % [调用 dcm2niix]
    
    % Step 2: 去除前 n 个时间点
    % [使用 spm_imcalc]
    
    % Step 3: 时间层校正
    % [SPM12 Slice Timing]
    
    % Step 4: 头动校正
    % [SPM12 Realignment]
    
    % Step 5: 配准 + 分割 + 归一化
    % [SPM12 Coregister + Segment + Normalize]
    
    % Step 6: 平滑
    % [SPM12 Smooth]
    
    % 保存头动参数用于质控
    % [copy realignment parameters]
    
    fprintf('Subject %s completed.\n', subj_id);
end
```

### 6.2 质量控制脚本框架

```python
"""
fMRI 质量控制脚本
检查头动、信号质量、数据完整性
"""
import os
import numpy as np
import nibabel as nib
import matplotlib.pyplot as plt
import pandas as pd

def check_motion(realignment_file, threshold_mm=2, threshold_deg=2):
    """检查头动参数"""
    motion = np.loadtxt(realignment_file)
    max_translation = np.max(np.abs(motion[:, :3]))
    max_rotation = np.max(np.abs(motion[:, 3:6]))
    
    return {
        'max_translation': max_translation,
        'max_rotation': max_rotation,
        'pass': max_translation < threshold_mm and max_rotation < threshold_deg
    }

def calculate_fd(realignment_file):
    """计算 Framewise Displacement"""
    motion = np.loadtxt(realignment_file)
    # FD 计算公式
    fd = np.sum(np.abs(np.diff(motion, axis=0)), axis=1)
    return {
        'mean_fd': np.mean(fd),
        'max_fd': np.max(fd),
        'fd_above_05_ratio': np.mean(fd > 0.5)
    }

def check_signal_quality(nii_file):
    """检查信号质量"""
    img = nib.load(nii_file)
    data = img.get_fdata()
    snr = np.mean(data) / np.std(data)
    return {'snr': snr, 'pass': snr > 50}

def main():
    """主函数"""
    # 遍历所有被试
    # 检查头动
    # 检查信号
    # 生成 QC 报告
    pass

if __name__ == '__main__':
    main()
```

---

## 七、注意事项

### 7.1 数据格式处理

1. **格式A（英文编号）**：
   - 直接使用序列子目录
   - DICOM 文件按编号命名（00001.dcm, 00002.dcm, ...）

2. **格式B（DICOMDIR）**：
   - 需要先解析 DICOMDIR 找到正确的 SE 目录
   - 或使用 dcm2niix 的 DICOMDIR 模式

3. **T1 结构像缺失/不完整**：
   - 李诗颖、段晓雅 T1 不完整
   - 可能需要使用模板进行配准（降级处理）

### 7.2 参数确认（必须在预处理前完成）

**⚠️ 关键参数**：

1. **层采集顺序**：
   - 由于使用 HyperBand (因子=6)，层序与标准采集不同
   - 必须从 DICOM 头信息确认
   - 命令：`spm_select` → `dicominfo` → 读取 `Private_0019_1029`

2. **相位编码方向**：
   - BOLD_AP 和 BOLD_PA 的具体含义
   - 影响畸变校正的参数设置
   - 需要确认是 AP-PA 还是 PA-AP

3. **畸变校正参数**：
   - readout_time = (读出矩阵 × 像素大小) / 带宽
   - 需要从 DICOM 头信息计算

4. **两个静息态序列**：
   - rs fMRI1 和 rs fMRI2 的参数是否完全一致
   - 选择哪个序列进行分析
   - 是否需要合并

5. **体素大小**：
   - 确认 2mm 等体素的具体数值（2.0×2.0×2.0?）

### 7.3 推荐工作流程

**第一阶段：参数确认**（必须先完成）
1. 从 DICOM 头信息确认层采集顺序
2. 确认相位编码方向和 readout_time
3. 确认两个静息态序列的参数一致性

**第二阶段：预处理**（使用 batch_fMRI_preprocess.m）
1. 去除前 5 个时间点
2. 时间层校正（使用确认后的层序）
3. 头动校正
4. 畸变校正（使用 FSL Topup）
5. 配准到 T1
6. 分割
7. 标准化

**第三阶段：生成分析数据**
1. ALFF/fALFF：不滤波，轻微平滑
2. ReHo：使用 DPARSF 滤波
3. FC：使用 DPARSF 滤波和去协变量

**第四阶段：质量控制**
1. 检查头动参数
2. 检查 FD (Framewise Displacement)
3. 排除质量差的被试

### 7.4 预期结果

**主要输出**：
1. 预处理后的 4D NIfTI 数据（MNI 空间）
2. 头动参数文件
3. 质量控制报告（头动、SNR、FD）
4. 排除被试列表

**下游分析**：
1. ALFF/fALFF 分析（局部功能活动）
2. ReHo 分析（局部一致性）
3. FC 分析（功能连接）
4. ICA 分析（脑网络）
5. 组间比较（MDD vs BD）

---

## 八、参考文献

1. 王童, 刘洋. 功能磁共振成像在精神疾病中的应用. 四川精神卫生, 2017, 30(1): 10-16.
2. 王辉等. 静息态功能磁共振数据处理方法的应用. 中国医学影像技术, 2013, 29(4).
3. 闲晚. 静息态功能磁共振数据处理方法的应用. 博客园, 2022.
4. 闲晚. 全脑功能连接模式分析研究及临床应用进展. 博客园, 2022.

---

*报告完成日期：2026-07-11*
