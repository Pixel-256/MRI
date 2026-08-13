# 使用说明

## 分析流程总览

```
a_hip_convert    →  1. DICOM→NIfTI  (约30分钟)
a_hip_preprocess →  2. 预处理       (约1.5小时/人 × 12 = 18小时)
a_hip_fc         →  3. 功能连接     (约1小时)
a_hip_reho_falff →  4. ReHo/fALFF  (约30分钟)
a_hip_graph_theory → 5. 图论分析    (约2小时)
a_hip_ica        →  6. 组ICA       (约30分钟)
a_hip_anova2     →  7. 2×2 ANOVA   (约5分钟)
```

## 一键全流程

```matlab
cd('code/')
run('batch_hip_all.m')
```

## 单步运行

如需单步调试或重跑某一步：

### Step 1: DICOM → NIfTI
```matlab
cd('code/')
run('a_hip_convert.m')
```
- 输入: `data/hippocampus/海马fMRI/<Subject>--A(B)/<Series>/*.dcm`
- 输出: `result/fMRI/hippocampus/NIfTI/<Subject>--A(B)/<Series>/vol_*.nii`
- 已有 NIfTI 的目录自动跳过，可重复执行

### Step 2: 预处理
```matlab
run('a_hip_preprocess.m')
```
- 输入: `result/fMRI/hippocampus/NIfTI/<Subject>--A(B)/`
- 输出: `result/fMRI/hippocampus/intermediate/preprocessed_v2/<Subject>--A(B)/FinalOutput/`
- 流程: 去前10时间点 → 头动校正 → 配准T1 → 分割 → DARTEL → 平滑
- 已有结果的被试自动跳过

### Step 3: 功能连接
```matlab
run('a_hip_fc.m')
```
- 输入: 预处理后的 BOLD 数据
- 输出: `result/fMRI/hippocampus/intermediate/FC_Analysis/<Subject>--A(B)/`
- 22 个种子点的全脑 FC 图 + 降采样至 3mm

### Step 4: ReHo/fALFF
```matlab
run('a_hip_reho_falff.m')
```
- 输入: FC_Analysis 中的 `resampled_3mm.nii`
- 输出: `result/fMRI/hippocampus/intermediate/ReHo/` + `fALFF/`

### Step 5: 图论分析
```matlab
run('a_hip_graph_theory.m')
```
- 输入: 预处理后的 BOLD 数据 + AAL-90 图谱
- 输出: `result/fMRI/hippocampus/intermediate/FC_GraphTheory/`

### Step 6: ICA
```matlab
run('a_hip_ica.m')
```
- 输入: FC_Analysis 中的 `resampled_3mm.nii`（全部 run）
- 输出: `result/fMRI/hippocampus/intermediate/ICA/`
- 海马在 DMN 中的 Z 权重

### Step 7: 2×2 ANOVA
```matlab
run('a_hip_anova2.m')
```
- 输入: 以上各步骤产出的指标
- 输出: `result/fMRI/hippocampus/ANOVA2/`

## 数据组织说明

```
hip_analysis_package/
  ├── code/              ← MATLAB 脚本（只读，勿改路径）
  ├── toolbox/           ← 第三方工具包（按 ENVIRONMENT.md 安装）
  ├── data/              ← 原始 DICOM 数据
  │   └── hippocampus/海马fMRI/
  └── result/            ← 分析结果（自动生成）
      └── fMRI/hippocampus/
          ├── NIfTI/           ← 转换后的 NIfTI
          ├── intermediate/    ← 中间数据
          │   ├── preprocessed_v2/
          │   ├── FC_Analysis/
          │   ├── ReHo/
          │   ├── fALFF/
          │   ├── FC_GraphTheory/
          │   └── ICA/
          ├── FC/              ← FC 最终结果
          ├── GraphTheory/     ← 图论最终结果
          ├── ICA/             ← ICA 最终结果
          └── ANOVA2/          ← 2×2 ANOVA 结果
```

## 注意事项

1. **路径**: 整个包可以放在任意位置，不要拆分
2. **重复运行**: 所有脚本支持重复执行，已有结果自动跳过
3. **中断恢复**: 预处理每名被试独立，中断后重跑只处理未完成的
4. **硬盘空间**: NIfTI 转换后约需 50GB，预处理后约需 100GB
5. **时间**: 全流程约 20-30 小时，建议在服务器上跑
