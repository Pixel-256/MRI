# BrainNet Viewer Manual 1.42 — Practical Summary

## 1. Supported File Formats

| Format | Extension | Description |
|--------|-----------|-------------|
| **Surface** | `.nv` | ASCII text — brain mesh vertices + triangles. Built-in templates in `.\Data\SurfTemplate\` (ICBM152, Colin27, separate hemispheres). Also supports FreeSurfer `.pial` and BrainVISA `.mesh` directly. |
| **Node** | `.node` | ASCII text, 6-column table — one row per ROI/node |
| **Edge** | `.edge` | ASCII text, N×N connectivity matrix (weighted or binarized); dimensions must match # of nodes |
| **Volume** | `.nii` or `.img`/`.hdr` | NIfTI format (T-map, Z-map, atlas, etc.). Also accepts a text file with an n×1 vector (n = vertex count, 81924 for ICBM whole brain). |

---

## 2. Node File Format (`.node`) — Exactly 6 Columns

| Column | Content | Description |
|--------|---------|-------------|
| 1 | X coordinate | MNI space (e.g., -45) |
| 2 | Y coordinate | MNI space (e.g., -19) |
| 3 | Z coordinate | MNI space (e.g., 38) |
| 4 | Color | Node color index OR modular assignment (e.g., 1, 2, 3... for different modules) OR any continuous value to map via colormap |
| 5 | Size | Node radius value (e.g., nodal degree, centrality, T-value) |
| 6 | Label | Node label text. Use a single hyphen `-` for no label |

**Example rows (from AAL90):**
```
-45  -19  38   1   0.8245  Precentral_L
 42  -14  53   1   0.6578  Precentral_R
...
```

**Notes:**
- Column 4 can hold **modular labels** (1, 2, 3...) for modular coloring, or continuous values for colormap display.
- Column 5 can hold any quantitative measure (degree, centrality, T-value) to scale node size.
- Column 6: `-` means no label shown.
- Files can be created/edited in any text editor or Excel.

---

## 3. Edge File Format (`.edge`)

- A plain-text **N×N matrix** (rows and columns correspond to nodes in the node file).
- Values represent connectivity strength (correlation, covariance, etc.).
- Can be **weighted** (continuous values) or **binarized** (0/1).
- **Zero (0)** is treated as "no edge" — not drawn.
- In **undirected mode**, only the upper triangle is used.
- Only nonzero edges are drawn; for weighted matrices you **must set a threshold** or it will draw every connection (very slow).

**Example (binarized, 5×5):**
```
0  1  0  0  1
1  0  1  0  0
0  1  0  1  0
0  0  1  0  1
1  0  0  1  0
```

---

## 4. Loading and Visualizing a Volume File (NIfTI)

### Load File Dialog
1. Click **Load File** button on toolbar or **File > Load File** from the menu.
2. In the dialog, there are four input fields:

| Field | What to load |
|-------|-------------|
| **Surface file** | Browse → select a `.nv` surface template (e.g., `BrainMesh_ICBM152.nv`) |
| **Data file (node)** | Browse → select a `.node` file (optional) |
| **Edge file** | Browse → select a `.edge` file (optional) |
| **Volume file** | Browse → select a NIfTI file (`.nii` or `.img`/`.hdr` pair) |

### Volume Mapping Pipeline
The software maps vertex coordinates on the brain surface to voxels in the image file, assigning each vertex a value from the volume. Supported combinations:
- Surface + Volume (volume mapped to surface)
- Surface + Volume + Node
- Surface + Volume + Node + Edge
- Surface + Volume (for ROI cluster drawing)

### Key Volume Panel Settings
In the **Option panel > Volume**:

- **Type Selection**: Choose between "Volume Mapping" or "ROI Drawing"
- **Display**: `Positive & Negative` / `Positive only` / `Negative only`
- **Positive/Negative Range**: Set colorbar bounds (left box = near-zero, right box = far-from-zero values)
- **Color for Null**: Color for voxels below threshold
- **Colormap**: 24 built-in colormaps available
- **Map algorithm** (8 options):
  - `Nearest Voxel` — fastest; good for atlases/masks
  - `Average Vertex` — nearest voxel, then average across neighbor vertices (slow)
  - `Average Voxel` — average of nearest voxel + its neighbors
  - `Gaussian` — convolve volume with Gaussian kernel first
  - `Interpolated` — trilinear interpolation
  - `Maximum Voxel` / `Minimum Voxel` / `Extremum Voxel`

---

## 5. Key Parameter Settings

### Layout Panel
| Option | Description |
|--------|-------------|
| **Single View** | One brain: Sagittal / Axial / Coronal / Custom (azimuth, elevation) |
| **Medium View** | 4 brains: lateral + medial of each hemisphere |
| **Full View** | 6 brains (left, top, front, right, bottom, back) or 8 brains (if hemispheres separable) |

### Global Panel
| Setting | Options |
|---------|---------|
| Background Color | Right-click color square to change |
| Object Material | Shiny / **Dull** (default) / Metal / Custom |
| Shading | Flat (atlas) / Faceted / **Interp** (continuous data) |
| Lighting | Flat / Gouraud / **Phong** (default) / None |
| Light Direction | Headlight / **Right** (default) / Left |
| Renderer | **OpenGL** (default) / zbuffer |
| Graph Detail | **High** (default) / Moderate / Low |

### Surface Panel
- **Color**: Right-click color square
- **Opacity**: Slider 0–1
- **Double Brain**: Show two brains side-by-side (for comparing two timepoints)

### Node Panel
| Control | Options |
|---------|---------|
| Draw nodes | All / threshold by color or size |
| Labels | All / None / threshold; Font... button |
| Size | **Value** (Auto for radius 2–7, or Raw) / **Equal** fixed size; Scale factor 0.1–10 |
| Color | **Same** / **Colormap** (13 options) / **Modular** (max 21 modules) / **Threshold** (binarize) |

### Edge Panel
| Control | Options |
|---------|---------|
| Draw edges | All / **Threshold** (by value or sparsity) / Absolute / Inter-hemi / Directed |
| Size | **Value** (Auto for radius 0.3–1.5, or Raw) / **Equal** fixed; Scale 0.1–10 |
| Color | **Same** / **Colormap** / **Threshold** / **Length** (Euclidean dist, 0–100 mm) / **Nodal module** / Absolute |

### Volume Panel (mapping)
| Setting | Options |
|---------|---------|
| Display | Positive & Negative / Positive only / Negative only |
| Colormap | 24 kinds (including custom) |
| Map algorithm | 8 options (Nearest Voxel recommended for atlases) |

### Image Panel
- **Width / Height**: Set in pixels (screen) or cm/inch (print)
- **Resolution**: DPI setting

---

## 6. Saving Output Images

### GUI Method
1. **File > Save Image** (or click the Save button on the toolbar)
2. Supported formats: **TIFF, BMP, EPS, JPEG, PNG**
3. Adjust size/DPI beforehand in **Option panel > Image**

### Movie Export
- **File > Save Movie**: 12-second, 30 FPS, 735×534 AVI file with clockwise rotation (1 degree/frame)
- Only works in **Single View** layout
- Takes ~10 minutes

### Command-Line Batch Export
```matlab
% Basic: surface + node with defaults
BrainNet_MapCfg('BrainMesh_ICBM152.nv', 'Node_AAL90.node');

% Volume mapping with saved config
BrainNet_MapCfg('BrainMesh_ICBM152_smoothed.nv', 'OneSample_T.nii', 'Cfg.mat');

% Export image by adding filename with extension
BrainNet_MapCfg('Node_AAL90.node', 'Edge_AAL90_Binary.edge', 'Net.jpg');
```
- The last argument determines output: `.jpg`, `.tif`, `.bmp`, `.eps`, `.png`
- File order is interchangeable; combinations follow same rules as GUI

### Command-Line Function Signature
```matlab
BrainNet_MapCfg(filename1, filename2, ...);
```
Where filenames can be any mix of surface (.nv), node (.node), edge (.edge), volume (.nii), configuration (.mat), or output image (with extension).

---

## Quick Reference: File Combination Types

| # | Files loaded | Result |
|---|-------------|--------|
| 1 | Surface only | Plain brain surface |
| 2 | Nodes only | Scattered dots |
| 3 | Surface + Nodes | Nodes on brain |
| 4 | Nodes + Edges | Connectome without surface |
| 5 | Surface + Nodes + Edges | Full connectome on brain |
| 6 | Surface + Volume | Volume data mapped to surface |
| 7 | Surface + Volume + Nodes | Volume + scatter on surface |
| 8 | Surface + Volume + Nodes + Edges | Everything |
| 9 | Surface + Volume (ROI mode) | ROI clusters rendered as 3D volumes |

---

*Source: BrainNet Viewer Manual v1.42 (Xia et al., 2013, PLoS ONE 8: e68910).*
