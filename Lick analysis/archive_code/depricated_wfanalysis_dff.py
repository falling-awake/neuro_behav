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
from matplotlib.backends.backend_agg import FigureCanvasAgg as FigureCanvas

import cv2

bkrunch = '//bkrunch/50t/data/'
bkrunch2 = 'E:/data/'
date = '230209'
animal = 'MG014'
suffix = 'no_cam_MG'
session = 'run00_145807'
taskType = 'tactile' # or 'tactile'
folder_name = date + '_' + animal + '__' + suffix

# experiment specific
fps = 25
pre_stim = 2
stim = 2
response = 2
punishment = 4


# data_folder = bkrunch + '1photon/raw/' + folder_name + '/'
data_folder = bkrunch2 + '1photon/raw/' + folder_name + '/'
if os.path.exists(data_folder):
    os.chdir(data_folder)
    movies = data_folder + 'movies/'
    if not os.path.exists(movies):
        os.mkdir(movies)
files = [f for f in os.listdir(data_folder) if os.path.isfile(os.path.join(data_folder, f))]
averages_tiff = [f for f in files if 'tif' in f]
session_averages = [f for f in averages_tiff if session in f]


f0_frames = np.arange(np.ceil(fps/2), fps*1 + np.ceil(fps/2)).astype(int)
ones_ind = np.arange(fps*pre_stim, fps*pre_stim+fps).astype(int)
halfs_ind = np.arange(fps*pre_stim, fps*pre_stim+np.ceil(fps/2)).astype(int)
ind = np.arange(fps*pre_stim, fps*pre_stim + fps*stim).astype(int)
dff_all = []
min_frames = np.empty(shape = (len(session_averages), 512, 512))
max_frames = np.empty(shape = (len(session_averages), 512, 512))
fig = plt.figure()
ax1 = plt.subplot2grid((4, 2), (0, 0), colspan=1)
ax2 = plt.subplot2grid((4, 2), (0, 1), colspan=1)
ax3 = plt.subplot2grid((4, 2), (1, 0), colspan=1)
ax4 = plt.subplot2grid((4, 2), (1, 1), colspan=1)
ax5 = plt.subplot2grid((4, 2), (2, 0), colspan=1)
ax6 = plt.subplot2grid((4, 2), (2, 1), colspan=1)
ax7 = plt.subplot2grid((4, 2), (3, 0), colspan=1)
ax8 = plt.subplot2grid((4, 2), (3, 1), colspan=1)
ax = [ax1, ax2, ax3, ax4, ax5, ax6, ax7, ax8]
cmins = []
cmaxs = []
images = []
df_all = []

average_stimulus = dict()
count = 0
for tiff_i in range(len(session_averages)):
    tiff = session_averages[tiff_i]
    if 'visual_and_somatosensory' in tiff:
        stimulus = 'visual_and_somatosensory'
    else:
        stimulus = tiff.split('_')[-2]
    outcome = tiff.split('_')[-1].split('.')[0]
    average = io.imread(tiff)
    key = 'stimulus_'+stimulus
    if count < 1:
        average_stimulus[key] = average
        count = count + 1
    else:
        min_frames = np.min([average_stimulus[key].shape[0], average.shape[0]])
        average_stimulus[key] = average_stimulus[key][0:min_frames, :, :]
        average = average[0:min_frames, :, :]
        temp = (average_stimulus[key] + average)/2
        average_stimulus[key] = temp
        count = 0
        print('debug')


for tiff_i in range(len(session_averages)):
    tiff = session_averages[tiff_i]
    if 'visual_and_somatosensory' in tiff:
        stimulus = 'visual_and_somatosensory'
    else:
        stimulus = tiff.split('_')[-2]
    outcome = tiff.split('_')[-1].split('.')[0]
    average = io.imread(tiff)
    # f0 = np.mean(average[f0_frames, :, :], axis = 0)
    key = 'stimulus_'+stimulus
    f0 = np.mean(average_stimulus[key][f0_frames, :, :], axis = 0)
    df = np.subtract(average, f0)
    dff = np.empty(shape = df.shape)
    for i in range(df.shape[0]):
        dff[i, :, :] = np.divide(df[i, :, :], f0)
    stim1s = np.mean(df[ones_ind, :, :], axis = 0)
    stim_halfs = np.mean(df[halfs_ind, :, :], axis = 0)
    # if taskType == 'tactile' and (stimulus == 'somatosensory' or stimulus == 'visual_and_somatosensory'):
    #     halfs_ind = np.arange(fps*pre_stim+np.ceil(fps/2), fps*pre_stim+2*np.ceil(fps/2)).astype(int)
    #     ones_ind = np.arange(fps*pre_stim+np.ceil(fps/2), fps*pre_stim+fps+np.ceil(fps/2)).astype(int)
    #     stim_halfs = np.mean(df[halfs_ind, :, :], axis = 0)
    #     stim1s = np.mean(df[ones_ind, :, :], axis = 0)
    plot_tiff = ax[tiff_i].imshow(stim_halfs, cmap = 'plasma')
    images.append(plot_tiff)
    colbar = plt.colorbar(plot_tiff,ax=ax[tiff_i])
    cmins.append(colbar.vmin)
    cmaxs.append(colbar.vmax)
    ax[tiff_i].tick_params(labelbottom=False, labelleft=False, axis = 'both', bottom = False, top = False, left = False)
    tit = tiff.split('_')[-1].split('.')[0]
    ax[tiff_i].set_title(tit)
    
    # min_frames[tiff_i, :, :] = np.min(dff, axis = 0)
    # max_frames[tiff_i, :, :] = np.max(dff, axis = 0)
    # # Normalize the data to the range [0, 1] for each frame separately
    # print('debug')
    
    
    # dat = {'dF': df, 'dFF': dff, 'stimulus': stimulus, 'outcome': outcome}
    # df_all.append(dat)

for im in images:
    # im.set_clim(0, 1)
    # im.set_clim(np.min(cmins), np.max(cmaxs))
    # im.set_clim(0, np.max(cmaxs))
    # im.set_clim(-12237.16, 29170.759999999984)
    # im.set_clim(-16838.600000000002, 25993.787692307684)
    im.set_clim(-17972.750769230763, 26537.707692307697)

fig, ax = plt.subplots(1,4, figsize = [16,9])
count = 0
images = []
cmins = []
cmaxs = []
for key in average_stimulus.keys():
    average = average_stimulus[key]
    f0 = np.mean(average_stimulus[key][f0_frames, :, :], axis = 0)
    df = np.subtract(average, f0)
    dff = np.empty(shape = df.shape)
    for i in range(df.shape[0]):
        dff[i, :, :] = np.divide(df[i, :, :], f0)
    stim1s = np.mean(df[ones_ind, :, :], axis = 0)
    stim_halfs = np.mean(df[halfs_ind, :, :], axis = 0)
    plot_tiff = ax[count].imshow(stim1s, cmap = 'plasma')
    images.append(plot_tiff)
    colbar = plt.colorbar(plot_tiff,ax=ax[count])
    cmins.append(colbar.vmin)
    cmaxs.append(colbar.vmax)
    ax[count].tick_params(labelbottom=False, labelleft=False, axis = 'both', bottom = False, top = False, left = False)
    ax[count].set_title(key)
    count = count + 1 



print('Debug')
df_all = np.array(df_all)
np.save('df_data.npy', df_all)

if taskType == 'visual':
    v_s_hit_ind = [i for i in range(len(df_all)) if ('visual_and_somatosensory' in df_all[i].values()) and ('H' in df_all[i].values())][0]
    v_hit_ind = [i for i in range(len(df_all)) if ('visual' in df_all[i].values()) and ('H' in df_all[i].values())][0]
    n_fa_ind = [i for i in range(len(df_all)) if ('none' in df_all[i].values()) and ('FA' in df_all[i].values())][0]
    s_cr_ind = [i for i in range(len(df_all)) if ('somatosensory' in df_all[i].values()) and ('CR' in df_all[i].values())][0]

    s_map = np.mean(df_all[v_s_hit_ind]['dFF'][halfs_ind, :, :], axis = 0) - np.mean(df_all[v_hit_ind]['dFF'][halfs_ind, :, :], axis = 0)
    v_s_map = np.mean(df_all[v_s_hit_ind]['dFF'][halfs_ind, :, :], axis = 0) - np.mean(df_all[n_fa_ind]['dFF'][halfs_ind, :, :], axis = 0)
    v_map = np.mean(df_all[v_hit_ind]['dFF'][halfs_ind, :, :], axis = 0) - np.mean(df_all[n_fa_ind]['dFF'][halfs_ind, :, :], axis = 0)
    s_map2  = np.mean(df_all[s_cr_ind]['dFF'][halfs_ind, :, :], axis = 0) - np.mean(df_all[n_fa_ind]['dFF'][halfs_ind, :, :], axis = 0)

    mapss = [s_map, v_s_map, v_map, s_map2]

else:
    v_s_hit_ind = [i for i in range(len(df_all)) if ('visual_and_somatosensory' in df_all[i].values()) and ('H' in df_all[i].values())][0]
    s_hit_ind = [i for i in range(len(df_all)) if ('somatosensory' in df_all[i].values()) and ('H' in df_all[i].values())][0]
    v_cr_ind = [i for i in range(len(df_all)) if ('visual' in df_all[i].values()) and ('CR' in df_all[i].values())][0]
    n_cr_ind = [i for i in range(len(df_all)) if ('none' in df_all[i].values()) and ('CR' in df_all[i].values())][0]
    n_fa_ind = [i for i in range(len(df_all)) if ('none' in df_all[i].values()) and ('FA' in df_all[i].values())][0]

    v_map = np.mean(df_all[v_s_hit_ind]['dFF'][halfs_ind, :, :], axis = 0) - np.mean(df_all[s_hit_ind]['dFF'][halfs_ind, :, :], axis = 0)
    v_map2 = np.mean(df_all[v_cr_ind]['dFF'][halfs_ind, :, :], axis = 0) - np.mean(df_all[n_cr_ind]['dFF'][halfs_ind, :, :], axis = 0)
    s_map = np.mean(df_all[s_hit_ind]['dFF'][halfs_ind, :, :], axis = 0) - np.mean(df_all[n_fa_ind]['dFF'][halfs_ind, :, :], axis = 0)
    v_s_map = np.mean(df_all[v_s_hit_ind]['dFF'][halfs_ind, :, :], axis = 0) - np.mean(df_all[n_fa_ind]['dFF'][halfs_ind, :, :], axis = 0)

    mapss = [v_map, v_map2, s_map, v_s_map]


print('debug')
fig = plt.figure()
ax1 = plt.subplot2grid((2, 2), (0, 0), colspan=1)
ax2 = plt.subplot2grid((2, 2), (0, 1), colspan=1)
ax3 = plt.subplot2grid((2, 2), (1, 0), colspan=1)
ax4 = plt.subplot2grid((2, 2), (1, 1), colspan=1)
ax = [ax1, ax2, ax3, ax4]
plotted_mapps = list()
cmins = list()
cmaxs = list()
for axi in range(len(ax)):
    plot_map = ax[axi].imshow(mapss[axi], cmap = 'bwr') # plasma, jet
    plotted_mapps.append(plot_map)
    colbar = plt.colorbar(plot_map,ax=ax[axi])
    ax[axi].tick_params(labelbottom=False, labelleft=False, axis = 'both', bottom = False, top = False, left = False)
    cmins.append(colbar.vmin)
    cmaxs.append(colbar.vmax)

for plot_mapi in plotted_mapps:
    # im.set_clim(0, 1)
    # im.set_clim(np.min(cmins), np.max(cmaxs))
    # im.set_clim(0, np.max(cmaxs))
    # plot_mapi.set_clim(np.min(cmins), np.max(cmaxs))
    plot_mapi.set_clim(-0.75, 0.75)

    # im.set_clim(-16838.600000000002, 25993.787692307684)


# min_frame = np.min(min_frames, axis = 0)
# max_frame = np.max(max_frames, axis = 0)
# for combo_i in range(len(session_averages)):
#     dff = dff_all[combo_i]
#     normalized_dff = np.subtract(dff, min_frame)
#     denominator = np.subtract(max_frame, min_frame)
#     for i in range(normalized_dff.shape[0]):
#         data = np.divide(normalized_dff[i, :, :], denominator)
#         normalized_dff[i, :, :] = data
#     # normalized_dff = normalized_dff*2-1
#     colormap_frames = []
#     for i in range(normalized_dff.shape[0]):
#         normalized_frame = np.uint8(normalized_dff[i, :, :] * 255)
#         colormap = cv2.applyColorMap(normalized_frame, cv2.COLORMAP_JET)
#         colormap_frames.append(colormap)
#     # Save the resulting colormap frames as a video
#     tiff = session_averages[combo_i]
#     writer = cv2.VideoWriter(movies + tiff.split('.')[0] + "_dff.avi", cv2.VideoWriter_fourcc(*"MJPG"), fps, (dff.shape[1], dff.shape[2]))
#     for frame in colormap_frames:
#         writer.write(frame)
#     writer.release()
#     ind_0to05 = np.arange(fps*pre_stim, fps*pre_stim+np.ceil(fps/2)).astype(int)
#     ind_0to1 = np.arange(fps*pre_stim, fps*pre_stim+fps).astype(int)
#     ind_min05to05 = np.arange(fps*pre_stim-np.ceil(fps/2), fps*pre_stim-np.ceil(fps/2)+fps).astype(int)
#     stim_0to05 = np.mean(normalized_dff[ind_0to05, :, :], axis = 0)
#     stim_0to1 = np.mean(normalized_dff[ind_0to05, :, :], axis = 0)
#     stim_min05to05 = np.mean(normalized_dff[ind_min05to05, :, :], axis = 0)
#     stim = np.mean(normalized_dff[ind, :, :], axis = 0)
#     # stim_0to05 = np.mean(dff_all[combo_i][ind_0to05, :, :], axis = 0)
#     # stim_0to1 = np.mean(dff_all[combo_i][ind_0to05, :, :], axis = 0)
#     # stim_min05to05 = np.mean(dff_all[combo_i][ind_min05to05, :, :], axis = 0)
#     # stim = np.mean(normalized_dff[ind, :, :], axis = 0)
#     fig = plt.figure()
#     plt.imshow(stim_0to05, cmap = 'jet', vmin = 0, vmax = 1)
#     plt.colorbar()
#     plt.title('Stimulus: {}, outcome {}'.format(tiff.split('_')[-2], tiff.split('_')[-1].split('.')[0]))
#     plt.savefig(movies + tiff.split('.')[0] + '_stim_from0_to_05_dff.png')
    
#     fig = plt.figure()
#     plt.imshow(stim_0to1, cmap = 'jet', vmin = 0, vmax = 1)
#     plt.colorbar()
#     plt.title('Stimulus: {}, outcome {}'.format(tiff.split('_')[-2], tiff.split('_')[-1].split('.')[0]))
#     plt.savefig(movies + tiff.split('.')[0] + '_stim_from0_to_1_dff.png')

#     fig = plt.figure()
#     plt.imshow(stim_min05to05, cmap = 'jet', vmin = 0, vmax = 1)
#     plt.colorbar()
#     plt.title('Stimulus: {}, outcome {}'.format(tiff.split('_')[-2], tiff.split('_')[-1].split('.')[0]))
#     plt.savefig(movies + tiff.split('.')[0] + '_stim_from_min05_to_05_dff.png')

#     fig = plt.figure()
#     plt.imshow(stim, cmap = 'jet', vmin = 0, vmax = 1)
#     plt.colorbar()
#     plt.title('Stimulus: {}, outcome {}'.format(tiff.split('_')[-2], tiff.split('_')[-1].split('.')[0]))
#     plt.savefig(movies + tiff.split('.')[0] + '_stim_2s_dff.png')

    # normalized_data = np.zeros_like(dff, dtype=np.float32)
    # normalized_dff = np.subtract(dff, np.min(dff, axis = 0))
    # denominator = np.subtract(np.max(dff, axis = 0), np.min(dff, axis = 0))
    # for i in range(normalized_dff.shape[0]):
    #     data = np.divide(normalized_dff[i, :, :], denominator)
    #     normalized_dff[i, :, :] = data
    # # range -1 to 1
    # normalized_dff = normalized_dff*2-1
    # # for i in range(dff.shape[0]):
    # #     frame = dff[i, :, :]
    # #     normalized_frame = (frame - np.min(frame)) / (np.max(frame) - np.min(frame))
    # #     normalized_data[i, :, :] = normalized_frame
    # # print('debug')
    # # stim = np.mean(normalized_data[ind, :, :], axis = 0)
    # # fig = plt.figure()
    # # plt.imshow(stim, cmap = 'jet', vmin = 0, vmax = 1)
    # # plt.colorbar()
    # # plt.title('Stimulus: {}, outcome {}'.format(tiff.split('_')[-2], tiff.split('_')[-1].split('.')[0]))
    # # plt.savefig(movies + tiff.split('.')[0] + '_stim_2s_dff.png')

    # stim = np.mean(normalized_dff[ind, :, :], axis = 0)
    # fig = plt.figure()
    # plt.imshow(stim, cmap = 'jet', vmin = -1, vmax = 1)
    # plt.colorbar()
    # plt.title('Stimulus: {}, outcome {}'.format(tiff.split('_')[-2], tiff.split('_')[-1].split('.')[0]))
    # plt.savefig(movies + tiff.split('.')[0] + '_stim_2s_dff_v3.png')
    # # Apply the "Jet" colormap to each frame separately
    # colormap_frames = []
    # for i in range(normalized_dff.shape[0]):
    #     normalized_frame = np.uint8(normalized_dff[i, :, :] * 255)
    #     colormap = cv2.applyColorMap(normalized_frame, cv2.COLORMAP_JET)
    #     colormap_frames.append(colormap)
    # # Save the resulting colormap frames as a video
    # writer = cv2.VideoWriter(movies + tiff.split('.')[0] + "_dff_v3.avi", cv2.VideoWriter_fourcc(*"MJPG"), fps, (dff.shape[1], dff.shape[2]))
    # for frame in colormap_frames:
    #     writer.write(frame)
    # writer.release()
    # # mat = cv2.normalize(dff, None, 0, 256, cv2.NORM_MINMAX, cv2.CV_16U)
    # # video = cv2.VideoWriter('video.mp4', cv2.VideoWriter_fourcc('A','V','C','1'), 1, (mat.shape[1],mat.shape[2]))

    # # # loop over your images
    # # for i in range(mat.shape[0]):

    # #     fig = plt.figure()
    # #     plt.imshow(mat[i], cmap='coolwarm')

    # #     # put pixel buffer in numpy array
    # #     canvas = FigureCanvas(fig)
    # #     canvas.draw()
    # #     mat = np.array(canvas.renderer._renderer)
    # #     mat = cv2.cvtColor(mat, cv2.COLOR_RGB2BGR)

    # #     # write frame to video
    # #     video.write(mat)

    # # # close video writer
    # # cv2.destroyAllWindows()
    # # video.release()

    # # fig = plt.figure()
    # # frames = []
    # # for frame_i in range(dff.shape[0]):
    # #     frames.append([plt.imshow(dff[frame_i], cmap = 'coolwarm', vmin = 0, vmax = 0.8, animated = True)])
    # # ani = animation.ArtistAnimation(fig, frames, blit=True, repeat_delay=1000)
    # # plt.show()


    # # dff_int = cv2.normalize(dff, None, 0, 2**16, cv2.NORM_MINMAX, cv2.CV_16U)
    # # dff_int_noprestim = dff_int[f0_frames[-1]+1:, :, :]
    # # dff_int_stimonly = dff_int[ind, :, :]
    # # imwrite(movies + tiff.split('.')[0] + '_dff.tif', dff_int, imagej=True, metadata={'axes': 'TYX', 'fps': fps})
    # # imwrite(movies + tiff.split('.')[0] + '_dff_noprestim.tif', dff_int_noprestim, imagej=True, metadata={'axes': 'TYX', 'fps': fps})
    # # imwrite(movies + tiff.split('.')[0] + '_dff_stimonly.tif', dff_int_stimonly, imagej=True, metadata={'axes': 'TYX', 'fps': fps})
    # print('debug')
print('Everything done')
