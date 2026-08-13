# 环境搭建指南

## 必要条件

| 组件 | 版本要求 | 下载地址 | 安装位置 |
|------|---------|---------|---------|
| MATLAB | R2020b+ | MathWorks官网 | 任意位置 |
| SPM12 | r7771+ | https://www.fil.ion.ucl.ac.uk/spm/ | `toolbox/spm12/` |
| DPABI | V4.2+ | https://rfmri.org/DPABI | `toolbox/dpabi/` |
| GIFT | v4.0+ | https://trendscenter.org/software/gift/ | `toolbox/gift/` |
| BCT | 2019+ | https://www.brain-connectivity-toolbox.net/ | `toolbox/bct/` |
| BrainNet Viewer | 1.7+ | https://www.nitrc.org/projects/bnv/ | `toolbox/brainnet/` |
| dcm2niix | v1.0.20190902+ | https://github.com/rordenlab/dcm2niix | `toolbox/dcm2niix/` |

## 安装步骤

### 1. 安装 MATLAB
安装 MATLAB（推荐 R2020b 或更新版本），安装以下工具箱：
- Statistics and Machine Learning Toolbox
- Image Processing Toolbox
- Signal Processing Toolbox

### 2. 解压本包
将 `hip_analysis_package/` 解压到目标电脑的任意位置。**保证整个目录可以整体移动，路径无限制。**

### 3. 安装 SPM12
```matlab
% 在 MATLAB 中运行
cd('toolbox/spm12/')
addpath(pwd)
spm_make_standalone()
```

或直接下载已编译的 SPM12 版本放入 `toolbox/spm12/`。

### 4. 安装 DPABI
将 DPABI_V4.2_190919 整个文件夹放入 `toolbox/dpabi/`。

### 5. 安装 GIFT
将 GIFT 放入 `toolbox/gift/`。

### 6. 安装 BCT
将 BCT 的 `.m` 文件放入 `toolbox/bct/`。

### 7. 安装 BrainNet Viewer
将 BrainNet 放入 `toolbox/brainnet/`。

### 8. 安装 dcm2niix
将 `dcm2niix.exe` (Windows) 放入 `toolbox/dcm2niix/`。

### 9. 放置数据
将 DICOM 格式的原始数据放入 `data/hippocampus/海马fMRI/`，目录结构为：
```
data/hippocampus/海马fMRI/
  ├── <SubjectName>_P<编号>_<ID>--A/   ← 前测
  │   ├── <序列号>_Ax_BOLD/
  │   └── <序列号>_3D_T1_MPRAGE/
  └── <SubjectName>_P<编号>_<ID>--B/   ← 后测
      ├── <序列号>_Ax_BOLD/
      └── <序列号>_3D_T1_MPRAGE/
```

### 10. 更新分组信息
打开 `code/a_hip_subject_info.m`，在第 44 行填入每位被试的 **Real（真刺激）/ Sham（假刺激）** 分组。

### 11. 确认 TR 参数
打开 `code/a_hip_ica.m`，在第 23 行确认 `TR_sec` 值正确。

## 验证安装

在 MATLAB 中运行：
```matlab
cd('code/')
addpath('utils/')
fMRI_path('add')
```
应输出 `✓ fMRI 路径已就绪`。运行 `project_root()` 应返回本包的根目录路径。
