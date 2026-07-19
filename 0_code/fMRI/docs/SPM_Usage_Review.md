# SPM 使用自检报告

对照 SPM12 Manual + 实际代码，总结存在的问题和经验。

---

## 1. spm_coreg + coreg.write 配准逻辑

### ❌ 错误做法

```matlab
% 先重采样到 3mm MNI 空间
src_3mm = reslice(wtemp, ref_3mm);   % 此时 src_3mm 已在 MNI 空间
x = spm_coreg(ref_3mm, src_3mm);     % 两个都在 MNI 空间 → 单位矩阵
M = spm_matrix(x);
zfc.mat = M * zfc.mat;               % 近单位矩阵 → zFC 几乎没变
```

配准源和目标都在同一空间，`spm_coreg` 输出单位矩阵，zFC 根本没对齐。

### ✅ 正确做法

```matlab
% 保留原始 DARTEL 空间
x = spm_coreg(MNI_template, DARTEL_wtemp);  % DARTEL → MNI
V_zfc.mat = M * V_zfc.mat;                  % 正确映射
```

### 教训

`spm_coreg(VG, VF)` 计算 VF→VG 的变换。**不要预先对齐再配准**。

---

## 2. spm_reslice 参数误用

### ❌ 错误

```matlab
spm_reslice({ref; source}, flags, M);  % SPM12 不支持第3参数
```

`spm_reslice` 在 SPM12 中只接受 2 个参数。

### ✅ 正确

```matlab
% 方式一：修改 mat 后 reslice（用 prefix 区分）
spm_reslice(char(ref, source), struct('interp',1,'prefix','r'));

% 方式二：coreg.write batch（适用于 4D vol-by-vol）
matlabbatch{1}.spm.spatial.coreg.write.ref = {ref};
matlabbatch{1}.spm.spatial.coreg.write.source = {src};
spm_jobman('run', matlabbatch);
```

---

## 3. 手工创建 NIfTI 头

### ❌ 多次踩坑

```matlab
% 1. spm_create_vol 缺少 'n' 字段 → pinfo 索引越界
ref_vol = struct('fname',..., 'dim',..., 'mat',...);  % 缺 n 字段
spm_create_vol(ref_vol);

% 2. nifti.dat.dim 不可直接赋值 → 'raw must be file_array'
ref_nii.dat.dim = [new_dim 1];

% 3. file_array dim 方向不匹配 → horzcat 错误
ref_nii.dat = file_array(ref_3mm_mni_file, [new_dim 1], 'FLOAT32');
```

### ✅ 正确

```matlab
% 不要手工创建 NIfTI。用 SPM 自身的 reslice 生成参考空间
% 或者用 DPABI 的 y_Reslice
% 最稳：以现有文件为模板，只改 fname
V = spm_vol(existing_file);
V.fname = new_file;
spm_write_vol(V, data);
```

---

## 4. 中文路径导致 SPM save 失败

### ❌ 错误

```matlab
fc_root = 'D:\MRI\result\fMRI_preproc\FC_Analysis';
out_dir = fullfile(fc_root, 'Group_Comparison');  % 路径含中文
spm_jobman('run', matlabbatch);  % SPM 写 SPM.mat 时 save 失败
```

SPM 的 `save` 在中文 Windows/GKB 编码下无法处理路径中的 Unicode 字符。

### ✅ 正确

```matlab
out_dir = 'D:\MRI\result\FC_GroupStats';  % 纯 ASCII 路径
```

### 教训

所有 SPM 分析路径**不能有中文**。数据文件路径、输出路径都要检查。

---

## 5. y_ReadRPI 翻转导致 BrainNet 索引错误

### ❌ 问题

`y_CallBrainNetViewer` 内部调用 `y_ReadRPI`，当 nifti 的 `mat(1,1) > 0`（正x轴）时会翻转数据。翻转后 `y_ReadRPI` 更新了 `.mat` 但 BrainNet 内部可能用了 `.mat0`，导致顶点→体素映射错位，报"数组索引必须为正整数或逻辑值"。

### ✅ 正确

```matlab
% 保存时用 MNI 标准：负 x 轴
affine = diag([-3 3 3 1]);  % x 为负
```

或者直接跳过 `y_CallBrainNetViewer`，用 `BrainNet_MapCfg`（不经过 y_ReadRPI）。

---

## 6. DARTEL mni_norm 参数理解

在 `batch_dartel_normalize.m` 中使用了：

```matlab
matlabbatch{1}.spm.tools.dartel.mni_norm.template = {template_file};
matlabbatch{1}.spm.tools.dartel.mni_norm.data.subjs.flowfields = {flowfield};
matlabbatch{1}.spm.tools.dartel.mni_norm.data.subjs.images{1} = r_paths;
matlabbatch{1}.spm.tools.dartel.mni_norm.vox = NaN(1,3);
matlabbatch{1}.spm.tools.dartel.mni_norm.bb = NaN(2,3);
matlabbatch{1}.spm.tools.dartel.mni_norm.preserve = 0;
matlabbatch{1}.spm.tools.dartel.mni_norm.fwhm = [0 0 0];
```

这里 `preserve=0` = `Preserve Concentrations`（不做调制），适合 fMRI（保持信号强度）。
`fwhm=[0 0 0]` = 不做额外平滑。

✅ **参数用法正确。** 符合手册 fMRI 推荐设置。

但 `vox = NaN` 和 `bb = NaN` 使用模板默认值，实际输出的 MNI 空间由 DARTEL template 的 affine 决定，这可能解释了为什么 `wtemp_4d_dartel.nii` 的 affine 不是标准 MNI（带旋转）。

### 改进

```matlab
% 明确指定 MNI 空间
matlabbatch{1}.spm.tools.dartel.mni_norm.vox = [1.5 1.5 1.5];
matlabbatch{1}.spm.tools.dartel.mni_norm.bb = [NaN NaN NaN; NaN NaN NaN];
% 或用 SPM 标准的 MNI bb
matlabbatch{1}.spm.tools.dartel.mni_norm.bb = spm_get_bbox(spm_vol(fullfile(spm('Dir'),'canonical','avg305T1.nii')))';
```

---

## 7. SPM 初始化次序

### ⚠️ 需要确认

`fMRI_path('add')` 中调用：
```matlab
addpath(spm);
spm('defaults', 'FMRI');
```

这是正确的 SPM 初始化顺序。**但注意**：`spm('defaults', 'FMRI')` 必须在 `spm_jobman('initcfg')` 之前调用。当前 `fMRI_path('add')` 没有调用 `spm_jobman('initcfg')`，但 `spm_jobman('run')` 会自动初始化，所以一般没问题。

---

## 8. spm_coreg 输出含义

手册 Coregister 章节明确：

> `spm_coreg(VG, VF)` returns parameters x such that when applied to VF, VF aligns to VG.

即 `M = spm_matrix(x)` 将 VF 的世界坐标映射到 VG 的世界坐标。

### ❌ 之前理解模糊

之前对 `V_fixed.mat = M * V_moved.mat` 的几何意义不确定。

### ✅ 确认

```matlab
% spm_coreg(ref, src) → x 使 src 对齐到 ref
x = spm_coreg(ref, src);
M = spm_matrix(x);

% 正确应用变换
src_corrected.mat = M * src.mat;
% 现在 src_corrected 与 ref 对齐
```

---

## 9. 组分析 factorial_design 的文件输入

### ⚠️ 当前用法

```matlab
matlabbatch{1}.spm.stats.factorial_design.des.t2.scans1 = g1_files';
matlabbatch{1}.spm.stats.factorial_design.des.t2.scans2 = g2_files';
```

文件路径是 DARTEL 空间的 `zFC_*.nii`（含中文路径）。手册建议使用 **smoothed normalised images**（`sw*`）。

### 改进

```matlab
% 使用 MNI 空间、已平滑的 FC 图做组比较
% 或者至少确保路径不含中文
```

---

## 10. 核心经验总结

| 领域 | 教训 |
|------|------|
| **配准** | spm_coreg 的两个输入必须在各自原始空间，不要预先对齐 |
| **路径** | SPM 路径不能有中文，尤其 save 操作 |
| **NIfTI 创建** | 不要手工构造 nifti 头，用 SPM 函数或模板复制 |
| **reslice** | 4D 数据用 coreg.write batch（逐 volume），3D 用 spm_reslice |
| **BrainNet** | 用 BrainNet_MapCfg 替代 y_CallBrainNetViewer，避免翻转问题 |
| **DARTEL** | vox/bb 显式指定可避免非标准 MNI 空间 |
| **最优先** | **犯错的根因都是在没完全理解 SPM 内部逻辑前就写代码。先查手册再动手。** |
