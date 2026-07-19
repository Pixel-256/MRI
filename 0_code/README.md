# D:\MRI\0_code 分析代码

## 目录结构

```
0_code/
├── MRS/                       ← 磁共振波谱 (MEGA-PRESS GABA)
│   └── pywu_OspreyProcessing.m    # Osprey 批处理入口
│
├── fMRI/                      ← 功能磁共振 (BOLD)
│   ├── 核心分析链 ──────────────────────
│   ├── batch_fMRI_preprocess_v2.m    # ① 预处理
│   ├── batch_dartel_normalize.m      # ② DARTEL 归一化
│   ├── batch_fc_analysis.m           # ③ 种子点 FC 分析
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
batch_fMRI_preprocess_v2.m
    ↓ 预处理（头动校正、配准、分割）
batch_dartel_normalize.m
    ↓ DARTEL 组模板 + MNI 归一化
batch_fc_analysis.m
    ↓ 种子点 FC 计算（7 种子点 × Fisher Z）
FC_Analysis_MNI/  ← MNI 空间 wzFC 图
    ↓
BrainNet Viewer  ← 手动 3D 渲染出图
```

## 中间数据

所有中间结果保存在 `D:\MRI\result\` 下。

| 路径 | 内容 |
|------|------|
| `result/fMRI_preproc/NIfTI/` | DICOM → NIfTI 原始数据 |
| `result/fMRI_preproc/preprocessed_v2/` | 预处理 + DARTEL |
| `result/fMRI_preproc/FC_Analysis/` | FC 图 (zFC) |
| `result/fMRI_preproc/FC_Analysis_MNI/` | MNI 空间 FC 图 (wzFC) |
