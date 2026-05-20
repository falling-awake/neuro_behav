import tifffile as tiff
import matplotlib.pyplot as plt
from matplotlib.widgets import Slider, TextBox
import numpy as np

# Load TIFF stack
#tiff_stack_path = r'E:\data\user\asli\widefiled setup test-20250430T064657Z-1-001\widefiled setup test\250422_test__no_cam_MG\run01_140432_03_circling_patch_checkercalcium\250422_3_000001.tiff'
tiff_stack_path = r"E:\data\analysis_MG\240830_MG041__no_cam_MG\testvideo\240830_MG041_eyecam_short_from_start.tiff"

stack = tiff.imread(tiff_stack_path)

# Set up plot
fig, ax = plt.subplots()
plt.subplots_adjust(bottom=0.35)  # More space for both slider and textbox
img_disp = ax.imshow(stack[0], cmap='gray')
title = ax.set_title(f'Frame 0 / {len(stack) - 1}')

# Slider
ax_slider = plt.axes([0.2, 0.15, 0.6, 0.03])
slider = Slider(ax_slider, 'Frame', 0, len(stack) - 1, valinit=0, valstep=1)

# Text box for direct frame entry
ax_textbox = plt.axes([0.4, 0.05, 0.2, 0.05])
textbox = TextBox(ax_textbox, 'Go to Frame:', initial='0')

def update_frame(index):
    index = int(index)
    index = max(0, min(index, len(stack) - 1))  # Clamp to valid range
    img_disp.set_data(stack[index])
    title.set_text(f'Frame {index} / {len(stack) - 1}')
    slider.set_val(index)
    fig.canvas.draw_idle()

# When slider moves
slider.on_changed(lambda val: update_frame(int(val)))

# When text box changes
def submit(text):
    try:
        update_frame(int(text))
    except ValueError:
        print("Please enter a valid integer.")

textbox.on_submit(submit)

plt.show()

