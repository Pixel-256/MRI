# MDD vs BD 青少年 fMRI + MRS 研究

## 项目结构

```
D:\MRI/
├── 0_code/
│   ├── MRS/              ← MRS 处理脚本
│   └── fMRI/             ← fMRI 分析脚本（预处理→FC→BrainNet）
├── result/
│   ├── fMRI_preproc/     ← 预处理 + FC 结果
│   └── BrainNet_Data/    ← BrainNet 可视化文件
├── Osprey/               ← Osprey 2.4.0 + SPM12 工具包
├── toolbox/              ← DPABI, BrainNet Viewer 等
├── data/                 ← 原始数据
├── papers/               ← 参考文献
│
├── MRS_Workflow.md       ← MRS 处理步骤（极简）
├── fMRI_Workflow.md      ← fMRI 处理步骤（极简）
├── CLAUDE.md             ← 项目配置（给 AI 用）
└── README.md
```

## 快速入口

| 内容 | 文档 |
|------|------|
| MRS 处理 (GABA编辑) | [MRS_Workflow.md](MRS_Workflow.md) |
| fMRI 预处理→FC→BrainNet | [fMRI_Workflow.md](fMRI_Workflow.md) |
| 代码文件说明 | [0_code/README.md](0_code/README.md) |

## fMRI 分析链路

```
预处理 (batch_fMRI_preprocess_v2)
  → DARTEL 归一化 (batch_dartel_normalize)
  → 种子点 FC (batch_fc_analysis)
  → MNI 配准 (batch_coreg_fc_to_mni)
  → 连接矩阵 (extract_edge_matrix)
  → 整理文件 (organize_brainnet_files)
  → 组比较 (run_group_comp)
  → BrainNet 出图 (batch_brainnet_export)
```

## 工具

- SPM12 + DARTEL（预处理、归一化、统计）
- DPABI（y_SCA 种子点 FC）
- BrainNet Viewer（3D 脑网络可视化）
- Osprey 2.4.0（MRS 波谱处理）
