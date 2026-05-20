import os
import copy
import time
from itertools import product
from glob import glob
from typing import Optional

import numpy as np
import pandas as pd

import sys
# !{sys.executable} -m pip install plotly

import plotly.express as px
import plotly.offline as pyo
import plotly.graph_objs as go
from plotly.subplots import make_subplots
import plotly.io as pio

from sklearn.cluster import KMeans
from sklearn import metrics
from scipy.spatial.distance import cdist

import cv2
from IPython.display import clear_output

from scipy.spatial.distance import pdist

LOW_LIKELIHOOD_THRESHOLD = 0.2

def find_consecutive_ones(binary_array):
    counts = []
    indices = []
    current_count = 0
    start_idx = None
    
    for idx, value in enumerate(binary_array):
        if value == 1:
            if current_count == 0:
                start_idx = idx  # Start of a new sequence of 1's
            current_count += 1
        else:
            if current_count > 0:
                counts.append(current_count)  # Add the count of consecutive 1's
                indices.append([start_idx, idx - 1])  # Add the start and end indices
            current_count = 0  # Reset for next sequence of 1's
    
    # If the sequence ends with 1's, add it as well
    if current_count > 0:
        counts.append(current_count)
        indices.append([start_idx, len(binary_array) - 1])
    
    return counts, indices


# Step 2: Compute Finger Distance Stats
def compute_finger_distance_stats(finger_data):
    """Computes mean and std deviation of distances between fingers from high-confidence data."""
    if len(finger_data) < 2:  # Fix: Ensure at least two points for distance calculation
        return pd.Series({'mean_dist': np.nan, 'std_dist': np.nan})

    # Compute pairwise distances between fingers
    coords = finger_data[['x', 'y']].values
    distances = pdist(coords)  # Compute all pairwise distances

    return pd.Series({'mean_dist': np.mean(distances), 'std_dist': np.std(distances)})




def correct_outlier_fingers(frame_data, mean_distance, std_distance):
    # Ensure we have all four fingers in the frame
    # if len(frame_data) != 4:
    #     return frame_data

    # Remove NaN rows to avoid errors
    frame_data = frame_data.dropna(subset=['x', 'y'])
    # Ensure at least two valid points for distance calculation
    if len(frame_data) < 2:
        return frame_data  # No correction possible if we have fewer than 2 points

    # Compute pairwise distances
    coords = frame_data[['x', 'y']].values
    if len(coords) > 1:
        distances = pdist(coords)
    else:
        return frame_data  # Skip correction if we don't have enough points

    # Check if any distance is an outlier
    for i, row in frame_data.iterrows():
        other_fingers = frame_data.drop(index=i)  # Remove current finger
        other_coords = other_fingers[['x', 'y']].astype(float).values
        finger_coords = row[['x', 'y']].astype(float).to_numpy().reshape(1,-1)
        if len(other_coords) < 1:
            continue  # Skip if there are no other points

        # Compute distances of current finger to others
        dist_to_others = np.linalg.norm(other_coords - finger_coords, axis=1)
        avg_dist_to_others = np.mean(dist_to_others)  # Mean distance to other fingers

        # If distance exceeds (mean ± 2*std deviation), correct it
        if abs(avg_dist_to_others - mean_distance) > 2 * std_distance:
            # Replace (x, y) with the average of the other three fingers
            print(f'Finger at index {i} has been corrected')
            frame_data.at[i, 'x'] = other_fingers['x'].mean()
            frame_data.at[i, 'y'] = other_fingers['y'].mean()

    return frame_data

def correct_outlier_fingers_fast(frame_data, mean_distance, std_distance):
    frame_data = frame_data.dropna(subset=['x', 'y'])
    if len(frame_data) < 2:
        return frame_data

    coords = frame_data[['x', 'y']].to_numpy()
    n_points = len(coords)
    
    dmat = np.linalg.norm(coords[:, None, :] - coords[None, :, :], axis=-1)

    for i in range(n_points):
        dist_to_others = np.delete(dmat[i], i)
        avg_dist_to_others = np.mean(dist_to_others)
        
        if abs(avg_dist_to_others - mean_distance) > 2 * std_distance:
            other_coords = np.delete(coords, i, axis=0)
            mean_other = np.mean(other_coords, axis=0)
            frame_data.at[frame_data.index[i], 'x'] = mean_other[0]
            frame_data.at[frame_data.index[i], 'y'] = mean_other[1]
            print(f'Corrected finger at index {frame_data.index[i]}')

    return frame_data

def get_video_fps(video_path):
    cap = cv2.VideoCapture(video_path)
    if not cap.isOpened():
        print("Error: Couldn't open the video.")
        return None

    fps = cap.get(cv2.CAP_PROP_FPS)
    cap.release()
    return fps

def get_plot_df(df, scorer, selected_markers):
    arr_x = df.loc[:, (scorer, selected_markers, "x")].values
    arr_y = df.loc[:, (scorer, selected_markers, "y")].values
    likelihood = df.loc[:, (scorer, selected_markers, "likelihood")].values
    bps_col = selected_markers * len(df) 
    frame_col = sorted(list(range(len(df))) * len(selected_markers))

    # Flatten arrays and create DataFrame
    plot_df = pd.DataFrame({
        "x": np.reshape(arr_x, (arr_x.shape[0] * arr_x.shape[1])).T, 
        "y": np.reshape(arr_y, (arr_y.shape[0] * arr_y.shape[1])).T,
        "likelihood": np.reshape(likelihood, (likelihood.shape[0] * likelihood.shape[1])).T,
        "bp": bps_col,
        "frame": frame_col
    })
    return plot_df

def get_centroid(plot_df, selected_markers):
    xy_avg = plot_df.loc[plot_df['bp'].isin(selected_markers), :].groupby('frame')[['x', 'y']].mean()
    x_centroid, y_centroid = xy_avg.x.mean(), xy_avg.y.mean()
    return x_centroid, y_centroid

def get_xy_std(plot_df, selected_markers):
    xy_avg = plot_df.loc[plot_df['bp'].isin(selected_markers), :].groupby('frame')[['x', 'y']].mean()
    std_x, std_y = xy_avg.x.std(), xy_avg.y.std()
    return std_x, std_y

def calculate_coherence(directions, mean_direction):
    angular_diff = np.sin(directions - mean_direction)**2
    coherence = 1 - np.mean(angular_diff)
    return coherence

def load_frame(video_path, frame_index):
    cap = cv2.VideoCapture(video_path)
    cap.set(cv2.CAP_PROP_POS_FRAMES, frame_index)  
    ret, frame = cap.read()
    if ret:
        frame_rgb = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB) 
        cap.release()
        return frame_rgb  
    cap.release()
    return None

def adjust_low_confidence(frame_data):
    low_confidence_fingers = frame_data[frame_data['likelihood'] < LOW_LIKELIHOOD_THRESHOLD]

    # Only proceed if exactly one finger has low confidence
    if len(low_confidence_fingers) == 1:
        high_confidence_fingers = frame_data[frame_data['likelihood'] >= LOW_LIKELIHOOD_THRESHOLD]

        if len(high_confidence_fingers) >= 1:  # Ensure we have other fingers for averaging
            # Compute mean x, y, and likelihood from high-confidence fingers
            mean_x = high_confidence_fingers['x'].mean()
            mean_y = high_confidence_fingers['y'].mean()
            mean_likelihood = high_confidence_fingers['likelihood'].mean()

            # Overwrite the low-confidence finger's values
            idx = low_confidence_fingers.index[0]  # Get index of the low-confidence row
            frame_data.at[idx, 'x'] = mean_x
            frame_data.at[idx, 'y'] = mean_y
            frame_data.at[idx, 'likelihood'] = mean_likelihood

    return frame_data


dlc_files = [r"\\10.86.0.69\nerfceph\boninlabwip2024\data\facecam\240906_MG030_rewardTactile__no_cam_MG\2024-09-06_14-58-59DLC_resnet50_MultiSense_behaviourSep18shuffle1_300000.h5",
            r"\\10.86.0.69\nerfceph\boninlabwip2024\data\facecam\240415_MP003_passive_monocular__no_cam_MG\2024-04-15_12-18-31DLC_resnet50_MultiSense_behaviourSep18shuffle1_300000.h5",
            r"\\10.86.0.69\nerfceph\boninlabwip2024\data\facecam\240823_MP003__no_cam_MG\2024-08-23_15-51-15DLC_resnet50_MultiSense_behaviourSep18shuffle1_300000.h5",
            r"\\10.86.0.69\nerfceph\boninlabwip2024\data\facecam\240830_MP003_rewardTactile__no_cam_MG\2024-08-30_14-05-22DLC_resnet50_MultiSense_behaviourSep18shuffle1_300000.h5",
            r"\\10.86.0.69\nerfceph\boninlabwip2024\data\facecam\240902_MP003_rewardTactile__no_cam_MG\2024-09-02_14-23-07DLC_resnet50_MultiSense_behaviourSep18shuffle1_300000.h5",
            r"\\10.86.0.69\nerfceph\boninlabwip2024\data\facecam\240906_MG030_rewardTactile__no_cam_MG\2024-09-06_14-58-59DLC_resnet50_MultiSense_behaviourSep18shuffle1_300000.h5",
            r"\\10.86.0.69\nerfceph\boninlabwip2024\data\facecam\240907_MG030_cutWhiskers__no_cam_MG\2024-09-07_12-31-51DLC_resnet50_MultiSense_behaviourSep18shuffle1_300000.h5",
            r"\\10.86.0.69\nerfceph\boninlabwip2024\data\facecam\240907_MG041_cutWhiskers__no_cam_MG\2024-09-07_10-38-20DLC_resnet50_MultiSense_behaviourSep18shuffle1_300000.h5"
        ]

video_paths = [r"\\10.86.0.69\nerfceph\boninlabwip2024\data\facecam\240906_MG030_rewardTactile__no_cam_MG\2024-09-06_14-58-59.mp4",
               r"\\10.86.0.69\nerfceph\boninlabwip2024\data\facecam\240415_MP003_passive_monocular__no_cam_MG\2024-04-15_12-18-31.mp4",
               r"\\10.86.0.69\nerfceph\boninlabwip2024\data\facecam\240823_MP003__no_cam_MG\2024-08-23_15-51-15.mp4",
               r"\\10.86.0.69\nerfceph\boninlabwip2024\data\facecam\240830_MP003_rewardTactile__no_cam_MG\2024-08-30_14-05-22.mp4",
               r"\\10.86.0.69\nerfceph\boninlabwip2024\data\facecam\240902_MP003_rewardTactile__no_cam_MG\2024-09-02_14-23-07.mp4",
               r"\\10.86.0.69\nerfceph\boninlabwip2024\data\facecam\240906_MG030_rewardTactile__no_cam_MG\2024-09-06_14-58-59.mp4",
               r"\\10.86.0.69\nerfceph\boninlabwip2024\data\facecam\240907_MG030_cutWhiskers__no_cam_MG\2024-09-07_12-31-51.mp4",
               r"\\10.86.0.69\nerfceph\boninlabwip2024\data\facecam\240907_MG041_cutWhiskers__no_cam_MG\2024-09-07_10-38-20.mp4"
        ]


for i in range(len(dlc_files)):
    dlc_file = dlc_files[i]
    video_path = video_paths[i]
    df = pd.read_hdf(dlc_file)

    scorer = df.columns.levels[0][0]
    markers = df.columns.levels[1].to_list()
    coordinates = df.columns.levels[2].to_list()
    fps = get_video_fps(video_path)
    if fps:
        print(f"The video frame rate (sampling rate) is: {fps} FPS")
    else:
        print("Failed to retrieve FPS")

    markers_left_paw = ['left_paw_finger1', 'left_paw_finger2', 'left_paw_finger3', 'left_paw_finger4']
    markers_right_paw = ['right_paw_finger1', 'right_paw_finger2', 'right_paw_finger3', 'right_paw_finger4']
    markers_nostril = ['nostril_left', 'nostril_right']
    markers_zaber = ['zaber_base_stim', 'zaber_bottom_left', 'zaber_bottom_right', 'zaber_top_left', 'zaber_top_right']
    raw_df = get_plot_df(df, scorer, markers)
    plot_df = raw_df.copy()

    x_mean_nose = raw_df.loc[(raw_df['bp'].isin(markers_nostril)) & (raw_df['likelihood'] > 0.9)].x.mean()
    y_mean_nose = raw_df.loc[(raw_df['bp'].isin(markers_nostril)) & (raw_df['likelihood'] > 0.9)].y.mean()
    std_x_nose = raw_df.loc[(raw_df['bp'].isin(markers_nostril)) & (raw_df['likelihood'] > 0.9)].x.std()
    std_y_nose = raw_df.loc[(raw_df['bp'].isin(markers_nostril)) & (raw_df['likelihood'] > 0.9)].y.std()

    # Compute 3 std deviation thresholds
    threshold_x_min_nose, threshold_x_max_nose = x_mean_nose - 3 * std_x_nose, x_mean_nose + 3 * std_x_nose
    threshold_y_min_nose, threshold_y_max_nose = y_mean_nose - 3 * std_y_nose, y_mean_nose + 3 * std_y_nose
    mask = plot_df['bp'].isin(markers_nostril)
    x_values = plot_df.loc[mask, 'x']
    y_values = plot_df.loc[mask, 'y']

    plot_df.loc[mask, 'x'] = x_values.mask(
        (x_values < threshold_x_min_nose) | (x_values > threshold_x_max_nose), 
        np.nan
    )
    plot_df.loc[mask, 'y'] = y_values.mask(
        (y_values < threshold_y_min_nose) | (y_values > threshold_y_max_nose), 
        np.nan
    )

    plot_df.loc[(plot_df['bp'].isin(markers_nostril)) & (plot_df['likelihood'] < 0.2), ['x', 'y']] = np.nan

    frames_with_nan = plot_df.loc[plot_df['bp'].isin(markers_nostril)].groupby("frame")[["x", "y"]].apply(lambda g: g.isna().any().any())
    frames_to_nan = frames_with_nan[frames_with_nan].index.to_list() 
    plot_df.loc[plot_df["frame"].isin(frames_to_nan) & (plot_df["bp"].isin(markers_nostril)), ["x", "y"]] = np.nan

    left_paw_df = raw_df[raw_df['bp'].isin(markers_left_paw)].copy()

    # Get only frames where all four fingers have high likelihood
    filtered_df = raw_df.loc[(raw_df["bp"].isin(markers_left_paw)) & (raw_df["likelihood"] > 0.9)].copy()
    filtered_df = filtered_df.groupby("frame").filter(lambda g: len(g) == 4)

    # Compute mean and std deviation of distances
    distance_stats = filtered_df.groupby('frame').apply(compute_finger_distance_stats).dropna()
    mean_distance = distance_stats['mean_dist'].mean()
    std_distance = distance_stats['std_dist'].mean()

    # # Correct Outlier Fingers
    corrected_left_paw_df = left_paw_df.groupby('frame', group_keys=False).apply(adjust_low_confidence)
    plot_df.update(corrected_left_paw_df)

    plot_df.loc[(plot_df["bp"].isin(markers_left_paw)) & (plot_df["likelihood"] < 0.2), ['x', 'y']] = np.nan
    left_paw_df = plot_df[plot_df['bp'].isin(markers_left_paw)].copy()

    corrected_left_paw_df = left_paw_df.groupby('frame', group_keys=False).apply(correct_outlier_fingers_fast, mean_distance, std_distance)
    plot_df.update(corrected_left_paw_df)
    frames_with_nan = (
        plot_df.loc[plot_df["bp"].isin(markers_left_paw)]
        .groupby("frame")[["x", "y"]]
        .apply(lambda g: g.isna().any().any())  
    )
    frames_to_nan = frames_with_nan[frames_with_nan].index.to_list()  
    plot_df.loc[plot_df["frame"].isin(frames_to_nan) & plot_df["bp"].isin(markers_left_paw), ["x", "y"]] = np.nan

    right_paw_df = raw_df[raw_df['bp'].isin(markers_right_paw)].copy()

    filtered_df = raw_df.loc[(raw_df["bp"].isin(markers_right_paw)) & (raw_df["likelihood"] > 0.9)].copy()
    filtered_df = filtered_df.groupby("frame").filter(lambda g: len(g) == 4)

    distance_stats = filtered_df.groupby('frame').apply(compute_finger_distance_stats).dropna()
    mean_distance = distance_stats['mean_dist'].mean()
    std_distance = distance_stats['std_dist'].mean()

    corrected_right_paw_df = right_paw_df.groupby('frame', group_keys=False).apply(adjust_low_confidence)
    plot_df.update(corrected_right_paw_df)

    plot_df.loc[(plot_df["bp"].isin(markers_right_paw)) & (plot_df["likelihood"] < 0.2), ['x', 'y']] = np.nan
    right_paw_df = plot_df[plot_df['bp'].isin(markers_right_paw)].copy()
    corrected_right_paw_df = right_paw_df.groupby('frame', group_keys=False).apply(correct_outlier_fingers_fast, mean_distance, std_distance)
    plot_df.update(corrected_right_paw_df)
    frames_with_nan = (
        plot_df.loc[plot_df["bp"].isin(markers_right_paw)]
        .groupby("frame")[["x", "y"]]
        .apply(lambda g: g.isna().any().any())  
    )
    frames_to_nan = frames_with_nan[frames_with_nan].index.to_list()  
    plot_df.loc[plot_df["frame"].isin(frames_to_nan) & plot_df["bp"].isin(markers_right_paw), ["x", "y"]] = np.nan

    plot_df.loc[(plot_df["bp"].isin(markers_zaber)) & (plot_df["likelihood"] < 0.2), ['x', 'y']] = np.nan
    frames_with_nan = (
        plot_df.loc[plot_df["bp"].isin(markers_zaber)]
        .groupby("frame")[["x", "y"]]
        .apply(lambda g: g.isna().any().any())  
    )
    frames_to_nan = frames_with_nan[frames_with_nan].index.to_list()  # Extract frame indices where True
    plot_df.loc[plot_df["frame"].isin(frames_to_nan) & plot_df["bp"].isin(markers_zaber), ["x", "y"]] = np.nan

    marker_categories = {
    'left_paw': ['left_paw_finger1', 'left_paw_finger2', 'left_paw_finger3', 'left_paw_finger4'],
    'right_paw': ['right_paw_finger1', 'right_paw_finger2', 'right_paw_finger3', 'right_paw_finger4'],
    'nose': ['nostril_left', 'nostril_right'],
    'zaber': ['zaber_base_stim']
    }

    # Dictionary to store results
    avg_coords = {}
    for category, markers in marker_categories.items():
        avg_coords[category] = (
            plot_df.loc[plot_df['bp'].isin(markers)]
            .groupby('frame')[['x', 'y']]
            .mean()  # Compute mean while keeping NaNs
        )

    multi_index_df = pd.concat(avg_coords, axis=1)

    # Dictionary to store results
    avg_likelihood = {}
    for category, markers in marker_categories.items():
        avg_likelihood[category] = (
            plot_df.loc[plot_df['bp'].isin(markers)]
            .groupby('frame')['likelihood']
            .mean()  # Compute mean while keeping NaNs
        )

    likelihood_df = pd.DataFrame.from_dict(avg_likelihood)

    flat_df = multi_index_df.copy()
    flat_df.columns = ['_'.join(col) for col in flat_df.columns]  # Flatten column names

    # Step 2: Apply Nearest Interpolation
    flat_df = flat_df.interpolate(method='nearest', limit_direction='both')
    flat_df.fillna(method='ffill', inplace=True)
    flat_df.fillna(method='bfill', inplace=True)

    frame_idx = 1028 # one with grating
    frame = load_frame(video_path, frame_idx)
    grating_path = "grating_template.png"  # Change this to your image path
    img_bgr = cv2.imread(grating_path)  # OpenCV loads images in BGR format
    grating_template = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2RGB)
    
    x_top = 6
    y_top = 707
    x_bottom = 12
    y_bottom = 710

    x_top_g = 174
    y_top_g = 608
    x_bottom_g = 257
    y_bottom_g = 672
    cap = cv2.VideoCapture(video_path)
    if not cap.isOpened():
        print("Error: Couldn't open the video.")
        # return []

    total_frames = int(cap.get(cv2.CAP_PROP_FRAME_COUNT))
    frame_height = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT))
    frame_width = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH))

    # To store cropped frames
    photodiode_array = []
    grating_array = []

    t_start = time.time()

    # Read frames sequentially without setting the position manually
    for idx in range(total_frames):
        ret, frame = cap.read()
        if ret:
            # Crop the frame and convert to RGB
            cropped_frame = frame[y_top:y_bottom, x_top:x_bottom]
            screen_frame = frame[y_top_g:y_bottom_g, x_top_g:x_bottom_g]
            # frame_rgb = cv2.cvtColor(screen_frame, cv2.COLOR_BGR2RGB)
            gray_frame = cv2.cvtColor(cropped_frame, cv2.COLOR_BGR2GRAY)
            avg_brightness = np.mean(gray_frame)
            if avg_brightness < 10:  # Closer to black
                photodiode_array.append(0)
            elif avg_brightness > 250:  # Closer to white
                photodiode_array.append(1)
            else:
                photodiode_array.append(-1)
                print(f'Neither black nor white photodiode at frame {idx}')
            result = cv2.matchTemplate(screen_frame, grating_template, cv2.TM_CCOEFF_NORMED)
            min_val, max_val, min_loc, max_loc = cv2.minMaxLoc(result)
            if max_val>0.8:
                grating_array.append(1)
            else:
                grating_array.append(0)
            if idx % 1000 == 0:
                progress = (idx / total_frames) * 100
                print(f"Progress: {progress:.2f}%")
        else:
            break

    cap.release()

    t_end = time.time() - t_start
    print(f'Elapsed time {t_end: .2f}')

    counts_grating, indices_grating = find_consecutive_ones(grating_array)
    counts_photodiode, indices_photodiode = find_consecutive_ones(photodiode_array)

    modified_grating_array = copy.copy(grating_array)
    photodiode_starts = np.array(indices_photodiode)[:,0]
    photodiode_ends = np.array(indices_photodiode)[:,1]
    for start_grating, end_grating in indices_grating:
        trial_index = np.abs(photodiode_starts - start_grating).argmin()
        onset = photodiode_starts[trial_index]
        offset = photodiode_ends[trial_index]
        modified_grating_array[onset:offset] = np.full(offset - onset, 1)

    counts_grating, indices_grating = find_consecutive_ones(modified_grating_array)
    grating_array = modified_grating_array

    flat_df['photodiode_array'] = photodiode_array
    flat_df['grating_array'] = grating_array

    session_name = video_path.split('\\')[-2]
    analysis_folder = r'E:\data\analysis_MG'
    date = session_name.split('_')[0]
    animal = session_name.split('_')[1]
    save_name = date + '_' + animal + '_dlc_interpolated.pkl'
    save_name_likelihood = date + '_' + animal + '_average_adjusted_likelihood_df.pkl'
    if not os.path.exists(os.path.join(analysis_folder, session_name)):
        os.mkdir(os.path.join(analysis_folder, session_name))
    flat_df.to_pickle(os.path.join(analysis_folder, session_name, save_name))
    likelihood_df.to_pickle(os.path.join(analysis_folder, session_name, save_name_likelihood)) # to load: df = np.load('behaviour_imaging_synched.pkl', allow_pickle = True)

