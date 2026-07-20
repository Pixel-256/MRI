# D:\MRI\0_code 分析代码

## 目录结构

```
0_code/
├── MRS/                       ← 磁共振波谱 (MEGA-PRESS GABA)
│   ├── b1_batch_process_MRS.m          # MRS 批处理
│   └── b2_pywu_OspreyProcessing.m       # Osprey 处理入口
│
├── fMRI/                      ← 功能磁共振 (BOLD)
│   ├── 核心分析链 ──────────────────────
│   ├── a1_batch_fMRI_preprocess.m    # ① 预处理
│   ├── a2_batch_dartel_normalize.m      # ② DARTEL 归一化
│   ├── a3_batch_fc_analysis.m           # ③ 种子点 FC 分析
│   │
│   ├── utils/ ───────────────────────
│   │   ├── fMRI_path.m               # SPM12 + DPABI 路径管理
│   │   ├── merge_3d_to_4d.m          # 3D→4D 合并
│   │   ├── cleanup_bold_data.m       # BOLD 清理
│   │   └── cleanup_bold_files.m      # 文件清理
│   │
│   └── docs/ ────────────────────────
│       ├── BrainNet_Manual_Tutorial.md   # BrainNet 出图教程
│       └── FC_Analysis_Plan.md          # FC 分析计划
│
└── README.md
```

## fMRI 分析链路

```
a1_batch_fMRI_preprocess.m       ← 预处理（全自动）
a2_batch_dartel_normalize.m      ← DARTEL 归一化（首次~3h）
a3_batch_fc_analysis.m           ← 22 种子点 FC 计算（~10min）
a4_batch_coreg_fc_to_mni.m       ← MNI 配准（~5min）
a5_extract_edge_matrix.m         ← 22×22 连接矩阵（~1min）
a6_organize_brainnet_files.m     ← 整理 BrainNet 文件（~10s）
a7_edge_permutation/             → a71: edge 矩阵置换
a7_run_group_comp/               → a72: PALM 全脑
a7.5_roi_permutation/            → a72: ReHo/fALFF ROI 置换
a8_batch_brainnet_export.m       ← BrainNet 出图
```

## 中间数据

所有中间结果保存在 `D:\MRI\result\` 下。

| 路径 | 内容 |
|------|------|
| `result/fMRI/intermediate/preproc/NIfTI/` | DICOM → NIfTI 原始数据 |
| `result/fMRI/intermediate/preproc/preprocessed_v2/` | 预处理 + DARTEL |
| `result/fMRI/intermediate/preproc/FC_Analysis/` | FC 图 (zFC) |
| `result/fMRI/intermediate/preproc/FC_Analysis_MNI/` | MNI 空间 FC 图 (wzFC) |
