from cProfile import label
from operator import ge
import os
from os.path import exists
import cProfile
import re
import sys
import csv
from time import time
from turtle import color
import numpy as np
import matplotlib.pyplot as plt
import matplotlib.animation as animation
import matplotlib
import tkinter
from tkinter import filedialog
from pathlib import Path
from collections import deque
import pandas as pd
import seaborn as sns
from time import time
from itertools import groupby
from pyparsing import line, line_end
import scipy
from scipy.stats import norm
from pyparsing import line, line_end
from pickle import TRUE
from tkinter import filedialog
from pathlib import Path
import skimage
from skimage import io
import math
from functions import *
from plotting_functions import *
from tifffile import imwrite
import tifffile
from pystackreg import StackReg
import cv2


def register_stack(stack, reference):
    sr = StackReg(StackReg.AFFINE)
    tmats = np.empty(shape = (stack.shape[0], 3, 3))
    for i in range(stack.shape[0]):
        tmats[i, :, :] = sr.register(reference, stack[i, :, :])
    transformed = sr.transform_stack(stack, tmats=tmats)
    return transformed


# some assimptions
bkrunch = '//bkrunch/50t/data/'
bkrunch2 = 'E:/data/'
window_size = 50 # for plotting
inactive_window_size = 20 # for engagement definition

# stimlog, riglog and protocol files
tkinter.Tk().withdraw() # prevents an empty tkinter window from appearing
imaging_path = filedialog.askdirectory()
print(imaging_path)
json_file = bkrunch + 'user/Mihaela/Retinotopy results complete/230203_MG014_rig4_2x/Retino.json'
# os.chdir(imaging_path)
# files = [f for f in os.listdir(imaging_path) if os.path.isfile(os.path.join(imaging_path, f))]
# camlog = [f for f in files if 'log' in f][0]
# tiffs = [f for f in files if 'tif' in f]
# start_time = time()
# stacks = []
# for file_name in tiffs:
#     image = tifffile.imread(file_name)
#     stacks.append(image)
# stacks = np.stack(stacks, axis = 0)
# print('Took {}s'.format(time()-start_time))



session = imaging_path.split('/')[-1]
date_animal = imaging_path.split('/')[-2]
# stimrig_path = bkrunch + 'presentation/' + date_animal + '/' + session
stimrig_path = bkrunch2 + 'presentation/' + date_animal + '/' + session

if not os.path.exists(stimrig_path):
    sys.exit('Log files are not found in presentation folder, check it out!')


N_TRIALS, trial_types, outcomes, trials, licks, protocol_variables, taskType, lines_riglog = get_behavior(stimrig_path)
licks_per_trial = get_licks_per_trial(licks, trials, N_TRIALS)
hist = np.array([len(licks_per_trial[idx]) for idx in range(len(licks_per_trial))])
inds_active, inds_inactive, d_prime_cens, outcomes_cens = evaluate_behavior(outcomes, hist, inactive_window_size)
nogo_ind_by_cat, go_ind_by_cat, nogo_categories, go_categories = get_inds_per_trial_type(trial_types, outcomes)
# group_count_nogo = np.array([len(nogo_ind_by_cat[i]) for i in range(len(nogo_categories))])
# group_count_go = np.array([len(go_ind_by_cat[i]) for i in range(len(go_categories))])

os.chdir(imaging_path)
files = [f for f in os.listdir(imaging_path) if os.path.isfile(os.path.join(imaging_path, f))]
camlog = [f for f in files if 'log' in f][0]
tiffs = [f for f in files if 'tif' in f]
print('Getting frame information from riglog')
frames_riglog = np.array(list(filter(re.compile(r"\[1, ").match, lines_riglog)))
frame_time = list()
frame_id = list()
for idx in range(len(frames_riglog)):
    frame_time.append(float(re.findall(r'\[(.*?)\]', frames_riglog[idx])[0].split(',')[2])/1000) # in seconds
    frame_id.append(int(re.findall(r'\[(.*?)\]', frames_riglog[idx])[0].split(',')[3]))
frame_time = np.array(frame_time)
frame_id = np.array(frame_id)
skipped_frames = list()
for frame_i in range(1, len(frame_id)):
    if (frame_id[frame_i] - frame_id[frame_i-1]) != 1:
        print('Frame skipped between {} and {}'.format(frame_id[frame_i-1], frame_id[frame_i]))
        skipped_frames.append(frame_id[frame_i]-1)

skipped_frames = np.array(skipped_frames)
# read camlog file
with open(camlog, 'r') as f:
    lines_camlog = f.readlines()
lines_camlog = np.array(lines_camlog)
ind_comments = list()
for i, s in enumerate(lines_camlog):
    if '#' in s:
        ind_comments.append(i)
ind_comments = np.array(ind_comments)
lines_camlog = lines_camlog[np.delete(np.array(np.arange(0, len(lines_camlog))), ind_comments)] # get rid of comments
frame_id_camlog = list()
frame_time_camlog = list()
for idx in range(len(lines_camlog)):
    frame_id_camlog.append(int(lines_camlog[idx].strip().split(',')[0]))
    frame_time_camlog.append(float(lines_camlog[idx].strip().split(',')[1])) # this is already in seconds
frame_id_camlog = np.array(frame_id_camlog)
frame_time_camlog = np.array(frame_time_camlog)

if len(frame_id_camlog) > (len(frame_id) + len(skipped_frames)):
    frame_id_camlog = np.array(frame_id_camlog[:frame_id[-1]])
    frame_time_camlog = np.array(frame_time_camlog[:frame_id[-1]])
if len(frame_id_camlog) < len(frame_id):
    print('Camera has stopped recording ...')
    print('{} logged but not recorded frames'.format(len(frame_id)-len(frame_id_camlog)))
    print('{}% non-recorded frames'.format(round((len(frame_id_camlog)/len(frame_id))*100,2)))
    sys.exit('Currently do not know what to do with partial recording, sorry')
if len(skipped_frames) > 0:
    temp_time_camlog = frame_time_camlog
    temp_time_camlog = np.delete(temp_time_camlog, skipped_frames-1)
    tdiff = np.subtract(frame_time, temp_time_camlog)
    skipped_frames_time = frame_time_camlog[skipped_frames-1] + np.median(tdiff)
    frame_id = np.append(frame_id, skipped_frames)
    frame_id = np.sort(frame_id)
    frame_time = np.append(frame_time, skipped_frames_time)
    frame_time = np.sort(frame_time)
    print('ok now')

# get frames per trial
frames_per_trial = list()
states = ['prestim_stim', 'stim_sense', 'sense_end', 'frames']
for trial_i in range(len(trials)):
    ind = np.where(np.logical_and(frame_time >= trials[trial_i]['pre_stim'], frame_time<trials[trial_i]['photoindicator']))[0]
    prestim_stim = frame_id[ind]
    ind = np.where(np.logical_and(frame_time >= trials[trial_i]['photoindicator'], frame_time<trials[trial_i]['sense_resp']))[0]
    stim_sense = frame_id[ind]
    ind = np.where(np.logical_and(frame_time >= trials[trial_i]['sense_resp'], frame_time<=trials[trial_i]['trial_end']))[0]
    sense_end = frame_id[ind]
    everything = np.concatenate((prestim_stim, stim_sense, sense_end))
    ids = [prestim_stim, stim_sense, sense_end, everything]
    trial_dict = dict(zip(states, ids))
    frames_per_trial.append(trial_dict)

# if there is frame missing from camlog ...
for frame_i in range(1, len(frame_id_camlog)):
    if (frame_id_camlog[frame_i] - frame_id_camlog[frame_i-1]) != 1:
        print('CAMLOG. Frame skipped between {} and {}'.format(frame_id_camlog[frame_i-1], frame_id_camlog[frame_i]))

# idea here is to go through unique combinations of stims and outcomes
# for each unique combination, get the active trials
# load tiff image(s) per trial, resize (to 256 by 256), subtract the minimum
pre_stim = 2
stim = 2
response = 2
punishment = 4

fps = np.ceil(1/np.mean(np.diff(frame_time)))
f0_frames = np.arange(np.ceil(fps/2), fps*1 + np.ceil(fps/2)).astype(int)
ind = np.arange(fps*pre_stim, fps*pre_stim + fps*stim).astype(int)

reference_file = 'E:/data/1photon/raw/230209_MG014__no_cam_MG/reference.tif'
reference = io.imread(reference_file)[0]

start_time = time()
trial_types = np.array(trial_types)
unique_combos = list(set(list(zip(trial_types, outcomes))))
combo_mats = list()
for combo_i in range(len(unique_combos)):
    combo = unique_combos[combo_i]
    print('Computing average for stimulus {} and outcome {}'.format(combo[0], combo[1]))
    inds = np.where(np.logical_and(trial_types == combo[0], outcomes == combo[1]))[0]
    inds_eng = np.sort(np.array(list(set(inds) & set(inds_active))))
    min_nframes = np.min([len(frames_per_trial[inds_eng[i]]['frames']) for i in range(len(inds_eng))])
    # min_nframes = np.min([len(np.append(frames_per_trial[inds_eng[i]]['prestim_stim'], frames_per_trial[i]['stim_sense'])) for i in range(len(inds_eng))])
    trials_combo = list()
    for i in range(len(inds_eng)):
        trial_i = inds_eng[i]
        frames = np.array(frames_per_trial[trial_i]['frames'])
        # frames_pre = frames_per_trial[trial_i]['prestim_stim']
        # frames_stim = frames_per_trial[trial_i]['stim_sense']
        # frames = np.append(frames_pre, frames_stim)
        frames_m = frames%256
        splitted = np.split(frames_m, np.where(frames_m == 0)[0])
        if len(splitted) == 1:
            tiff_i = np.unique(frames//256)[0]
            image = io.imread(tiffs[tiff_i])
            image_tr = image[frames_m[0:min_nframes], :, :]
            image_tr = register_stack(image_tr, reference)
            image_min = np.min(image_tr, axis = 0)
            image_tr = np.subtract(image_tr, image_min)
            trials_combo.append(image_tr)
        else:
            mul_tiffs = np.unique(frames//256)
            images = list()
            for j in range(len(mul_tiffs)):
                image = io.imread(tiffs[mul_tiffs[j]])
                images.append(image)
            images = np.array(images)
            if len(splitted[0]) > 0:
                image_tr = images[0, splitted[0], :, :]
                for k in range(1, len(splitted)):
                    image_tr = np.append(image_tr, images[k, splitted[k], :, :], axis = 0)
                image_tr = image_tr[0:min_nframes, :, :]
            else:
                image_tr = images[0, splitted[1], :, :]
                if images.shape[0] > 1:
                    for k in range(1, len(splitted)):
                        image_tr = np.append(image_tr, images[k, splitted[k], :, :], axis = 0)
                image_tr = image_tr[0:min_nframes, :, :]
            image_tr = register_stack(image_tr, reference)
            image_min = np.min(image_tr, axis = 0)
            image_tr = np.subtract(image_tr, image_min)
            trials_combo.append(image_tr)
    trials_combo = np.array(trials_combo)
    trials_combo = np.mean(trials_combo, axis = 0)
    # a = {'stimulus': combo[0], 'outcome': combo[1], 'average': trials_combo}
    # combo_mats.append(a)
    vidname = imaging_path.rsplit('/', 1)[0] + '/' + imaging_path.split('/')[-1] + '_' + combo[0] + '_' + combo[1] + '_registered.tif'
    trials_combo = cv2.normalize(trials_combo, None, 0, 2**16, cv2.NORM_MINMAX, cv2.CV_16U)
    imwrite(vidname, trials_combo, imagej=True, metadata={'axes': 'TYX', 'fps': fps})
    print('Average for stimulus {} and outcome {} saved!'.format(combo[0], combo[1]))
    # this is how to visualize
    # fig, ax = plt.subplots()
    # forani = []
    # for im in range(trials_combo.shape[0]):
    #     a = ax.imshow(trials_combo[im, :, :], animated = True)
    #     plt.title('Stimulus: {}, outcome: {}'.format(combo[0], combo[1]), fontsize = 24)
    #     if im == 0:
    #         ax.imshow(trials_combo[im, :, :])
    #     forani.append([a])
    # ani = animation.ArtistAnimation(fig, forani, interval = 50, blit = True, repeat_delay = 1000)
    # ani.save(vidname, writer="ffmpeg", fps=fps)
print('Getting an average per combo took {} m'.format(round((time() - start_time)/60,2)))
print('Good job everybody!')


print('hell')