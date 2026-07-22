# fMRI FC 分析执行计划

## 概览

静息态种子点功能连接（FC）分析，基于已完成的计算结果，分三阶段推进。

## Phase 1：zFC 图 MNI 归一化

**目标**：将 DARTEL 模板空间（59×94×93 @3mm）的 zFC 图写入标准 MNI 空间，便于后续 GLM 统计和 BrainNet Viewer 可视化。

**输入**：`FC_Analysis/<subj>/zFC_*.nii`（7 种子点 × 4 被试 = 28 个文件，DARTEL 空间 @3mm）

**输出**：`FC_Analysis_MNI/<subj>/wzFC_*.nii`（MNI 空间 @2mm 或 @3mm）

**方法**：
1. 定位 DARTEL 模板 + flowfield（u_rc1_*.nii）
2. 若模板缺失，重新从分割结果（c1/c2*.nii）创建 DARTEL 模板
3. 使用 `spm.tools.dartel.mni_norm` 逐种子点/逐被试归一化
4. 可选：降采样到 3mm 控制体积

**依赖**：
- SPM12 DARTEL Toolbox（已装）
- 各被试 GM/WM 分割结果（c1/c2*.nii，需确认存在）
- 各被试 flowfield（u_rc1_*.nii，需确认存在）

**验证**：用 `spm_check_registration` 将输出叠加在 SPM 自带 avg305T1.nii 上检查对齐质量

---

## Phase 2：GLM 组间分析

**目标**：MDD vs BD 双样本 t 检验，找出两组 FC 差异显著脑区。

**输入**：Phase 1 输出的 MNI 空间 wzFC_*.nii

**方法**（SPM12 标准流程）：
```
factorial_design (双样本 t 检验)
    ↓
fmri_est (模型估计)
    ↓
con (定义对比: MDD>BD, BD>MDD)
    ↓
结果: spmT_*.nii 统计参数图
```

**条件**：每组 ≥ 2 人（当前 MDD=3, BD=1 → BD 样本不足）
- 短期：补充 BD 被试的 DARTEL 归一化
- 中期：目标每组 ≥ 10 人
- 协变量：可纳入年龄、性别、头动（FD 均值）

**输出**：`FC_Analysis/Group_Comparison/<seed>/spmT_*.nii`

---

## Phase 3：BrainNet Viewer 可视化

**目标**：出版级 3D 脑表面渲染。

**输入**：Phase 1 的个体 zFC 图 + Phase 2 的组统计图

**工具**：BrainNet Viewer（已装，`BrainNet.m`）

**工作流**：
1. 启动 BrainNet Viewer GUI：`BrainNet`
2. 加载：
   - Surface 文件：`BrainMesh_ICBM152.nv`（BrainNet 自带）
   - Volume 文件：MNI 空间 zFC/spmT NIfTI
3. 参数设置：
   - 阈值：`|t| > 0.1`（zFC）或 `p < 0.001`（spmT）
   - 色标：红蓝双色（正/负）
   - 视图：`FullView`（8 视图）或 `MediumView`（4 视图）
4. 输出 PNG/TIFF

**批处理调用**（可选）：
```matlab
y_CallBrainNetViewer('wzFC_DLPFC_L.nii', ...
    0.1, 0.1, 0, 18, ...
    'BrainMesh_ICBM152.nv', 'MediumView', jet);
```

---

## 数据依赖清单

```
zFC_*.nii ── DARTEL空间 @3mm ── 4人 × 7种子 ── ✅ 已有
    ↓
[DARTEL 模板] + [flowfield u_rc1_*] ── ❓ 需确认存在
    ↓ Phase 1
wzFC_*.nii ── MNI空间 ── 4人 × 7种子 ── ❌ 待生成
    ↓ Phase 2  (需 BD≥2人)
spmT_*.nii ── MNI空间 ── 7种子 × 2对比 ── ❌ 待生成
    ↓ Phase 3
BrainNet 渲染图 ── PNG/TIFF ── 7种子 × 多视图 ── ❌ 待生成
```

## 工具路径

| 组件 | 路径 |
|------|------|
| SPM12 | `<proj_root>/Osprey/Toolbox_spm12/spm` |
| DPABI | `<proj_root>/toolbox/fMRI常用工具包/DPABI_V4.2_190919` |
| BrainNet Viewer | `<proj_root>/toolbox/fMRI常用工具包/BrainNet/BrainNet.m` |
| 0_code | `<proj_root>/0_code/fMRI` |
| FC 数据 | `<proj_root>/result/fMRI/intermediate/preproc/FC_Analysis` |
| 预处理 | `<proj_root>/result/fMRI/intermediate/preproc/preprocessed_v2` |
