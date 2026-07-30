# 框架 1：听觉通路 E:I 失衡分析流程（更新版）

> 项目：青少年 MDD vs BD 多模态 MRI 研究
> 最后更新：2026-07-30
> 论文类型：硕士学位论文 / 期刊论文

---

## 一、研究背景

### 1.1 临床问题

- **重性抑郁障碍 (MDD)** 和 **双相抑郁 (BD)** 是青少年常见的精神疾病
- 两者临床表现相似，但治疗方案和预后不同
- 目前缺乏客观的生物学鉴别诊断指标

### 1.2 理论基础：E:I 失衡假说

- **兴奋-抑制 (E:I) 平衡**是大脑正常功能的基础
- GABA 是主要的抑制性神经递质
- E:I 失衡与多种精神疾病相关
- **听觉通路**是研究 E:I 平衡的理想模型

### 1.3 多模态技术

| 模态 | 测量指标 | 时间尺度 | 空间尺度 |
|------|----------|----------|----------|
| **MRS** | GABA, Glx, E:I | 分钟 | 立方厘米 |
| **EEG** | ASSR 幅值, 相位锁定 | 毫秒 | 厘米 |
| **fMRI** | Auditory FC, 听觉 ROI | 秒 | 毫米 |

### 1.4 研究目的

1. 比较 MDD 和 BD 患者听觉通路 E:I 平衡的差异
2. 探讨 MRS、EEG、fMRI 三模态指标之间的关系
3. 寻找潜在的鉴别诊断生物标志物

---

## 二、研究假设

### 2.1 主假设

**H1**: MDD 和 BD 患者在听觉通路功能连接上存在差异

### 2.2 fMRI 具体假设

| 假设 | MDD | BD | 检验方法 |
|------|-----|-----|----------|
| H1a | Auditory_L → 听觉皮层 FC ↑ | Auditory_L → 听觉皮层 FC ↓ | t 检验 |
| H1b | Auditory 种子点 → 听觉 ROI 异常 | Auditory 种子点 → 听觉 ROI 正常 | ROI 提取 + t 检验 |

### 2.3 整合假设

**H2**: 听觉皮层 GABA 通过调节功能连接影响 ASSR 表现

```
听觉皮层 GABA → 听觉网络 FC → ASSR 幅值
     (X)            (M)           (Y)
```

---

## 三、数据概览

### 3.1 被试信息

| 组别 | 人数 | 状态 |
|------|------|------|
| MDD | 6 | — |
| BD | 4 | — |
| **总计** | **10** | fMRI 已完成预处理和 FC 分析 |

### 3.2 数据模态完成状态

| 模态 | 数据 | 状态 | 说明 |
|------|------|------|------|
| **MRS** | GABA, Glx | ✅ 已完成 | Osprey 处理，Excel 输出 |
| **EEG** | ASSR | ✅ **已完成**（独立分析） | EEG 论文已发表/另文发表 |
| **fMRI** | Auditory FC | ✅ **已完成** | 聚焦听觉种子点 FC + 听觉ROI提取 |

### 3.3 MRS 脑区

| 脑区 | 位置 | 与听觉通路关系 |
|------|------|----------------|
| **左听觉皮层** | 颞上回 | ✓ 直接相关 |
| **右听觉皮层** | 颞上回 | ✓ 直接相关 |
| **左 dlPFC** | 额中回 | 调控作用 |
| **右 dlPFC** | 额中回 | 调控作用 |
| **左丘脑** | 丘脑 | 门控作用 |
| **右丘脑** | 丘脑 | 门控作用 |

---

## 四、fMRI 分析流程

> 原 ALFF/ReHo/全脑图论/ICA 均已移除，仅保留听觉通路核心分析

```
                       data/fMRI/ (DICOM)
                            │
                    a0_convert_dicom_to_nifti.m
                            │
                   result/.../NIfTI/ (NIfTI)
                            │
                    a1_batch_fMRI_preprocess.m
                            │
                   result/.../preprocessed_v2/
                            │
                    a2_batch_dartel_normalize.m
                            │
                   result/.../preprocessed_v2/FinalOutput/
                            │
           ╔════════════════╩════════════════╗
           ║                                 ║
    a3_batch_fc_analysis.m        a4_batch_coreg_fc_to_mni.m
           ║  (22种子点FC)            ║  (MNI配准)
           ║                                 ║
    FC_Analysis/                    FC_Analysis_MNI/
    └── FC_Auditory_L/R.nii         └── wzFC_Auditory_L/R.nii
           ║                                 ║
           ╚════════════╦════════════════════╝
                        ║
            a71_edge_permutation.m  ← Auditory 相关边缘
            a9b_auditory_roi_extract.m  ← 听觉ROI提取
                        ║
              出图 + 论文撰写
```

### 4.1 已完成的 Script 清单

| 步骤 | 脚本 | 状态 | 产出 |
|------|------|------|------|
| DICOM→NIfTI | a0 | ✅ | NIfTI 文件 |
| 预处理 | a1 | ✅ | FinalOutput/ |
| DARTEL 归一化 | a2 ✅ v2 | ✅ | MNI 空间 BOLD |
| 种子点 FC | a3 | ✅ | FC_Auditory_L/R.nii |
| 配准 MNI | a4 | ✅ | wzFC_Auditory_L/R.nii |
| 边置换检验 | a71 | ✅ | Auditory 边缘 p_FWE |
| 听觉 ROI 提取 | a9b | ✅ | Auditory_ROI_stats.csv |

### 4.2 种子点与 ROI

**种子点**: Auditory_L, Auditory_R（22 种子点中的 2 个）

**听觉 ROI（AAL-90）**:
| ROI | AAL 索引 | 说明 |
|-----|---------|------|
| Heschl_L/R | 79/80 | 初级听觉皮层 |
| STG_L/R (Temporal_Sup) | 81/82 | 次级听觉皮层 |
| TP_L/R (Temporal_Pole_Sup) | 83/84 | 听觉联合区 |
| MTG_L/R (Temporal_Mid) | 85/86 | 听觉语义加工 |

### 4.3 统计方法

| 分析 | 方法 |
|------|------|
| Auditory_L/R → 全脑 FC 组间比较 | 两样本 t 检验 + max-stat FWE（5000 perm） |
| Auditory ROI 值组间比较 | 两样本 t 检验 + Cohen's d |
| 效应量 | Cohen's d（0.2小/0.5中/0.8大） |

### 4.4 归档的（不使用的）脚本

以下脚本已移入 `_archive/` 文件夹，本论文不需要：

| 脚本 | 原因 |
|------|------|
| a3_5 ReHo/fALFF | 不属于听觉通路分析 |
| a73a/a73b 图论 | 已被砍掉 |
| a74/a74b ICA | 已被砍掉 |
| a72a PALM | 全脑分析，非聚焦 |
| a72b ROI置换 | 全脑ROI，非聚焦 |
| a72c BrainNet皮层 | 非必需 |

---

## 五、与 MRS/EEG 的整合

> ⚠️ 当前进度: fMRI 已完成，MRS 已完成，EEG 已独立发表

### 5.1 三模态整合框架

```
MRS: 听觉皮层 GABA, Glx, E:I (已完成)
       │
       ├── 相关分析 ──→ fMRI: Auditory FC, ROI值 (已完成)
       │                      │
       └── 相关分析 ──→ EEG: ASSR 幅值, PLV (已另文发表)
                              │
                      fMRI ⇄ EEG: FC-ASSR 相关
```

### 5.2 双模态相关分析

| 组合 | X | Y | 需重新跑？ |
|------|---|----|-----------|
| MRS-fMRI | 听觉皮层 GABA | Auditory FC 值 | ✅ 可跑（数据都有）|
| MRS-fMRI | 听觉皮层 GABA | 听觉 ROI zFC | ✅ 可跑 |
| fMRI-EEG | Auditory FC | ASSR 幅值 | ⏳ 需 EEG 数据接入 |
| MRS-EEG | 听觉皮层 GABA | ASSR 幅值 | ⏳ 需 EEG 数据接入 |

### 5.3 中介分析（可选）

```
GABA → Auditory FC → ASSR
(已完成)  (已完成)   (已另文)
```

需要三模态数据整合后才能跑。

---

## 六、统计方法

### 6.1 组间比较

| 分析 | 方法 | 校正 |
|------|------|------|
| fMRI Auditory FC | 两样本 t 检验 | max-stat FWE (5000 perm) |
| fMRI ROI 值 | 两样本 t 检验 | 不校正（探索性） |
| MRS 组间 | 两样本 t 检验 | FDR |
| 相关分析 | Pearson/Spearman | FDR |

### 6.2 效应量

| 指标 | 公式 | 解释 |
|------|------|------|
| Cohen's d | (M1 - M2) / SD_pooled | 小: 0.2, 中: 0.5, 大: 0.8 |
| Pearson r | 协方差 / (SD_X × SD_Y) | 小: 0.1, 中: 0.3, 大: 0.5 |

### 6.3 软件工具

| 任务 | 软件 |
|------|------|
| MRS 处理 | Osprey 2.4.0 |
| fMRI 预处理 + FC | SPM12 + DPABI |
| 统计分析 | MATLAB |
| 绘图 | MATLAB + BrainNet Viewer |

---

## 七、当前进度与下一步

### 已完成

- ✅ fMRI 全流程跑通（a0~a9b）
- ✅ Auditory_L/R 种子点 FC 图（7 被试）
- ✅ 听觉 ROI 提取 + 统计
- ✅ 文件夹整理（主要脚本 vs 归档）
- ✅ `hip_analysis_package/` 打包给同事

### 下一步

| 优先级 | 事项 | 说明 |
|--------|------|------|
| 🔴 高 | 确认 MRS GABA 数据位置 | 与 fMRI FC 做相关 |
| 🟡 中 | EEG 数据接入 | 三模态整合的前提 |
| 🟢 低 | 出图 + 论文撰写 | 等数据分析完毕 |

---

## 八、文件清单

```
D:\MRI\0_code\fMRI\
├── a0_convert_dicom_to_nifti.m       ← DICOM→NIfTI
├── a1_batch_fMRI_preprocess.m        ← 预处理
├── a2_batch_dartel_normalize.m       ← DARTEL 归一化
├── a3_batch_fc_analysis.m            ← ⭐ 种子点 FC
├── a4_batch_coreg_fc_to_mni.m        ← ⭐ FC 配准 MNI
├── a5_extract_edge_matrix.m          ← 边矩阵
├── a6_organize_brainnet_files.m      ← BrainNet 准备
├── a71_edge_permutation.m            ← ⭐ 边置换检验
├── a8_batch_brainnet_export.m        ← BrainNet 球棍图
├── a9_export_stats_results.m         ← 统计汇总
├── a9b_auditory_roi_extract.m        ← ⭐ 听觉 ROI 提取
├── _archive/                         ← 不用的脚本
├── hippocampus/                      ← 海马子项目
└── utils/                            ← 工具函数
```

---

## 九、论文写作建议

### fMRI 部分可以写的点

1. **聚焦 Auditory 通路**，不堆砌全脑分析
2. 种子点 FC + ROI 验证，故事线清晰
3. Cohen's d ≈ 0.5（中等效应量），样本小但不影响效应量

### 不建议写的

1. ~~全脑图论分析~~ → 已归档
2. ~~ICA~~ → 已归档
3. ~~ALFF/ReHo~~ → 已归档

---

*文档更新日期：2026-07-30*
