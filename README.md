# MDD vs BD 青少年多模态研究

## 快速开始

| 要做什么 | 看这个 |
|---------|--------|
| **fMRI** 预处理→FC→BrainNet | [fMRI_Workflow.md](fMRI_Workflow.md) |
| **MRS** 波谱处理（GABA） | [MRS_Workflow.md](MRS_Workflow.md) |
| 代码文件说明 | [0_code/README.md](0_code/README.md) |

## 项目结构

```
D:\MRI/
├── 0_code/               ← 代码（MRS + fMRI）
│   ├── README.md
│   ├── MRS/              ← MRS 批处理脚本
│   └── fMRI/             ← fMRI 全流程脚本
│       ├── *.m           ← 核心脚本（按序号 1-8）
│       ├── utils/        ← 工具函数
│       └── docs/         ← SPM/BrainNet 手册笔记
│
├── result/               ← 所有输出
│   ├── fMRI_preproc/     ← 预处理 + FC + MNI
│   │   ├── NIfTI/        ← DICOM 转 NIfTI
│   │   ├── preprocessed_v2/  ← 预处理 + DARTEL
│   │   ├── FC_Analysis/  ← FC 图 + Node/Edge
│   │   └── FC_Analysis_MNI/ ← MNI 空间 FC 图
│   ├── FC_GroupStats/    ← 组比较结果
│   ├── BrainNet_Data/    ← 可视化文件（整理后）
│   └── BrainNet_Figures/ ← 出图 PNG
│
├── data/                 ← 原始数据（DICOM + P-file）
├── Osprey/               ← Osprey 2.4.0 + SPM12
├── toolbox/              ← DPABI, BrainNet Viewer
├── papers/               ← 参考文献
│
├── fMRI_Workflow.md      ← fMRI 操作手册
├── MRS_Workflow.md       ← MRS 操作手册
├── CLAUDE.md             ← AI 配置
└── README.md
```

## fMRI 数据

12 被试，4 人有完整 DARTEL 归一化数据：

| 被试 | 分组 | 有 DARTEL |
|------|:----:|:---------:|
| Huang_Ji_P4312926_29631 | MDD | ✅ |
| Qian_Jin_Hao_P4354519_31578 | MDD | ✅ |
| Xiong_Yi_Qi_P4355644_31630 | BD | ✅ |
| Zhang_Yan_P4314215_29685 | BD | ✅ |
| 其余 6 人 | — | ❌ 需重跑 DARTEL |

## 工具版本

| 工具 | 版本 | 位置 |
|------|------|------|
| SPM12 | r7487 | `Osprey/Toolbox_spm12/spm/` |
| DPABI | V4.2_190919 | `toolbox/.../DPABI_V4.2_190919/` |
| BrainNet Viewer | 1.42 | `toolbox/.../BrainNet/` |
| Osprey | 2.4.0 | `Osprey/Toolbox_Osprey/` |
