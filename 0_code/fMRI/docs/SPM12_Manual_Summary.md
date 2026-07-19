# SPM12 Manual Summary -- fMRI Practical Reference

Based on the SPM12 manual (533 pages). Focused on daily fMRI analysis workflow.

---

## Table of Contents

1. [Preprocessing Pipeline Overview](#1-preprocessing-pipeline-overview)
2. [Slice Timing](#2-slice-timing)
3. [Realign (Motion Correction)](#3-realign-motion-correction)
4. [Realign & Unwarp](#4-realign--unwarp)
5. [Coregister](#5-coregister)
6. [Segment](#6-segment)
7. [Normalise (Spatial Normalisation)](#7-normalise-spatial-normalisation)
8. [Smooth](#8-smooth)
9. [1st-Level fMRI Model Specification](#9-1st-level-fmri-model-specification)
10. [1st-Level Model Estimation](#10-1st-level-model-estimation)
11. [2nd-Level / Factorial Design Specification](#11-2nd-level--factorial-design-specification)
12. [Results / Inference](#12-results--inference)
13. [DARTEL](#13-dartel)
14. [Batch / Scripting](#14-batch--scripting)

---

## 1. Preprocessing Pipeline Overview

**Typical fMRI preprocessing order:**

```
Raw EPI → Slice Timing → Realign → Coregister (EPI → T1) → Segment (T1)
→ Normalise (apply to EPI & T1) → Smooth → 1st-level GLM
```

**Output filename prefixes (SPM12 defaults):**

| Prefix | Module | Meaning |
|--------|--------|---------|
| `a`    | Slice Timing | Slice-time corrected |
| `r`    | Realign (Reslice) | Realigned (motion corrected) |
| `u`    | Realign & Unwarp | Unwarped |
| `mean` | Realign | Mean EPI image |
| `rp_*` | Realign | Movement parameters (text file) |
| `c1` `c2` `c3` | Segment | Grey matter / White matter / CSF |
| `rc1` `rc2` | Segment | Dartel-imported tissue classes |
| `mwc1` | Segment | Modulated warped GM (for VBM) |
| `y_*` | Normalise / Segment | Forward deformation field |
| `w`    | Normalise (Write) | Warped (normalised) |
| `sw`   | Smooth after Normalise | Smoothed + normalised |

---

## 2. Slice Timing

**What it does:** Corrects differences in slice acquisition time within each volume. Each slice's time series is shifted (sinc-interpolation) so the data on every slice corresponds to the same point in time.

**Key parameters:**

| Parameter | Meaning | Tips |
|-----------|---------|------|
| **Number of Slices** | Slices per volume | Enter nslices (e.g., 66) |
| **TR** | Repetition time in seconds | e.g., 0.9 for fast TR |
| **TA** | TR - (TR/nslices) | Formula: `TR-(TR/nslices)`; can type equation |
| **Slice order** | Acquisition order vector | See table below |
| **Reference slice** | Which slice to align all others to | Usually middle slice |

**Slice order examples (bottom slice = 1):**

| Acquisition type | MATLAB expression |
|------------------|-------------------|
| Ascending (bottom first) | `[1:1:nslices]` |
| Descending (top first) | `[nslices:-1:1]` |
| Interleaved (bottom up) | `[1:2:nslices 2:2:nslices]` |
| Interleaved (top down) | `[nslices:-2:1, nslices-1:-2:1]` |

**Getting Siemens slice times from DICOM headers:**
```matlab
hdr = spm_dicom_headers('dicom.ima');
slice_times = hdr{1}.Private_0019_1029;
```
Note: slice ordering assumed foot-to-head. If not, enter: `TR - INTRASCAN_TIME - SLICE_TIMING_VECTOR`.

**Practical tips:**
- Slice timing is optional but recommended for event-related designs with TR > 1s.
- With very fast TR (e.g., 0.9s multiband), the benefit is smaller.
- Alternatively, skip slice timing and include temporal derivatives in the basis set (accounts for +/-1s timing shifts).
- The `a` prefix is prepended to corrected files.
- Use `Display` in SPM, move crosshairs to z=1 to see which slice is first in the file.

---

## 3. Realign (Motion Correction)

**What it does:** Within-subject rigid-body (6-parameter: 3 translations + 3 rotations) registration of fMRI time series. The first image in the list serves as reference.

**Modalities available:**
- **Realign: Estimate** -- Only estimates parameters (saves `rp_*.txt`)
- **Realign: Reslice** -- Only reslices using existing params
- **Realign: Estimate & Reslice** -- Both in one step

**Key parameters (Estimation Options):**

| Parameter | Default / Typical | Notes |
|-----------|-------------------|-------|
| **Quality** | 0.9 (0-1) | Trade-off; 1 = highest quality, slower |
| **Separation** | 4 mm | Sampling distance; smaller = more accurate, slower |
| **Smoothing (FWHM)** | 5 mm (fMRI) | 5 mm for fMRI, 7 mm for PET |
| **Num Passes** | Register to first (fMRI) | 2-pass "Register to mean" more accurate but 2x slower |
| **Interpolation** | 2nd degree B-spline | Higher degree = better but slower |
| **Wrapping** | No wrapping | For un-resliced MRI: wrap in Y (phase encode direction) |

**Key parameters (Reslice Options):**

| Parameter | Notes |
|-----------|-------|
| **Resliced images** | "All Images + Mean Image" is common (creates `mean` EPI) |
| **Interpolation** | B-spline recommended for fMRI; Fourier also available (rigid-body only) |
| **Masking** | Yes: sets voxels outside FOV to 0/NaN across whole time series |

**Output:**
- `r*.nii` -- Realigned images
- `mean*.nii` -- Mean EPI (if selected)
- `rp_*.txt` -- Movement parameters (6 columns per row, one row per volume)

**Practical tips:**
- Always check the `rp_*.txt` plots (translation in mm, rotation in degrees) as a quality check.
- Motion > 3mm translation or > 3deg rotation is often cause for exclusion.
- Include movement parameters as regressors in the 1st-level GLM (6 regressors, sometimes + derivatives).
- The reference scan doesn't have to be the first chronologically -- choose a "representative" one.

---

## 4. Realign & Unwarp

**What it does:** Combines motion correction with correction for susceptibility-by-movement interaction. EPI images have geometric distortions that change with head position. Unwarp models how distortions change with movement.

**When to use:** When you have significant motion (>1 deg rotation) AND field inhomogeneities (especially orbitofrontal cortex, anterior medial temporal lobes). Use is decreasing with modern scanners (fast gradients, SENSE, low field).

**Additional parameters (Unwarp Estimation):**

| Parameter | Default | Notes |
|-----------|---------|-------|
| **Basis Functions** | [12 12 *] | Number of basis functions per dimension |
| **Regularisation** | Medium / 1 | Smoothness constraint on estimated fields |
| **Jacobian deformations** | No | In theory good, in practice NOT recommended |
| **First-order effects** | [4 5] (Pitch & Roll) | Only out-of-plane rotations matter physically |
| **Second-order effects** | None | Rarely helpful |
| **Taylor expansion point** | Average | "Average" gives best variance reduction |

**Practical tips:**
- Check whether your scanner has small distortions (fast gradients, SENSE -> likely minimal benefit).
- Optional: supply a pre-calculated field map (`vdm*` file) for static distortion correction.
- When motion is minimal (<1 deg), Unwarp adds little value.
- Output prefix: `u`.

---

## 5. Coregister

**What it does:** Rigid-body (6-param) alignment between different image types within the same subject (e.g., mean EPI to T1 structural).

**Key parameters:**

| Parameter | Notes |
|-----------|-------|
| **Fixed Image** | The reference that stays in place (e.g., T1 structural) |
| **Moved Image** | The image moved to match fixed (e.g., mean EPI) |
| **Other Images** | Any images that should follow the moved image (e.g., all realigned EPI volumes) |
| **Objective Function** | For inter-modal (EPI->T1): Mutual Information, Normalised Mutual Information, or Entropy Correlation Coefficient. For within-modality: Normalised Cross Correlation |
| **Separation** | Can be a vector for coarse-to-fine: `[4 2]` |
| **Tolerances** | Stopping criteria for each parameter |
| **Histogram Smoothing** | Gaussian smoothing of joint histogram for smoother cost function |

**Practical tips:**
- Coreg does ONLY rigid alignment -- EPI distortions are not corrected by this.
- If EPI-to-T1 alignment is poor due to distortions, consider field map correction first.
- Use `Check Registration` (`Check Reg`) to visually verify alignment.
- A typical workflow: mean EPI (from realign) as moved image, T1 as fixed.
- Registration parameters are stored in image headers.

---

## 6. Segment

**What it does:** Unified segmentation + bias correction + spatial normalisation in a single generative model. Combines tissue classification, bias field estimation, and registration to tissue probability maps (TPM).

**Key parameters:**

### Data / Channels
| Parameter | Notes |
|-----------|-------|
| **Channel > Volumes** | T1 image(s) for segmentation |
| **Bias regularisation** | How much to penalise bias field (higher = less bias correction). Use "light" if data has little bias; "heavy" if very clean data. Default: very light |
| **Bias FWHM** | Smoothness of bias field (mm). Default: 60mm cut-off. Larger = smoother (faster) |
| **Save Bias Corrected** | Saves `m*.nii` (bias-corrected image) |

### Tissues (in order: GM, WM, CSF, bone, soft tissue, air)
| Parameter | Notes |
|-----------|-------|
| **Tissue probability map** | Use SPM's `TPM.nii` (6 classes) |
| **Num. Gaussians** | Typically 2 for GM, 2 for WM, 2 for CSF, 3 for bone, 4 for soft tissue, 2 for air |
| **Native Tissue** | Save `c1` (GM), `c2` (WM), `c3` (CSF) in native space |
| **Warped Tissue** | For VBM: save modulated warped (`mwc1`) and/or unmodulated warped (`wc1`) |
| **Dartel import** | Select "imported" (rc1, rc2) if planning to use DARTEL |

### Warping Parameters
| Parameter | Default / Notes |
|-----------|-----------------|
| **MRF Parameter** | 1 (controls cleanup strength; 0 = disable) |
| **Clean Up** | Light / Thorough. Removes eyeballs from CSF; set to "Light" or "Thorough" |
| **Warping Regularisation** | [0 0.001 0.5 0.05 0.2]. Higher = smoother deformations. Increase if warps look distorted |
| **Affine Regularisation** | ICBM (typical for MNI space templates); or "No regularisation" if already well-aligned |
| **Smoothness** | 0 mm for MRI; ~5 mm for PET |
| **Sampling distance** | 3 (smaller = more accurate but slower/more memory) |
| **Deformation Fields** | Forward (for MNI normalisation) and/or Inverse |
| **Voxel sizes** | e.g., [1.5 1.5 1.5] for normalised output |
| **Bounding box** | e.g., [-90 -126 -72; 90 90 108] (MNI typical) |

**Practical tips:**
- If you plan DARTEL, make sure to generate "imported" tissue class images (rc1, rc2) via the Native Tissue option.
- For VBM, save both native (`c1`) and modulated warped (`mwc1`) tissue classes.
- If segmentation produces poor results, check that the T1 is AC-PC aligned (use `Display`).
- Bias correction improves intensity uniformity and is the `m*` image.
- Forward deformation fields (`y_*.nii`) are used for spatial normalisation of functional images.

---

## 7. Normalise (Spatial Normalisation)

**What it does:** Warps images into standard MNI space using deformation fields. There are two approaches:

1. **Segment** (recommended) -- generates `y_*.nii` deformation fields directly
2. **Normalise: Estimate & Write** (older "vanilla" approach) -- uses template matching. Contains separate estimation and writing steps.

**The "vanilla" Normalise (not generally recommended for morphometry):**

| Parameter | Notes |
|-----------|-------|
| **Image to Align** | The image to match template to (used to estimate warp) |
| **Images to Write** | Any images in register with the aligned image (e.g., EPI volumes) |
| **Tissue probability map** | Template atlas for alignment |
| **Affine Regularisation** | ICBM / average-sized template |
| **Warping Regularisation** | ~1 (increase if warps look distorted) |
| **Smoothness** | 0 mm for MRI |
| **Sampling distance** | 3 |

### Normalise: Write (applying existing deformation fields)

| Parameter | Notes |
|-----------|-------|
| **Deformation Field** | The `y_*.nii` file from Segment |
| **Images to Write** | Images to warp to MNI |
| **Bounding box** | e.g., [-78 -112 -50; 78 76 85] (fMRI typical) |
| **Voxel sizes** | Isotropic, e.g., [2 2 2] for fMRI |
| **Interpolation** | B-spline (better quality) or Trilinear (OK for realigned fMRI) |
| **Filename Prefix** | `w` |

**Practical tips:**
- For modern SPM12, **Segment** is preferred over the old Normalise.
- Segment generates `y_*.nii` deformation fields during segmentation, which can then be applied via Normalise: Write.
- Always check alignment quality before normalising -- use `Check Reg`; misalignment > 3cm or 15 degrees needs manual pre-positioning with `Display`.
- The deformation field (`y_*.nii`) is 3-volume NIfTI encoding x,y,z coordinates in mm.

---

## 8. Smooth

**What it does:** Convolves images with a 3D Gaussian kernel. Increases signal-to-noise and accounts for residual inter-subject differences in anatomy.

**Key parameters:**

| Parameter | Notes |
|-----------|-------|
| **Images to smooth** | Select normalised (`w`) images |
| **FWHM** | 3 values in mm: [x y z]. For fMRI: typically 6-8 mm isotropic. For VBM: 8 mm. Higher = more blur |
| **Data Type** | SAME (preserves original data type) |
| **Implicit masking** | Yes preserves zero/NaN mask |
| **Filename prefix** | `s` |

**Practical tips:**
- Typical fMRI: FWHM = 2x voxel size or 6-8 mm (e.g., `[6 6 6]`).
- With DARTEL normalisation, can use slightly smaller kernels (e.g., 6 mm instead of 8 mm).
- Smoothing should be applied AFTER normalisation.
- Output: `sw*.nii`.

---

## 9. 1st-Level fMRI Model Specification

**What it does:** Builds the GLM design matrix for a single-subject fMRI analysis.

### Timing Parameters

| Parameter | Notes |
|-----------|-------|
| **Units for design** | Scans or seconds |
| **Interscan interval (TR)** | TR in seconds |
| **Microtime resolution** | Number of time-bins per scan. Don't change unless long TR |
| **Microtime onset** | First time-bin for resampling. `t0 = t/2` for middle-slice alignment after slice-timing correction |
| **Typical use** | If 24 slices, ref slice 12: set t=24, t0=12 |

### Data & Design

**Session parameters:**

| Field | Notes |
|-------|-------|
| **Scans** | All preprocessed fMRI volumes (usually smoothed, normalised: `sw*.nii`) |
| **Conditions** | Event/epoch onsets and durations |
| **Multiple conditions** | Load from `.mat` file with cell arrays: `names`, `onsets`, `durations` |
| **Regressors** | Additional columns (e.g., movement params). Single regressor or "Multiple regressors" from `.mat/.txt` |
| **High-pass filter** | Default cut-off: 128s. **Crucial**: check that experimental variance is NOT removed (use Review -> Explore) |

### Basis Functions

| Option | Notes |
|--------|-------|
| **Canonical HRF** | Default. Single basis function; allows t-contrasts for activations/deactivations |
| **Canonical + Time Derivative** | Accounts for +/- 1s peak variation |
| **Canonical + Time + Dispersion Derivatives** | "Informed basis set"; accounts for peak and width variation |
| **Fourier Set** | Window length + order |
| **FIR** | Window length + order; equivalent to selective averaging |

### Factorial Design (within 1st-level)

If your experiment has multiple factors (e.g., 2x3 design), specify factors here. SPM auto-generates contrasts for main effects and interactions.

**Rule:** The first factor's condition numbers change slowest.
- 2x3 design: conditions 1,2,3 (row 1) and 4,5,6 (row 2).
- Write down the contingency table to verify.

| Parameter | Notes |
|-----------|-------|
| **Factor > Name** | e.g., "Repetition" |
| **Factor > Levels** | e.g., 2 |
| **Model Interactions** | 1st order (linear, default) or 2nd order (Volterra for nonlinearities) |

### Global Normalisation

| Option | Notes |
|--------|-------|
| **None** (default for fMRI) | Session-specific grand mean scaling to 100 |
| **Scaling** | Each scan scaled to 100/global mean |

### Serial Correlations

| Option | Notes |
|--------|-------|
| **AR(1)** | Default. Accounts for autocorrelation using ReML |
| **None** | Ignore serial correlations |

**Practical tips:**
- Always use `Explore -> Session -> [regressor]` to check the frequency content of your regressor after high-pass filtering. The grey bar shows what's removed -- your regressor's signal should be outside it.
- Use "Multiple regressors" to load `rp_*.txt` for motion parameters.
- Check design orthogonality after specification.

---

## 10. 1st-Level Model Estimation

**What it does:** Estimates GLM parameters using Classical (ReML) or Bayesian (VB) approach.

**Methods:**

| Method | Notes |
|--------|-------|
| **Classical (ReML)** | Default. Requires spatially smoothed images. Uses Restricted Maximum Likelihood, AR(1) error model |
| **Bayesian 1st-level** | Variational Bayes. Can use unsmoothed images. Slower (~5x). Produces PPMs instead of SPMs |
| **Bayesian 2nd-level** | Requires prior Classical estimation. Uses Empirical Bayes with global shrinkage |

### Output Files (Classical)
- `beta_000k.nii` -- Estimated regression coefficients
- `ResMS.nii` -- Residual variance
- `mask.nii` -- Analysis mask
- `RPV.nii` -- Resels per voxel
- `con_000i.nii` -- Contrast images (if contrasts specified)
- `ess_000i.nii` -- Extra sum-of-squares for F-contrasts
- `SPM.mat` -- Updated with estimates

### Output Files (Bayesian)
- `Cbeta_000k.nii` -- Posterior mean of betas
- `SDbeta_000k.nii` -- Posterior standard deviations
- `con_000i.nii` + `con_sd_000i.nii` -- Contrast mean and SD
- `Sess1_AR_000p.nii` -- AR coefficients
- `Sess1_SDerror.nii` -- Error SD

**Practical tips:**
- For Classical: the images should be spatially smoothed *before* estimation.
- For Bayesian: no need to pre-smooth; but estimation is slower.
- Specify as many contrasts as possible *before* estimation when using Bayesian (post-hoc recomputation is approximate).

---

## 11. 2nd-Level / Factorial Design Specification

**What it does:** Group-level (random effects) analysis using contrast images from 1st-level models.

### Design Types

| Design | When to Use | Key Parameters |
|--------|-------------|----------------|
| **One-sample t-test** | One group, one condition | Select contrast images |
| **Two-sample t-test** | Two groups, one condition each | Group 1 scans, Group 2 scans; Independence (usually yes), Variance (unequal by default) |
| **Paired t-test** | Within-subject pairs | Pairs of scans [1,2] |
| **Multiple regression** | Continuous predictors | Scans + Covariates (with centering option) |
| **One-way ANOVA** | One factor, multiple levels | Cells (scan list per level); between-subject |
| **One-way ANOVA (within)** | Repeated measures, one factor | Subjects: each with multiple conditions |
| **Full factorial** | Multi-factorial, test ALL interactions | Factors (name, levels) + Cells; auto-generates contrasts |
| **Flexible factorial** | Multi-factorial, selective model | Factors + Subjects/Specify All + choose Main Effects & Interactions |

### Covariates

| Parameter | Notes |
|-----------|-------|
| **Vector** | Per subject (then per cell). Order must match design |
| **Name** | Descriptive name |
| **Interactions** | Can create covariate-by-factor interaction |
| **Centering** | Yes = subtract mean (more interpretable intercept). For group comparisons, centering by group may help in special cases |

### Masking
- **Threshold masking**: None / Absolute / Relative (proportion of global)
- **Implicit mask**: NaN or zero values excluded
- **Explicit mask**: Use an image mask (e.g., brain mask from segmentation)

### Global calculation (PET/VBM only, not 2nd-level fMRI)
- **Omit**: Skip global calculation
- **User**: Provide own global values vector
- **Mean**: Standard SPM procedure (mean voxel value)

### Key Tips for Common Designs

#### Two-sample t-test (e.g., patients vs controls)
- Select contrast images from each group.
- "Independence" = Yes (groups are independent).
- "Variance" = Unequal (default, conservative).
- Grand mean scaling / ANCOVA not used for 2nd-level fMRI.

#### Flexible factorial (e.g., Group x Condition)
- First factor must be "replication" (or "subject").
- Can specify "Subjects" mode (enter scans + conditions per subject) or "Specify All" (provide factor matrix I directly).
- Factor matrix I is nscan x 4: [replication, factor1_level, factor2_level, factor3_level].
- Add only the Main Effects and Interactions you need (not all are auto-generated as in Full Factorial).

---

## 12. Results / Inference

### Workflow

```
Results button -> Select SPM.mat -> Contrast Manager -> [Set masking] -> [Set thresholds] -> View
```

### Contrast Manager

| Item | Notes |
|------|-------|
| **t-contrast** | Tests a single directional hypothesis (e.g., `[1 0 0 ...]`) |
| **F-contrast** | Tests multiple hypotheses jointly (e.g., `eye(k)` for effects of interest) |
| **Contrast name** | Descriptive (e.g., "listening > rest") |
| **Contrast vector** | Enter values; green = estimable, red = not estimable |

### Masking Options

| Option | Notes |
|--------|-------|
| **None** | No masking |
| **Contrast (inclusive)** | Only voxels significant in mask contrast at p < threshold are included |
| **Contrast (exclusive)** | Voxels significant in mask contrast are EXCLUDED |
| **Image** | Use a binary image mask |
| Note | Masking does NOT affect p-values of target contrast; it only includes/excludes voxels |

### Thresholds

| Option | Meaning | Default |
|--------|---------|---------|
| **FWE** | Family-wise error correction (corrected for whole-brain) | p < 0.05 |
| **FDR** | False Discovery Rate | optional |
| **None** | Uncorrected voxel-level | p < 0.001 (but expect many false positives) |
| **Extent threshold (k)** | Minimum cluster size in voxels | 0 |

### Output Files Created
- `con_000i.nii` -- Contrast image (parameter estimate)
- `spmT_000i.nii` -- T-statistic image
- `spmF_000i.nii` -- F-statistic image

### Viewing Results

**MIP (Maximum Intensity Projection):**
- "Glass brain" showing activation in 3 ortho views.
- Surfable: right-click for menu, left-click drag cursor.

**Volume table (from "whole brain" button):**
- Columns: x,y,z (MNI), peak-level p (FWE/FWE/uncorrected), cluster-level p (FWE/uncorrected), set-level p.
- Surfable: click coordinates to move MIP cursor.

**Saving thresholded maps:**
- Use the "Save" button in the Interactive window.

**Plotting responses at a voxel (from "Plot" button):**
1. **Contrast estimates and 90% CI** -- Effect size bar plot
2. **Fitted responses** -- Adjusted data + fitted response (across time or scans)
3. **Event-related responses** -- Peri-stimulus time plot
4. **Parametric responses**
5. **Volterra kernels**

**Overlays (for figure generation):**
1. **Slices** -- Overlay on adjacent transaxial slices on a canonical/individual T1
2. **Sections** -- 3 intersecting ortho views; surfable
3. **Render** -- 3D volume rendering (requires surface extraction first)

---

## 13. DARTEL

**What it is:** Diffeomorphic Anatomical Registration Through Exponentiated Lie Algebra -- a high-quality inter-subject registration algorithm.

### DARTEL Workflow (for VBM)

```
Segment (generate rc1, rc2) -> Run Dartel (create Template) -> Normalise to MNI Space -> Smooth -> Stats
```

### Step 1: Initial Import (via Segment)

In the Segment module, under Native Tissue, select "imported" for GM and WM. This creates:
- `rc1*.nii` -- Grey matter (rigidly aligned for DARTEL)
- `rc2*.nii` -- White matter

### Step 2: Run Dartel (create Templates)

| Parameter | Notes |
|-----------|-------|
| **Images** | First set: all `rc1*` files; Second set: all `rc2*` files (same order) |
| **Template basename** | e.g., `Template` -- outputs `Template_0.nii`, `Template_1.nii`, etc. |
| **Regularisation Form** | Linear elasticity (default), Membrane energy, or Bending energy |
| **Outer Iterations** | Typically 6-8; each uses less regularisation for finer details |
| **Inner Iterations** | Gauss-Newton steps per outer iteration |
| **Reg params** | For linear elasticity: `[mu, lambda, id]`. Start with more regularisation, reduce later |
| **Time Steps** | Earlier: fewer (faster); later: ~64 for accuracy |
| **LM Regularisation** | Larger = more stable but slower |
| **Output** | Templates (increasingly crisp) + `u_rc1*.nii` flow fields |

**Typical settings:** Use defaults for first run. The procedure takes hours (a week for ~400 subjects).

### Step 3: Normalise to MNI Space

| Parameter | fMRI (typical) | VBM (typical) |
|-----------|----------------|----------------|
| **Dartel Template** | `Template_6.nii` (final template) | `Template_6.nii` |
| **Select according to** | Few Subjects | Many Subjects |
| **Voxel sizes** | [2 2 2] or [1.5 1.5 1.5] | [1.5 1.5 1.5] |
| **Bounding box** | NaN (default from template) | NaN |
| **Preserve** | **Preserve Concentrations** | **Preserve Amount** (modulation) |
| **Gaussian FWHM** | 6-8 mm | 8 mm |

- **Preserve Concentrations** (no modulation): For fMRI -- preserves signal intensity. Output: `sw*`.
- **Preserve Amount** (modulation): For VBM -- preserves total tissue amount. Output: `smwc1*`.

### DARTEL for fMRI (Detailed Workflow)

1. **Field map correction** (if available) for fMRI distortion
2. **Realign** (Estimate & Reslice) or Realign & Unwarp the fMRI
3. **Coregister** (mean EPI -> T1)
4. **Segment T1** with "imported" tissue classes (`rc1`, `rc2`)
5. **Run Dartel** (create Templates) using rc1 and rc2 from ALL subjects
6. **Normalise to MNI Space** with:
   - Preserve Concentrations
   - Select "Few Subjects" (each subject has functional images)
   - Flow field + images per subject
7. **Smooth** the normalised fMRI (optional, since Normalise to MNI includes smoothing)

### Existing Templates

To warp new subjects to an already-existing DARTEL template:
- Import tissue classes via Segment
- Use **Run Dartel (existing Templates)**: specify rc1, rc2, and the series of templates (Template_1 -> Template_6)
- This is faster than creating templates from scratch

### Warping Individual to Match Another

Use Deformations Utility to compose forward/backward flow fields:
```matlab
% Deformations -> Composition:
% 1. Dartel flow: Subject A flow field, Backward, 64 steps
% 2. Dartel flow: Subject B flow field, Forward, 64 steps
% 3. Identity: Base on Subject B's image (for voxel-for-voxel alignment)
% Output: Pullback -> Apply to Subject A's images
```
This is useful for transferring labels from one subject to another.

---

## 14. Batch / Scripting

### What is a Batch?

In matlabbatch (SPM12's batch system), each processing step is a "module". A batch describes which modules to run, in what order, with what dependencies.

**Advantages:**
- Full documentation of all parameters
- Reproducibility / reusability across subjects
- Unattended execution
- Multiple batches can run together
- Error reporting

### Batch Workflow

1. **Define study-specific input data** (TR, slice order, etc.)
2. **List necessary processing steps** (modules from SPM menus)
3. **Add modules** via Batch button in SPM menu
4. **Configure subject-independent data** (TR, slice timing params, smoothing FWHM, basis functions)
5. **Set data flow dependencies** (connect module outputs to inputs of downstream modules)
6. **Enter subject-specific data** (file paths, onsets)
7. **Save and run**

### Common Modules for fMRI Batch

| Module | SPM Menu Path |
|--------|---------------|
| Named Directory Selector | BasicIO -> File/Dir Ops -> Dir Ops -> Named Directory Selector |
| Change Directory | BasicIO -> File/Dir Ops -> Dir Ops -> Change Directory |
| Make Directory | BasicIO -> File/Dir Ops -> Dir Ops -> Make Directory |
| Realign: Estimate & Reslice | SPM -> Spatial -> Realign -> Realign: Estimate & Reslice |
| Slice Timing | SPM -> Temporal -> Slice Timing |
| Coregister: Estimate | SPM -> Spatial -> Coregister -> Coregister: Estimate |
| Segment | SPM -> Spatial -> Segment |
| Normalise: Write | SPM -> Spatial -> Normalise -> Normalise: Write |
| Smooth | SPM -> Spatial -> Smooth |
| fMRI model specification | SPM -> Stats -> fMRI model specification |
| Model estimation | SPM -> Stats -> Model estimation |
| Contrast Manager | SPM -> Stats -> Contrast Manager |
| Results Report | SPM -> Stats -> Results Report |

### Data Flow via Dependencies

The batch GUI supports "Dependency" selection: click a module's input field, select "Dependency", and choose from previously run modules' outputs.

**Example dependency chain:**
```
Named Directory Selector (subject dir)
  ├── Change Directory (-> subject dir)
  ├── Make Directory (-> subject dir)
  ├── Realign: Estimate & Reslice (raw EPI)
  │   ├── Slice Timing (-> resliced images)
  │   └── Coreg: Estimate (-> mean image as reference)
  │       └── ... (-> coregistered T1 for Segment)
  ├── Normalise: Write (-> warped EPI)
  └── Smooth (-> normalised EPI)
       └── fMRI model spec (-> smoothed images)
            └── Model estimation (-> SPM.mat)
                 └── Contrast manager (-> SPM.mat)
                      └── Results report (-> SPM.mat)
```

### Command-Line Interface

```matlab
% Initialize SPM for batch use
spm('defaults', 'fmri');
spm_jobman('initcfg');

% Run a batch job
spm_jobman('run', job);           % single job
spm_jobman('run', jobs, inputs);  % with input substitutions

% inputs is a cell array: inputs{inputIndex, runIndex}
% The batch system will fill <-X marked items from inputs
```

### Script Generation

From the Batch GUI: "File -> Save Batch and Script" generates a `.m` skeleton:

```matlab
% Auto-generated skeleton structure:
nrun = X;
jobfile = {fullfile(spm('dir'), 'man', 'batch', 'template.m')};
jobs = repmat(jobfile, 1, nrun);
inputs = cell(4, nrun);

for crun = 1:nrun
    inputs{1, crun} = MATLAB_CODE_TO_FILL_INPUT;  % Directory
    inputs{2, crun} = MATLAB_CODE_TO_FILL_INPUT;  % EPI files
    inputs{3, crun} = MATLAB_CODE_TO_FILL_INPUT;  % T1 file
    inputs{4, crun} = MATLAB_CODE_TO_FILL_INPUT;  % Conditions .mat
end

spm('defaults', 'fmri');
spm_jobman('run', jobs, inputs{:});
```

### Handling Multiple Sessions

Use `BasicIO -> Named File Selector` to specify files session-by-session, then `File Set Split` with an index vector to separate them back into individual sessions for downstream modules.

### Processing Multiple Subjects

1. Create a single-subject template batch (.m or .mat)
2. Load it multiple times (or use "Run Batch Jobs" from BasicIO)
3. Enter subject-specific data for each run
4. All subjects run together when "Run" is pressed

### Practical Tips for Batch
- Jobs are saved as `.mat` or `.m` files. `.m` files are editable text.
- The harvested job (`.m`) includes ALL parameter values -- this IS the full documentation.
- Use `edit -> Clear Value` to mark items as still requiring input (`<-X`).
- For template batches: enter everything that's constant across subjects first, leave subject-specific fields marked `<-X`.
- Error reports are saved as `.mat` files if a batch fails.

---

## Quick Reference: Common SPM Filename Prefixes

| Prefix | Module | Example |
|--------|--------|---------|
| a | Slice Timing | aswfM00223_016.nii |
| r | Realign (Reslice) | rswfM00223_016.nii |
| u | Realign & Unwarp | uswfM00223_016.nii |
| w | Normalise (Write) | wfM00223_016.nii |
| s | Smooth | swfM00223_016.nii |
| m | Segment bias-corrected | msM00223_016.nii |
| c1 | Segment GM | c1sM00223_016.nii |
| c2 | Segment WM | c2sM00223_016.nii |
| c3 | Segment CSF | c3sM00223_016.nii |
| rc1 | Dartel import GM | rc1sM00223_016.nii |
| rc2 | Dartel import WM | rc2sM00223_016.nii |
| mwc1 | Modulated warped GM | mwc1sM00223_016.nii |
| wc1 | Warped (unmodulated) GM | wc1sM00223_016.nii |
| y_ | Forward deformation | y_sM00223_016.nii |
| rp_ | Realignment params | rp_M00223_016.txt |
| beta_ | Regression coefs | beta_0001.nii |
| con_ | Contrast image | con_0001.nii |
| spmT_ | T-statistic image | spmT_0001.nii |
| spmF_ | F-statistic image | spmF_0001.nii |

## Quick Reference: Typical fMRI Preprocessing Batch Order

```
1. Named Directory Selector  (subject folder)
2. Change Directory           (-> subject folder)
3. Make Directory             (create "categorical" stats directory)
4. Realign: Estimate & Reslice (raw EPI)
5. Slice Timing               (realigned EPI)
6. Coregister: Estimate       (mean EPI -> T1)
7. Segment                    (T1, generate deformation field)
8. Normalise: Write           (apply deformation to slice-timed EPI)
9. Smooth                     (normalised EPI, FWHM [6 6 6])
10. fMRI model specification  (smoothed normalised EPI)
11. Model estimation
12. Contrast Manager
13. Results Report (optional)
```
