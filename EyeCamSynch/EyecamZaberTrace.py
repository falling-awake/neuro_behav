
import tifffile as tiff
import matplotlib.pyplot as plt
from matplotlib.widgets import PolygonSelector
from matplotlib.path import Path as MplPath
from pathlib import Path
import numpy as np
import cv2
import csv

# === CONFIG ===
# tiff_stack_path = r"E:\data\analysis_MG\240830_MG041__no_cam_MG\testvideo\240830_MG041_eyecam_short_from_start_0_500.tiff"
# roi_frame_index = 267  # Frame index from TIFF stack
# full_video_path = r"E:\data\eyecam\240830_MG041__no_cam_MG\run00_120711_06_allStim_visual_smooth_monocular_RI\240830_1_000001.avi"


# tiff_stack_path = r"E:\data\analysis_MG\240904_MG041_rewardTactile__no_cam_MG\testvideo\240904_MG041_eyecam_short_from_start.tiff"
# roi_frame_index = 1370  # Frame to draw ROI on (change this as needed)
# full_video_path = r"E:\data\eyecam\240904_MG041_rewardTactile__no_cam_MG\run00_154511_07_reward_tactile_smooth_monocular_learnCR\240904_1_000001.avi"


# tiff_stack_path = r"E:\data\analysis_MG\240730_MG042__no_cam_MG\testvideo\240730_MG042_eyecam_short_from_start.tiff"
# roi_frame_index = 280  # Frame to draw ROI on (change this as needed)
# full_video_path = r"E:\data\eyecam\240730_MG042__no_cam_MG\run00_144017_06_allStim_visual_smooth_monocular\240730_1_000001.avi"


# tiff_stack_path = r"E:\data\analysis_MG\240624_MG042_passive__no_cam_MG\testvideo\240624_MG042_eyecam_short_from_start.tiff"
# roi_frame_index = 50  # Frame to draw ROI on (change this as needed)
# full_video_path = r"E:\data\eyecam\240624_MG042_passive__no_cam_MG\run00_165813_00_allStim_passive_monocular\240624_1_000001.avi"


#tiff_stack_path = r"E:\data\analysis_MG\240621_MG041_passive__no_cam_MG\testvideo\240621_MG041_eyecam_short_from_start.tiff"
#roi_frame_index = 50  # Frame to draw ROI on (change this as needed)
#full_video_path = r"E:\data\eyecam\240621_MG041_passive__no_cam_MG\run00_184943_00_allStim_passive_monocular\240621_1_000001.avi"

#tiff_stack_path = r"E:\data\analysis_MG\240808_MG042_rewardTactile__no_cam_MG\testvideo\240808_MG042_eyecam_short_from_start.tiff"
#roi_frame_index = 276  # Frame to draw ROI on (change this as needed)
#full_video_path = r"E:\data\eyecam\240808_MG042_rewardTactile__no_cam_MG\run00_145303_07_reward_tactile_smooth_monocular\240808_1_000001.avi"

#tiff_stack_path =r"E:\data\analysis_MG\240112_MG025_passive_monocular__no_cam_MG\testvideo\240112_MG025_eyecam_short_from_start.tiff"
#roi_frame_index = 50
#full_video_path = r"E:\data\eyecam\240112_MG025_passive_monocular__no_cam_MG\run00_132713_00_allStim_passive_monocular\240112_4_000001.avi"

#tiff_stack_path =r"E:\data\analysis_MG\240220_MG025_rewardVisual__no_cam_MG\testvideo\240220_MG025_short_from_start.tiff"
#roi_frame_index = 50
#full_video_path = r"E:\data\eyecam\240220_MG025_rewardVisual__no_cam_MG\run00_155717_06_allStim_visual_smooth_monocular\240220_1_000001.avi"

tiff_stack_path = r"E:\data\analysis_MG\240907_MG041_cutWhiskers__no_cam_MG\testvideo\240907_MG041_short_from_start.tiff"
roi_frame_index = 50
full_video_path = r'\\10.86.0.69\nerfceph\boninlabwip2024\data\eyecam\240907_MG041_cutWhiskers__no_cam_MG\run00_103823_07_reward_tactile_smooth_monocular\240907_1_000001.avi'
output_csv = Path(tiff_stack_path).with_name("roi_mean_intensity.csv")
output_npy = Path(tiff_stack_path).with_name("roi_mean_intensity.npy")


# === LOAD STACK ===
stack = tiff.imread(tiff_stack_path)
h, w = stack.shape[1:]

# === DISPLAY SELECTED FRAME FOR ROI ===
fig_roi, ax_roi = plt.subplots()
img = ax_roi.imshow(stack[roi_frame_index], cmap='gray')
ax_roi.set_title(f'Draw ROI on Frame {roi_frame_index}')

roi_vertices = []

# === APPLY ROI MASK TO FULL AVI VIDEO ===
def apply_mask_to_full_video(mask):
    print("Applying mask to full video...")

    cap = cv2.VideoCapture(full_video_path)
    mean_intensities = []
    frame_idx = 0

    while True:
        ret, frame = cap.read()
        if not ret:
            break
        gray = cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)
        mean = gray[mask].mean()
        mean_intensities.append(mean)
        frame_idx += 1

    cap.release()
    print(f"Processed {len(mean_intensities)} frames from full video.")

    # Save to .csv
    with open(output_csv, 'w', newline='') as f:
        writer = csv.writer(f)
        writer.writerow(['Frame Index', 'Mean Intensity'])
        for i, val in enumerate(mean_intensities):
            writer.writerow([i, val])
    print(f"Saved intensity values to {output_csv}")

    # Save to .npy
    np.save(output_npy, np.array(mean_intensities))
    print(f"Saved raw data to {output_npy}")

    # Plot
    fig_full, ax_full = plt.subplots()
    ax_full.plot(mean_intensities, lw=1)
    ax_full.set_title("Mean Intensity in ROI (Full AVI Video)")
    ax_full.set_xlabel("Frame Index")
    ax_full.set_ylabel("Mean Intensity")
    plt.show()

# === CALLBACK FOR POLYGON SELECTION ===
def onselect(verts):
    global roi_vertices
    roi_vertices = verts
    print("ROI selected.")
    plt.close(fig_roi)

    # Generate ROI mask
    path = MplPath(verts)
    y, x = np.mgrid[:h, :w]
    coords = np.vstack((x.flatten(), y.flatten())).T
    mask = path.contains_points(coords).reshape(h, w)

    # Optional: Quick preview on TIFF stack
    mean_tiff = [frame[mask].mean() for frame in stack]
    fig_tiff, ax_tiff = plt.subplots()
    ax_tiff.plot(mean_tiff, marker='o')
    ax_tiff.set_title('Mean Intensity in ROI (TIFF Stack)')
    ax_tiff.set_xlabel('Frame Index')
    ax_tiff.set_ylabel('Mean Intensity')

    plt.show()

    # Apply to full video
    apply_mask_to_full_video(mask)

# === START POLYGON SELECTOR ===
selector = PolygonSelector(ax_roi, onselect, useblit=True, props=dict(color='r', linewidth=2, alpha=0.5))
plt.show()


