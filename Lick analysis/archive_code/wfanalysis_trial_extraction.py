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

def plot_stack_slider(stack, p1, p99):
    from matplotlib.widgets import Slider
    fig, ax = plt.subplots()
    # p1 = np.median(p1)
    # p99 = np.median(p99)
    ax.imshow(stack[0, :, :], cmap = 'gray', vmin = p1, vmax = p99)
    ax.tick_params(labelbottom=False, labelleft=False, axis = 'both', bottom = False, top = False, left = False)
    fig.subplots_adjust(left=0.25, bottom=0.25)
    axstack = fig.add_axes([0.25, 0.1, 0.65, 0.03])
    frame_slider = Slider(
        ax=axstack,
        label='Frame number',
        valmin=0,
        valmax = stack.shape[0]-1,
        valstep = 1,
        valinit=100,
    )
    def update(val):
        ax.imshow(stack[frame_slider.val], cmap = 'gray', vmin = p1, vmax = p99)
        ax.tick_params(labelbottom=False, labelleft=False, axis = 'both', bottom = False, top = False, left = False)
        fig.canvas.draw_idle()
    frame_slider.on_changed(update)
    plt.show()


def montage_every500ms(dff_avg, avg_stim_frame, fps, savetitle):
    frame_montage = list()
    # frame_montage.append(np.ma.masked_array(dff_avg[avg_stim_frame-round(fps):avg_stim_frame-round(fps/2)], np.repeat(mask[np.newaxis, :, :], dff_avg[avg_stim_frame-round(fps):avg_stim_frame-round(fps/2)].shape[0], axis = 0)).mean(axis = 0).data)
    # frame_montage.append(np.ma.masked_array(dff_avg[avg_stim_frame-round(fps/2):avg_stim_frame], np.repeat(mask[np.newaxis,:,:], dff_avg[avg_stim_frame-round(fps/2):avg_stim_frame].shape[0], axis = 0)).mean(axis=0).data)
    # frame_montage.append(np.ma.masked_array(dff_avg[avg_stim_frame:avg_stim_frame+round(fps/2)], np.repeat(mask[np.newaxis,:,:], dff_avg[avg_stim_frame:avg_stim_frame+round(fps/2)].shape[0], axis = 0)).mean(axis=0).data)
    # frame_montage.append(np.ma.masked_array(dff_avg[avg_stim_frame+round(fps/2):avg_stim_frame+round(fps)], np.repeat(mask[np.newaxis,:,:], dff_avg[avg_stim_frame+round(fps/2):avg_stim_frame+round(fps)].shape[0], axis=0)).mean(axis=0).data)
    # frame_montage.append(np.ma.masked_array(dff_avg[avg_stim_frame+round(fps):avg_stim_frame+round(fps*1.5)], np.repeat(mask[np.newaxis,:,:], dff_avg[avg_stim_frame+round(fps):avg_stim_frame+round(fps*1.5)].shape[0], axis=0)).mean(axis=0).data)
    # frame_montage.append(np.ma.masked_array(dff_avg[avg_stim_frame+round(fps*1.5):avg_stim_frame+round(fps*2)], np.repeat(mask[np.newaxis,:,:], dff_avg[avg_stim_frame+round(fps*1.5):avg_stim_frame+round(fps*2)].shape[0],axis=0)).mean(axis=0).data)
    frame_montage.append(np.nanmean(dff_avg[avg_stim_frame-round(fps):avg_stim_frame-round(fps/2)], axis = 0))
    frame_montage.append(np.nanmean(dff_avg[avg_stim_frame-round(fps/2):avg_stim_frame], axis = 0))
    frame_montage.append(np.nanmean(dff_avg[avg_stim_frame:avg_stim_frame+round(fps/2)], axis = 0))
    frame_montage.append(np.nanmean(dff_avg[avg_stim_frame+round(fps/2):avg_stim_frame+round(fps)], axis = 0))
    frame_montage.append(np.nanmean(dff_avg[avg_stim_frame+round(fps):avg_stim_frame+round(fps*1.5)], axis = 0))
    frame_montage.append(np.nanmean(dff_avg[avg_stim_frame+round(fps*1.5):avg_stim_frame+round(fps*2)], axis = 0))
    p2_dff, p98_dff = np.nanpercentile(frame_montage, (2, 98))
    # p98_dff = np.percentile(np.ma.masked_array(frame_montage, np.repeat(mask[np.newaxis, :,:], np.shape(frame_montage)[0], axis = 0)).compressed(), 98)
    fig, axes = plt.subplots(nrows=2, ncols=3, figsize=(16, 9))
    for i, ax in enumerate(axes.flat):
        # add padding around each image
        pad = 0.2
        if i >= len(frame_montage):
            continue
        # im = ax.imshow(frame_montage[i], cmap='plasma', vmin = p1_dff, vmax = p99_dff, extent=(-pad, 1+pad, -pad, 1+pad))
        im = ax.imshow(frame_montage[i], cmap='plasma', vmin = 0, vmax = p98_dff, extent=(-pad, 1+pad, -pad, 1+pad))
        ax.set_xticks([])
        ax.set_yticks([])
    # adjust the spacing between subplots
    divider = make_axes_locatable(axes[-1,-1])
    cax = divider.append_axes("right", size="5%", pad=0.05)
    plt.colorbar(im, cax)
    fig.tight_layout()
    plt.savefig(savetitle)
    plt.close()

def ROI_computations(center_x, center_y, diameter):
    ROI_distance = np.sqrt(((x - center_x) / diameter)**2 + ((y - center_y) / diameter)**2)
    ROI_mask = np.zeros((shapes[0][1], shapes[0][2]))
    ROI_mask[ROI_distance<1]=1
    ROI_mask[ROI_distance>1]=np.nan
    ROI_dff = np.nanmean(dff*ROI_mask, axis = 0)
    ROI_std = np.nanstd(dff*ROI_mask, axis = 0, dtype = 'float64')
    ROI_sem = ROI_std/np.sqrt(n_trials)
    return ROI_dff, ROI_std, ROI_sem

def ROI_dff_trials(dff,center_x, center_y, diameter, save_name):
    ROI_distance = np.sqrt(((x - center_x) / diameter)**2 + ((y - center_y) / diameter)**2)
    ROI_mask = np.zeros((shapes[0][1], shapes[0][2]))
    ROI_mask[ROI_distance<1]=1
    ROI_mask[ROI_distance>1]=np.nan
    for trial in range(dff.shape[0]):
        for frame in range(dff.shape[1]):
            dff[trial, frame, :, :] = dff[trial, frame, :, :]*ROI_mask
    dff = dff[:,:,center_y-diameter:center_y+diameter, center_x-diameter:center_x+diameter]
    var_name = save_name.split('/')[-1].split('.')[0]
    mdic = {var_name:dff}
    savemat(save_name, mdic)


def montage_every200ms(dff_avg, avg_stim_frame, fps, savetitle):
    frame_montage = list()
    # frame_montage.append(np.ma.masked_array(dff_avg[avg_stim_frame-round(fps*0.4):avg_stim_frame-round(fps*0.2)], np.repeat(mask[np.newaxis,:,:], dff_avg[avg_stim_frame-round(fps*0.4):avg_stim_frame-round(fps*0.2)].shape[0], axis=0)).mean(axis=0).data)
    # frame_montage.append(np.ma.masked_array(dff_avg[avg_stim_frame-round(fps*0.2):avg_stim_frame], np.repeat(mask[np.newaxis,:,:], dff_avg[avg_stim_frame-round(fps*0.2):avg_stim_frame].shape[0], axis=0)).mean(axis=0).data)
    # frame_montage.append(np.ma.masked_array(dff_avg[avg_stim_frame:avg_stim_frame+round(fps*0.2)], np.repeat(mask[np.newaxis,:,:], dff_avg[avg_stim_frame:avg_stim_frame+round(fps*0.2)].shape[0], axis=0)).mean(axis=0).data)
    # frame_montage.append(np.ma.masked_array(dff_avg[avg_stim_frame+round(fps*0.2):avg_stim_frame+round(fps*0.4)], np.repeat(mask[np.newaxis,:,:], dff_avg[avg_stim_frame+round(fps*0.2):avg_stim_frame+round(fps*0.4)].shape[0], axis=0)).mean(axis=0).data)
    # frame_montage.append(np.ma.masked_array(dff_avg[avg_stim_frame+round(fps*0.4):avg_stim_frame+round(fps*0.6)], np.repeat(mask[np.newaxis,:,:], dff_avg[avg_stim_frame+round(fps*0.4):avg_stim_frame+round(fps*0.6)].shape[0], axis=0)).mean(axis=0).data)
    # frame_montage.append(np.ma.masked_array(dff_avg[avg_stim_frame+round(fps*0.6):avg_stim_frame+round(fps*0.8)], np.repeat(mask[np.newaxis,:,:], dff_avg[avg_stim_frame+round(fps*0.6):avg_stim_frame+round(fps*0.8)].shape[0], axis=0)).mean(axis=0).data)
    frame_montage.append(np.mean(dff_avg[avg_stim_frame-round(fps*0.4):avg_stim_frame-round(fps*0.2)], axis = 0))
    frame_montage.append(np.mean(dff_avg[avg_stim_frame-round(fps*0.2):avg_stim_frame], axis = 0))
    frame_montage.append(np.mean(dff_avg[avg_stim_frame:avg_stim_frame+round(fps*0.2)], axis = 0))
    frame_montage.append(np.mean(dff_avg[avg_stim_frame+round(fps*0.2):avg_stim_frame+round(fps*0.4)], axis = 0))
    frame_montage.append(np.mean(dff_avg[avg_stim_frame+round(fps*0.4):avg_stim_frame+round(fps*0.6)], axis = 0))
    frame_montage.append(np.mean(dff_avg[avg_stim_frame+round(fps*0.6):avg_stim_frame+round(fps*0.8)], axis = 0))
    p1_dff, p98_dff = np.percentile(frame_montage, (2, 98))
    # p98_dff = np.percentile(np.ma.masked_array(frame_montage, np.repeat(mask[np.newaxis, :,:], np.shape(frame_montage)[0], axis = 0)).compressed(), 98)
    fig, axes = plt.subplots(nrows=2, ncols=3, figsize=(16, 9))
    for i, ax in enumerate(axes.flat):
        # add padding around each image
        pad = 0.2
        if i >= len(frame_montage):
            continue
        # im = ax.imshow(frame_montage[i], cmap='plasma', vmin = p1_dff, vmax = p99_dff, extent=(-pad, 1+pad, -pad, 1+pad))
        im = ax.imshow(frame_montage[i], cmap='plasma', vmin = 0, vmax = p98_dff, extent=(-pad, 1+pad, -pad, 1+pad))
        ax.set_xticks([])
        ax.set_yticks([])
    # adjust the spacing between subplots
    divider = make_axes_locatable(axes[-1,-1])
    cax = divider.append_axes("right", size="5%", pad=0.05)
    plt.colorbar(im, cax)
    fig.tight_layout()
    plt.savefig(savetitle)
    plt.close()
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

    print('Figure out missing frames in riglog')
    skipped_frames_riglog = list()
    for session in range(len(sessions)):
        inds = np.where(np.diff(riglog_frame_id[session])>1)[0]
        frame_ids = np.array(riglog_frame_id[session])[inds]+1
        skipped_frames_riglog.append(list(frame_ids))
        print('In session {} these are the skipped frames in riglog {}'.format(session, list(np.where(np.diff(riglog_frame_id[session])>1)[0]+1)))

    print('Figure out extra frames past experiment and get their ids')
    extra_frames_camlog = list()
    for session in range(len(sessions)):
        if len(camlog_frame_id[session]) > (len(riglog_frame_id[session]) + len(skipped_frames_riglog[session])):
            if not len(riglog_frame_id[session]) == 0:
                extra_frames_camlog.append(np.arange(riglog_frame_id[session][-1]+1, camlog_frame_id[session][-1]+1))
        else:
            extra_frames_camlog.append(np.array([]))
        if len(camlog_frame_id[session]) < (len(riglog_frame_id[session]) + len(skipped_frames_riglog[session])):
            print('Camera has stopped recording in session {}'.format(sessions[session]))
            print('{} missing frames from camlog'.format((len(riglog_frame_id[session]) + len(skipped_frames_riglog[session])) - len(camlog_frame_id[session])))
            print('This results in roughly {}m of non-imaged experiment'.format(round((riglog_frame_id[session][-1]-camlog_frame_id[session][-1])*np.mean(np.diff(riglog_frame_time[session]))/60, 2)))
            # here check if there are missing frames in riglog and sort it out
            if len(skipped_frames_riglog[session]):
                temp_riglog_frame_id = np.array(camlog_frame_id[session]) # since camlog is shorter than riglog
                # it is possible that some skipped frames in riglog are past the time camlog stopped recording
                # working only with those we have in camlog
                temp_skipped_frames_riglog = np.array([skipped_frames_riglog[session][i] for i in range(len(skipped_frames_riglog[session])) if skipped_frames_riglog[session][i] in temp_riglog_frame_id])
                if len(temp_skipped_frames_riglog) == 0:
                    print('Riglog skipped much later than camera stopped recording')
                    temp_skipped_frames_riglog_time = np.array([])
                else:
                    temp_time_riglog = riglog_frame_time[session][:temp_skipped_frames_riglog[0]] # until first skipped frame
                    temp_time_camlog = camlog_frame_time[session][:temp_skipped_frames_riglog[0]] # same frames from camlog
                    tdiff = np.subtract(temp_time_riglog, temp_time_camlog)
                    temp_skipped_frames_riglog_time = np.array(camlog_frame_time[session])[temp_skipped_frames_riglog-1] + np.median(tdiff)
                camlog_end_frame_id = camlog_frame_id[session][-1]
                temp = [riglog_frame_id[session][i] for i in range(len(riglog_frame_id[session])) if riglog_frame_id[session][i]<= camlog_end_frame_id]
                riglog_frame_id[session] = temp
                riglog_frame_time[session] = np.array(riglog_frame_time[session][:len(temp)])
                riglog_frame_id[session] = np.append(riglog_frame_id[session], temp_skipped_frames_riglog)
                riglog_frame_time[session] = np.append(riglog_frame_time[session], temp_skipped_frames_riglog_time)
                riglog_frame_id[session] = np.sort(riglog_frame_id[session])
                riglog_frame_time[session] = np.sort(riglog_frame_time[session])
                skipped_frames_riglog[session] = [] 


    print('Synch riglog and camlog, interpolate missing frame times and continue working with riglog times')
    for session in range(len(sessions)):
        if len(skipped_frames_riglog[session]):
            temp_time_camlog = camlog_frame_time[session]
            temp_time_camlog = np.delete(temp_time_camlog, extra_frames_camlog[session]-1)
            local_riglog = np.array(riglog_frame_time[session])[:skipped_frames_riglog[session][-1]-1]
            local_camlog = np.array(camlog_frame_time[session])[:skipped_frames_riglog[session][-1]-1]
            try:
                tdiff = np.subtract(local_riglog, local_camlog)
            except:
                if len(local_riglog)!=len(local_camlog):
                    if len(local_riglog)>len(local_camlog):
                        local_riglog = local_riglog[:len(local_camlog)]
                    else:
                        local_camlog = local_camlog[:len(local_riglog)]
                tdiff = np.subtract(local_riglog, local_camlog)
            skipped_frames_time = np.array(camlog_frame_time[session])[np.array(skipped_frames_riglog[session])-1] + np.median(tdiff)
            riglog_frame_id[session] = np.append(riglog_frame_id[session], skipped_frames_riglog[session])
            riglog_frame_id[session] = np.sort(riglog_frame_id[session])
            riglog_frame_time[session] = np.append(riglog_frame_time[session], skipped_frames_time)
            riglog_frame_time[session] = np.sort(riglog_frame_time[session])
    trials = behaviour_df.trial_timing
    N_TRIALS = len(trials)
    first_session_trials = [i for i in range(len(trials)) if 'trial_setup' not in trials[i].keys()]
    first_session_trials = np.append(first_session_trials, N_TRIALS)
    session_id = np.repeat(0, N_TRIALS)
    for i in range(len(first_session_trials)-1):
        session_id[first_session_trials[i]:first_session_trials[i+1]] = i
    behaviour_df['session_id'] = session_id
    print('Stack frame inds per trial')
    # still in ids
    for session in range(len(sessions)-1):
        end_frame_camlog = camlog_frame_id[session][-1]
        riglog_frame_id[session+1] = list(np.array(riglog_frame_id[session+1])+end_frame_camlog)
    frame_inds_per_trial = list()
    photo_idx_per_trial = list()
    for session in range(len(sessions)):
        session_df = behaviour_df.loc[behaviour_df.session_id == session]
        trials = np.array(session_df.trial_timing)
        frame_times_session = np.array(camlog_frame_time[session])
        frame_id_session = np.array(camlog_frame_id[session]).astype(int)
        # frame_times_session = np.array(riglog_frame_time[session])
        # frame_id_session = np.array(riglog_frame_id[session]).astype(int)
        # if len(frame_times_session)==0:
        #     print('Riglog does not have imaging frames information!')
        #     frame_times_session = np.array(camlog_frame_time[session])
        #     frame_id_session = np.array(camlog_frame_id[session]).astype(int)
        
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
    if 'H' in df.outcome:
        data = df.loc[(df.stimulus=='visual_and_somatosensory')&(df.outcome=='H')]
    else:
        data = df.loc[(df.stimulus=='visual_and_somatosensory')]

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





