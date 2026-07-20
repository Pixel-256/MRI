import struct, os, glob

def read_dicom_series_description(filepath):
    """Read SeriesDescription (0008,103E) from a DICOM file."""
    with open(filepath, 'rb') as f:
        data = f.read(5000)
    
    # Try to find tag (0008,103E)
    for i in range(0, len(data)-8, 2):
        if data[i:i+2] == b'\x08\x00' and data[i+2:i+4] == b'\x3e\x10':
            vr = data[i+4:i+6].decode('ascii', errors='replace')
            
            # Determine length format based on VR
            special_vrs = {'OB','OD','OF','OL','SQ','UC','UN','UR','UT'}
            if vr in special_vrs:
                # 2 reserved bytes + 4-byte length
                length = struct.unpack('<I', data[i+8:i+12])[0]
                val_start = i + 12
            else:
                # 2-byte length
                length = struct.unpack('<H', data[i+6:i+8])[0]
                val_start = i + 8
            
            if length > 0 and length < 200:
                val = data[val_start:val_start+length]
                try:
                    return val.decode('utf-8').strip('\x00').strip()
                except:
                    try:
                        return val.decode('latin-1').strip('\x00').strip()
                    except:
                        return f"<binary:{val[:20].hex()}>"
    return None

def get_se_info(subject_dir):
    """Extract series info from DICOM/PA0/ST0/SE* structure."""
    results = {}
    se_dirs = sorted(glob.glob(os.path.join(subject_dir, 'DICOM', 'PA0', 'ST0', 'SE*')))
    for se in se_dirs:
        se_num = os.path.basename(se)
        # Try IM0 first (the first image file)
        im0 = os.path.join(se, 'IM0')
        if os.path.exists(im0):
            desc = read_dicom_series_description(im0)
            file_count = len([f for f in os.listdir(se) if f.startswith('IM')])
            results[se_num] = (desc, file_count)
    return results

# Get all subject directories
base = 'D:/MRI/data/fMRI/'
subjects = sorted(os.listdir(base))

for subj in subjects:
    subj_path = os.path.join(base, subj)
    if not os.path.isdir(subj_path):
        continue
    
    print(f"\n{'='*60}")
    print(f"被试: {subj}")
    print(f"{'='*60}")
    
    # Check structure type
    if subj in ('徐默涵',):
        print("  目录为空")
        continue
    
    if subj in ('余淼淼weiwanc', '章琰', '黄吉', '黄章凯'):
        print("  CD/DVD 光盘结构 (AUTORUN, DICOMDIR, IHE_PDI)")
        # Check for DICOM/PA0/ST0
        se_info = get_se_info(subj_path)
        if se_info:
            for se_num, (desc, count) in sorted(se_info.items()):
                desc_str = desc if desc else "<unknown>"
                print(f"  {se_num}: {desc_str} ({count} files)")
        else:
            # Maybe DICOM at top level?
            if os.path.isdir(os.path.join(subj_path, 'DICOM')):
                print("  包含 DICOM 目录")
            else:
                print("  无 DICOM 子目录")
        continue
    
    if subj in ('李诗颖', '段晓雅'):
        se_info = get_se_info(subj_path)
        for se_num, (desc, count) in sorted(se_info.items()):
            desc_str = desc if desc else "<unknown>"
            print(f"  {se_num}: {desc_str} ({count} files)")
        continue
    
    # English-named subjects with sequence directories
    seq_dirs = sorted(os.listdir(subj_path))
    for seq in seq_dirs:
        seq_path = os.path.join(subj_path, seq)
        if not os.path.isdir(seq_path):
            continue
        print(f"  {seq}")

