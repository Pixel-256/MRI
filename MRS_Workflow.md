# MRS 操作手册

## 原始数据

| 格式 | 位置 | 说明 |
|------|------|------|
| `.7` (GE P-file) | `data/MRS/<subjID>/<seriesNum>/P#####.7` | MEGA-PRESS GABA 原始数据 |
|  | 270-420 MB/文件 | |

---

## Step 1 — 配置

编辑 `0_code/MRS/b2_pywu_OspreyProcessing.m`：

```matlab
% 确认以下路径正确
jobFileName = 'D:\MRI\Osprey\b2_pywu_OspreyProcessing.m';
% 确认被试列表和数据路径
```

无需 GUI。

---

## Step 2 — 运行 Osprey

**操作**: 在 MATLAB Desktop 中：

```matlab
>> cd D:\MRI\Osprey
>> pywu_OspreyProcessing
```

**自动执行**（无需 GUI）：
```
OspreyJob → OspreyLoad → OspreyProcess → OspreyFit
→ [OspreyCoreg → OspreySeg] → OspreyQuantify → OspreyOverview
```

**耗时**: 视数据量而定

---

## 输出

| 输出文件 | 格式 | 位置 |
|---------|------|------|
| 波谱拟合图谱 | PDF | `data/MRS/<subjID>/<seriesNum>/results/` |
| LCModel 结果 | .RAW | 同上 |
| jMRUI 格式 | .TXT | 同上 |
| 定量结果表 | JSON/TSV | 同上 |
| GABA 浓度值 | 数值 | 同上 |

---

## 工具

| 工具 | 路径 |
|------|------|
| Osprey 2.4.0 | `Osprey/Toolbox_Osprey/` |
| SPM12 | `Osprey/Toolbox_spm12/spm/` |

## 操作顺序

```
1. 把 GE P-file (.7) 放到 data/MRS/<subjID>/<seriesNum>/
          ↓
2. MATLAB Desktop 打开 0_code/MRS/b2_pywu_OspreyProcessing.m
   → 检查被试列表
   → F5
          ↓ 等跑完
3. 去 data/MRS/<subjID>/<seriesNum>/results/ 看结果
```

全自动，无 GUI 操作。
