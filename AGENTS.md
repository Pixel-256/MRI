# AGENTS.md

This file provides guidance to Codex (Codex.ai/code) when working with code in this repository.

## 项目概览

多模态 MRI 数据处理项目，包含 **MRS（磁共振波谱）** 和 **fMRI（功能磁共振）** 两大通道。

- **MRS**：MEGA-PRESS GABA 编辑序列，GE P-file (.7) 格式，使用 Osprey 2.4.0 + SPM12 处理
- **fMRI**：静息态 BOLD，另含 ASL（动脉自旋标记）、NODDI（多壳弥散）、MRS（GABA 编辑）等多模态数据

## 目录结构

```
D:\MRI/
  ├── 0_code/MRS_mega_press/     # MRS 批处理脚本
  ├── Osprey/                     # Osprey 2.4.0 + SPM12 工具包
  │   ├── Toolbox_Osprey/        # Osprey 核心模块（20+ 子目录）
  │   ├── Toolbox_spm12/spm/     # SPM12 完整安装
  │   ├── pywu_OspreyProcessing.m # 批处理入口脚本
  │   ├── GetFileList.m          # 文件列表辅助函数
  │   └── Manual_Osprey.pdf      # Osprey 用户手册
  ├── data/
  │   ├── MRS/                   # MRS 原始数据（各被试数字ID目录）
  │   │   └── <subjID>/<seriesNum>/P#####.7 + results/
  │   └── fMRI/                  # fMRI DICOM 数据
  │       └── <SubjectName>/<seriesNum_SeriesName>/
  ├── test_Tao/                  # 测试数据 + Osprey 运行输出
  ├── toolbox/
  │   └── Dcm2AsiszImg.exe       # DICOM 转 ASIS Z-Score 工具（Windows GUI）
  └── 30562/                     # 部分 MRS 原始数据副本
```

## MRS 处理流程

主要处理脚本：`Osprey/pywu_OspreyProcessing.m`（基于 Osprey 2.4.0 + SPM12）

```matlab
OspreyJob(jobFileName) → OspreyLoad → OspreyProcess → OspreyFit 
→ [OspreyCoreg → OspreySeg] → OspreyQuantify → OspreyOverview
```

- 处理 GE MRS P-file (.7 文件)
- MEGA-PRESS GABA 编辑序列（seqType='MEGA', editTarget='GABA'）
- 可选结构像 (.nii) 配准和分割
- 输出：PDF 图谱、LCModel (.RAW)、jMRUI (.TXT)、定量结果 (JSON/TSV)

## fMRI 数据概览

12 名被试，扫描序列包括：

| 序列 | 说明 |
|------|------|
| Ax_BOLD | 静息态 fMRI，TR=900ms，600vol，66层，2mm 等体素 |
| BOLD_AP / BOLD_PA | 反相位编码用于畸变校正 |
| 3D_Sag_T1_BRAVO | 高分辨率 T1 结构像，160层，1mm |
| OAx_NODDI | 多壳弥散（b=0/1000/2000/3000） |
| eASL_7delays | 7 延迟动脉自旋标记 |
| GABA MRS (6 ROI) | 前额叶/听觉皮层/丘脑，左右共 6 体素 |

## 原始数据格式

- **MRS**：GE P-file（.7 后缀），270-420 MB/文件
- **fMRI (导出格式A)**：序列名称为子目录，内含编号 .dcm 文件
- **fMRI (导出格式B)**：DICOMDIR 光盘结构（PA0/ST0/SE*，文件 IM*）
- **结构像**：3D_Sag_T1_BRAVO（矢状位 T1）和 3D_oAx_T1_BRAVO（轴位 T1）

## 已知问题

1. MRS 处理脚本路径硬编码为 `D:\EEG\0_MRI\...`，需更新为当前路径
2. `data/MRS/31578报错/` — 序列 7/8 未处理，路径指向旧位置 E: 盘
3. `data/fMRI/徐默涵/` — 目录为空，无数据
4. 李诗颖/段晓雅 T1 结构像不完整（34/38 层，应 160 层）
5. 被试 30562 的数据同时存在于根目录和 data/MRS/ 下（重复）
6. fMRI 数据存在两种 DICOM 导出格式（直接文件夹 vs DICOMDIR 光盘结构）

## 推荐工具

- **MRS**：Osprey（已安装 2.4.0）+ SPM12（已安装）
- **fMRI 预处理**：SPM12（已安装）、FSL、AFNI、DPARSF、CONN
- **NODDI**：AMICO 或 NODDI Matlab Toolbox
- **ASL**：BASIL (FSL) 或 ASLtbx (MATLAB)
- **DICOM 转 NIfTI**：dcm2niix
- **数据组织**：BIDS 格式规范

## 工作日志规范

- 所有工作日志/阶段报告/进度简报统一写入 `C:\Users\28314\Desktop\ASSR课题\logs\`，命名 `fMRI_<主题>_<YYYY-MM-DD>.md` 或 `MRS_<主题>_<YYYY-MM-DD>.md`（按内容归属选择前缀）。
- 阶段完成或会话结束时落盘，对话只留摘要。
- 每日总进度：Codex 每天读取 logs\ 与分支报告，滚动更新 C:\Users\28314\Desktop\ASSR课题\logs\总进度报告.md（规范见工作区 AGENTS.md）。
- **上级规范**：工作区总规范见 `C:\Users\28314\Desktop\ASSR课题\项目结构与规范.md`（文件夹结构/日志报告/备份储存/说明流程）；冲突时以工作区 `AGENTS.md` 为准。
- **备份（git）**：阶段完成即 commit，提交信息 `<主题>: <简述>`；原始数据/大文件不提交（见 .gitignore）；工作区文档由 `备份\` 快照负责，本仓库不重复备份。
- **说明流程**：目录/仓库维护 `README.md`；结构变化时同步更新 README 与工作区规范文档。
- **只读区**：`data\`（fMRI/MRS 原始数据）只读，禁止覆盖。
