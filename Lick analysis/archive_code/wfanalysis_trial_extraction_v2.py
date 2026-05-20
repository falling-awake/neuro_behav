import time
import numpy as np
import tifffile as tif
import numpy as np
import pandas as pd
import os
import pystackreg
from pystackreg import StackReg
import tkinter
import dask
from skimage import io
import matplotlib.pyplot as plt
import glob
import re
from natsort import natsorted
from os.path import join as pjoin
from scipy.io import savemat
from matplotlib.widgets import Slider, Button
from functions import get_active_inactive_inds
import cupy as cp
import skimage
import cv2
from mpl_toolkits.axes_grid1 import make_axes_locatable, inset_locator
from tkinter import filedialog
import warnings
import sys


# behavior dataframe
analysis_folder = 'E:/data/analysis/'
tkinter.Tk().withdraw() # prevents an empty tkinter window from appearing
foldername = filedialog.askdirectory()
# foldername = 'E:/data/1photon/raw/230202_MG014__no_cam_MG/'
foldername = foldername + '/'
presentation = 'E:/data/presentation/'

try:
    behaviour_df = np.load(analysis_folder+foldername.split('/')[-2]+'/behavior.pkl', allow_pickle=True)
except FileNotFoundError:
    sys.exit('Behaviour dataframe is not found in anaysis folder')
grand_start = time.time()
os.chdir(foldername)
# check out if there are folders inside
inside = glob.glob('*')
sessions = [s for s in inside if os.path.isdir(s)]
tif_files = list()
if len(inside):
    for session in sessions:
        folder = foldername+session
        tif_files.append([f for f in os.listdir(folder) if os.path.isfile(os.path.join(folder, f)) and '.tif' in f])
# stack_length = len([item for sublist in tif_files for item in sublist]) # flatten list
stack_frames = [len(sublist) for sublist in tif_files]
first_shape = list()
last_shape = list()
for i in range(len(tif_files)):
    first_shape.append(tif.TiffFile(os.path.join(foldername+sessions[i], tif_files[i][0])).series[0].shape[0])
    last_shape.append(tif.TiffFile(os.path.join(foldername+sessions[i], tif_files[i][-1])).series[0].shape[0])
print('debug')
total_frames = 0
for i in range(len(stack_frames)):
    total_frames = total_frames + (stack_frames[i]-1)*first_shape[i]+last_shape[i]
# ruling out camlog or any non-tif file which might be there 
# tif_files = [f for f in os.listdir(foldername) if os.path.isfile(os.path.join(foldername, f)) and '.tif' in f]
# first_shape = tif.TiffFile(os.path.join(foldername, tif_files[0])).series[0].shape[0]
# last_shape = tif.TiffFile(os.path.join(foldername, tif_files[-1])).series[0].shape[0]
# FOR THE STACK SHAPE, READ FROM CAMPLOG THE NUMBER OF FRAMES :)
# stack = np.zeros(((len(tif_files)-1)*first_shape + last_shape, 512, 512), dtype = np.uint16)

p1 = list()
p99 = list()
start = time.time()
count = 0
shapes = list()
for session in range(len(sessions)):
    for filename in tif_files[session]:
        filepath = os.path.join(foldername+sessions[session], filename)
        with tif.TiffFile(filepath) as tif_file:
            shapes.append(tif_file.series[0].shape)

stack = np.memmap(analysis_folder+foldername.split('/')[-2]+'/stack.dat', dtype = 'uint16', mode = 'w+', shape = (total_frames, shapes[0][1], shapes[0][2]))
# stack = np.zeros((total_frames, shapes[0][1], shapes[0][2]), dtype = np.uint16)

actual_ind = 0
for session in range(len(sessions)):
    for i, filename in enumerate(tif_files[session]):
        filepath = os.path.join(foldername+sessions[session], filename)
        # image = np.memmap(filepath, dtype = 'uint16', mode = 'r', offset = 290, shape = shapes[count]) #272
        try:
            image = tif.imread(filepath)
        except:
            filepath = foldername+sessions[session]+'/'+filename
            image = tif.imread(filepath)

        image = np.memmap(filepath, dtype='uint16', mode='r', offset=272, shape=shapes[count])
        # gpu_image = cp.asarray(image)
        # result_gpu = cp.percentile(gpu_image, [1, 99])
        # result_cpu = cp.asnumpy(result_gpu)
        # p1.append(result_cpu[0])
        # p99.append(result_cpu[1])
        if (i == (len(tif_files[session])-1)) and len(shapes[count]) == 2:
            stack[actual_ind, :, :] = image
        else:
            stack[actual_ind:actual_ind+shapes[count][0], :, :] = image[:, :, :]
        actual_ind = actual_ind + shapes[count][0]
        count = count + 1
end = time.time()
print('Mapping the entire session to memory with ellipse masking took {}s'.format(round(end-start, 2)))
print('debug')

# skip registration for the moment

# start = time.time()
# ref = np.mean(stack[0:512,:,:], axis = 0)
# sr = StackReg(StackReg.AFFINE)
# for i in range(len(stack)):
#     stack[i,:,:] = sr.register_transform(ref, stack[i,:,:])
# end = time.time()
# print('Stack registration took {}s'.format(round(end-start,2)))

# color range: median p1-p99 across all images, gray scale
# p1_slider = np.median(p1)
# p99_slider = np.median(p99)
# plot_stack_slider(stack, p1_slider, p99_slider)

if not os.path.exists(analysis_folder+foldername.split('/')[-2]+'/behaviour_imaging_synched.pkl'):
    print('Time to get riglog info')
    presentation_recordings = presentation + foldername.split('/')[-2]
    riglog_frame_time = list()
    riglog_frame_id = list()
    for session in sessions:
        if not os.path.exists(os.path.join(presentation_recordings, session)):
            print('Session {} seems to be missing from presentation folder'.format(session))
        else:
            os.chdir(os.path.join(presentation_recordings, session))
            riglog_file = [f for f in os.listdir() if '.riglog' in f][0]
            with open(riglog_file, 'r') as f:
                lines = f.readlines()
            imaging_riglog = np.array(list(filter(re.compile(r"\[1, |\[6, |\[7, |\[8, ").match, lines)))
            riglog_frame_time.append([float(re.findall(r'\[(.*?)\]', imaging_riglog[idx])[0].split(',')[2])/1000 for idx in range(len(imaging_riglog))])
            riglog_frame_id.append([int(re.findall(r'\[(.*?)\]', imaging_riglog[idx])[0].split(',')[-1]) for idx in range(len(imaging_riglog))])


    print('Do the same for camlog')
    camlog_frame_time = list()
    camlog_frame_id = list()
    for session in sessions:
        os.chdir(os.path.join(foldername, session))
        camlog_file = [f for f in os.listdir() if '.log' in f][0]
        with open(camlog_file, 'r') as f:
            lines = f.readlines()
        lines = np.array(lines)
        comment_inds = np.array([s[0] for s in enumerate(lines) if '#' in s[1]])
        lines = lines[np.delete(np.array(np.arange(0, len(lines))), comment_inds)]
        camlog_frame_id.append([int(lines[idx].split('\n')[0].split(',')[0]) for idx in range(len(lines))])
        camlog_frame_time.append([float(lines[idx].split('\n')[0].split(',')[1]) for idx in range(len(lines))])

    
   
    print('Stack frame inds per trial')
    # still in ids

    frame_inds_per_trial = list()
    photo_idx_per_trial = list()
    for session in range(len(sessions)):
        session_df = behaviour_df
        trials = np.array(session_df.trial_timing)
        frame_times_session = np.array(camlog_frame_time[session])
        frame_id_session = np.array(camlog_frame_id[session]).astype(int)
       
        for i in range(len(trials)):
            ind = np.where((frame_times_session>=trials[i]['pre_stim'])&(frame_times_session<=trials[i]['trial_end']))[0]
            try:
                photo_frame = min(frame_times_session, key=lambda x:abs(x-trials[i]['photoindicator']))
            except:
                photo_frame = min(frame_times_session, key=lambda x:abs(x-trials[i]['sending_stim']))
            photo_idx = np.where(frame_times_session == photo_frame)[0][0]
            frame_inds_per_trial.append(frame_id_session[ind]-1)
            photo_idx_per_trial.append(frame_id_session[photo_idx]-1)
    try:
        behaviour_df['stack_idx'] = frame_inds_per_trial
        behaviour_df['photo_frame_idx'] = photo_idx_per_trial
    except:
        if len(behaviour_df)>len(frame_inds_per_trial):
            missing_trials = len(behaviour_df)-len(frame_inds_per_trial)
            presentation_sessions = np.array([f for f in os.listdir(presentation+foldername.split('/')[-2]) if os.path.isdir(presentation+foldername.split('/')[-2]+'/'+f)])
            presentation_inds = np.arange(0, len(presentation_sessions))
            overlap = np.array([i for i, s in enumerate(sessions) if s in presentation_sessions])
            missing_session_inds = np.delete(presentation_inds, overlap)
            print('Missing imaging data from session {}'.format(presentation_sessions[missing_session_inds]))
            if len(missing_session_inds) == 1:
                if missing_session_inds[0] == 0:
                    for i in range(missing_trials):
                        frame_inds_per_trial.insert(0, [])
                        photo_idx_per_trial.inser(0, [])
                else:
                    for i in range(missing_trials):
                        frame_inds_per_trial.append([])
                        photo_idx_per_trial.append([])
                behaviour_df['stack_idx'] = frame_inds_per_trial
                behaviour_df['photo_frame_idx'] = photo_idx_per_trial    
            else:
                sys.exit('This is not developed for more than 2 sessions case')
    fps = round(1/(np.mean(np.diff(frame_times_session))),2)
    behaviour_df['imaged'] = [1 if len(frame_inds_per_trial[i])>=round(4*fps) else 0 for i in range(len(frame_inds_per_trial))]
    print('Saving indexing to the data frame')
    # memmap_inds = list()
    behaviour_df = behaviour_df.assign(n_frames = lambda x: x.stack_idx.str.len())
    # temp = np.concatenate((np.zeros(1), behaviour_df.n_frames.cumsum())).astype(int)
    # idx = np.arange(0, len(flat_inds))
    # for tr in range(len(behaviour_df)):
    #     memmap_inds.append(idx[temp[tr]:temp[tr+1]])
    # behaviour_df['memmap_idx'] = memmap_inds
    behaviour_df.to_pickle(analysis_folder+foldername.split('/')[-2]+'/behaviour_imaging_synched.pkl') # to load: df = np.load('behavior.pkl', allow_pickle = True)
else:
    behaviour_df = np.load(analysis_folder+foldername.split('/')[-2]+'/behaviour_imaging_synched.pkl', allow_pickle=True)

# save dataframe imaging synched dataframe for matlab use
# for this - convert to dictionary, add p1 computation as a field
df = behaviour_df
try:
    if np.sum([df.loc[i].licks == None for i in range(len(df))]) == len(df):
        data = df.loc[(df.stimulus=='visual_and_somatosensory')&(df.opto==True)]
        df = df.drop(columns = ['licks'])
        print('remove licks from df they are all none')
except:
    data = df.loc[(df.stimulus=='visual_and_somatosensory')&(df.outcome=='H')]

# fps - number of frames divided by trial length in sec
try:
    min_n_frames = data.n_frames.min()
except:
    min_n_frames = df.n_frames.min()
if not ('fps' in locals() or 'fps' in globals()):
    try:
        fps = round(min_n_frames/((data[data.n_frames==min_n_frames].iloc[0].trial_timing['trial_end'] - data[data.n_frames==min_n_frames].iloc[0].trial_timing['pre_stim'])))
    except:
        fps = round(min_n_frames/((df[df.n_frames==min_n_frames].iloc[0].trial_timing['trial_end'] - df[df.n_frames==min_n_frames].iloc[0].trial_timing['pre_stim'])))
df_dict = {name: col.values for name, col in df.items()}
# df_dict['p1'] = p1
df_dict['fps'] = fps
savemat(analysis_folder+foldername.split('/')[-2]+'/'+ 'behaviour_imaging_synched.mat', df_dict)

movies = analysis_folder+foldername.split('/')[-2]+'/movies/'
if not os.path.exists(movies):
    os.makedirs(movies)
# don't forget to subtract p1 from data
# min_frame = np.min(min_frame, axis = 0)
warnings.filterwarnings("error")
warnings.resetwarnings()

for trial in range(len(df)):
    inds = df.loc[trial].stack_idx
    trial_mat = stack[inds,:,:]
    fieldname = 'Trial_'+str(trial+1)
    mdict = {fieldname:trial_mat}
    savemat(analysis_folder+foldername.split('/')[-2]+'/'+ 'Trial_'+str(trial+1)+'.mat', mdict)
    print('trial_{} is done'.format(trial+1))


stack.flush()
del stack
os.remove(analysis_folder+foldername.split('/')[-2]+'/stack.dat')