import struct, os, glob, json

def read_dicom_series_description(filepath):
    with open(filepath, 'rb') as f:
        data = f.read(5000)
    for i in range(0, len(data)-8, 2):
        if data[i:i+2] == b'\x08\x00' and data[i+2:i+4] == b'\x3e\x10':
            vr = data[i+4:i+6].decode('ascii', errors='replace')
            special_vrs = {'OB','OD','OF','OL','SQ','UC','UN','UR','UT'}
            if vr in special_vrs:
                length = struct.unpack('<I', data[i+8:i+12])[0]
                val_start = i + 12
            else:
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
                        return f"<binary>"
    return None

base = 'D:/MRI/data/fMRI/'
subjects = sorted(os.listdir(base))

all_data = {}

for subj in subjects:
    subj_path = os.path.join(base, subj)
    if not os.path.isdir(subj_path):
        continue
    
    subject_info = {"type": None, "sequences": []}
    
    # English-named subjects with direct sequence dirs
    if any(c.isascii() and c.isalpha() for c in subj) and '_' in subj and not subj.startswith('余'):
        subject_info["type"] = "English (direct sequence dirs)"
        seq_dirs = sorted(os.listdir(subj_path))
        for seq in seq_dirs:
            if os.path.isdir(os.path.join(subj_path, seq)):
                subject_info["sequences"].append(seq)
    elif subj == '徐默涵':
        subject_info["type"] = "Empty directory"
    elif subj in ('余淼淼weiwanc', '章琰', '黄吉', '黄章凯'):
        subject_info["type"] = "CD/DVD structure (DICOMDIR)"
        se_dir = os.path.join(subj_path, 'DICOM', 'PA0', 'ST0')
        if os.path.isdir(se_dir):
            se_dirs = sorted(glob.glob(os.path.join(se_dir, 'SE*')))
            for se in se_dirs:
                se_num = os.path.basename(se)
                im0 = os.path.join(se, 'IM0')
                desc = None
                if os.path.exists(im0):
                    desc = read_dicom_series_description(im0)
                file_count = len([f for f in os.listdir(se) if f.startswith('IM')])
                subject_info["sequences"].append({
                    "se": se_num, "description": desc, "files": file_count
                })
    elif subj in ('李诗颖', '段晓雅'):
        subject_info["type"] = "DICOM structure"
        se_dir = os.path.join(subj_path, 'DICOM', 'PA0', 'ST0')
        if os.path.isdir(se_dir):
            se_dirs = sorted(glob.glob(os.path.join(se_dir, 'SE*')))
            for se in se_dirs:
                se_num = os.path.basename(se)
                im0 = os.path.join(se, 'IM0')
                desc = None
                if os.path.exists(im0):
                    desc = read_dicom_series_description(im0)
                file_count = len([f for f in os.listdir(se) if f.startswith('IM')])
                subject_info["sequences"].append({
                    "se": se_num, "description": desc, "files": file_count
                })
    
    all_data[subj] = subject_info

# Write as JSON
with open('D:/MRI/fmri_sequences.json', 'w', encoding='utf-8') as f:
    json.dump(all_data, f, ensure_ascii=False, indent=2)

print("Done. JSON written to D:/MRI/fmri_sequences.json")

# Also print summary
for subj, info in all_data.items():
    print(f"\n{'='*60}")
    print(f"被试: {subj}")
    print(f"类型: {info['type']}")
    if info['sequences'] and isinstance(info['sequences'][0], dict):
        for seq in info['sequences']:
            desc = seq['description'] if seq['description'] else '<unknown>'
            print(f"  {seq['se']}: {desc} ({seq['files']} files)")
    elif info['sequences'] and isinstance(info['sequences'][0], str):
        for seq in info['sequences']:
            print(f"  {seq}")
    else:
        print("  (空)")

