# 待完善事项

## 一、数据相关

### 1.1 被试分组信息
- [ ] `code/a_hip_subject_info.m` 第 44 行: 填入每位被试的 **Real（真刺激）/ Sham（假刺激）** 分组

### 1.2 扫描参数
- [ ] `code/a_hip_ica.m` 第 23 行: 确认海马 BOLD 序列的 **TR** 值（当前预设 2.0s）

### 1.3 数据完整性
- [ ] 确认所有被试均有完整的前后测 BOLD + T1 数据
- [ ] Zhang_Xiao_Jie 前测缺 T1（当前无 `002_3D_Sag_T1_BRAVO` 或 `MPRAGE` 目录）

## 二、代码完善

### 2.1 ICA 脚本
- `code/a_hip_ica.m` 当前为框架版本，需要：
  - [ ] 补充 GIFT batch 的完整配置
  - [ ] 添加成分识别逻辑（DMN 模板匹配）
  - [ ] 添加海马 ROI 权重提取

### 2.2 ANOVA 脚本
- `code/a_hip_anova2.m` 当前为框架版本，需要：
  - [ ] 接入 `a_hip_reho_falff` 产出的海马 ALFF 值
  - [ ] 接入 `a_hip_fc` 产出的海马-mPFC 连接值
  - [ ] 接入 `a_hip_graph_theory` 产出的海马 Ne/DC 值
  - [ ] 接入 `a_hip_ica` 产出的海马 DMN 权重
  - [ ] 接入临床量表评分（HAMD/MADRS 改善率）

### 2.3 统计增强
- [ ] 校正多重比较（FDR 或 Bonferroni）
- [ ] 加入效应量（Cohen's d, partial η²）
- [ ] 加入事后比较（简单效应分析）
- [ ] 加入交互作用图美化

### 2.4 FreeSurfer 海马亚区
- [ ] 使用 FreeSurfer 对 T1 进行海马亚区分割（CA1, CA3, DG）
- [ ] 提取各亚区的功能连接
- [ ] 比较真/假刺激对海马亚区的不同影响

## 三、文档完善

### 3.1 待补充
- [ ] 各脚本的详细参数说明
- [ ] 常见错误及处理方法
- [ ] 结果可视化建议
- [ ] 发表级别的图表规范
