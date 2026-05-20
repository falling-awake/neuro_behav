
import tifffile as tiff
import matplotlib.pyplot as plt
from matplotlib.widgets import PolygonSelector
from matplotlib.path import Path
import numpy as np

# Load TIFF stack
# ------------MG041--------
tiff_stack_path = r"E:\data\analysis_MG\240830_MG041__no_cam_MG\testvideo\240830_MG041_eyecam_short_from_start_0_500.tiff"
roi_frame_index = 267  # Frame to draw ROI on (change this as needed)

tiff_stack_path = r"E:\data\analysis_MG\240904_MG041_rewardTactile__no_cam_MG\testvideo\240904_MG041_eyecam_short_from_start.tiff"
roi_frame_index = 1370  # Frame to draw ROI on (change this as needed)

tiff_stack_path = r"E:\data\analysis_MG\240730_MG042__no_cam_MG\testvideo\240730_MG042_eyecam_short_from_start.tiff"
roi_frame_index = 280  # Frame to draw ROI on (change this as needed)

tiff_stack_path = r"E:\data\analysis_MG\240624_MG042_passive__no_cam_MG\testvideo\240624_MG042_eyecam_short_from_start.tiff"
roi_frame_index = 50  # Frame to draw ROI on (change this as needed)

outputiff_stack_path = r"E:\data\analysis_MG\240621_MG041_passive__no_cam_MG\testvideo\240621_MG041_eyecam_short_from_start.tiff"
roi_frame_index = 50  # Frame to draw ROI on (change this as needed)


# === LOAD STACK ===
stack = tiff.imread(tiff_stack_path)
h, w = stack.shape[1:]

# === DISPLAY SELECTED FRAME FOR ROI ===
fig_roi, ax_roi = plt.subplots()
img = ax_roi.imshow(stack[roi_frame_index], cmap='gray')
ax_roi.set_title(f'Draw ROI on Frame {roi_frame_index}')

roi_vertices = []

# === CALLBACK FOR POLYGON SELECTION ===
def onselect(verts):
    global roi_vertices
    roi_vertices = verts
    print("ROI selected. Computing mean intensities...")
    plt.close(fig_roi)  # Close ROI window once selection is done

    # Generate ROI mask
    path = Path(verts)
    y, x = np.mgrid[:h, :w]
    coords = np.vstack((x.flatten(), y.flatten())).T
    mask = path.contains_points(coords).reshape(h, w)

    # Compute mean intensity in ROI across all frames
    mean_intensities = [frame[mask].mean() for frame in stack]

    # Plot the intensity trace
    fig_trace, ax_trace = plt.subplots()
    ax_trace.plot(mean_intensities, marker='o')
    ax_trace.set_title('Mean Intensity in ROI Across Frames')
    ax_trace.set_xlabel('Frame Index')
    ax_trace.set_ylabel('Mean Intensity')
    plt.show()
   
    

selector = PolygonSelector(ax_roi, onselect, useblit=True, props=dict(color='r', linewidth=2, alpha=0.5))
plt.show()


