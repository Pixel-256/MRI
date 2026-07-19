# MRS 处理流程

## 数据准备

- GE P-file (`.7`)，270-420 MB/文件
- MEGA-PRESS GABA 编辑序列

## Step 1: 配置

编辑 `0_code/MRS/pywu_OspreyProcessing.m`：

```matlab
% 修改路径
jobFileName = 'D:\MRI\Osprey\pywu_OspreyProcessing.m';
```

## Step 2: 运行

```matlab
% MATLAB Desktop 中
cd D:\MRI\Osprey
pywu_OspreyProcessing
```

## Step 3: 处理阶段

```
OspreyJob → OspreyLoad → OspreyProcess → OspreyFit
  → [OspreyCoreg → OspreySeg] → OspreyQuantify → OspreyOverview
```

## 输出

| 文件 | 路径 |
|------|------|
| PDF 图谱 | `data/MRS/<subjID>/<seriesNum>/results/` |
| LCModel (.RAW) | 同上 |
| jMRUI (.TXT) | 同上 |
| 定量结果 | 同上 (JSON/TSV) |

## 工具

- Osprey 2.4.0: `Osprey/Toolbox_Osprey/`
- SPM12: `Osprey/Toolbox_spm12/spm/`
