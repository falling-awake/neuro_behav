import time
import numpy as np
import tifffile as tif
import numpy as np
import pandas as pd
import os
import pystackreg
import tkinter
import dask
# from skimage import io
import matplotlib.pyplot as plt
import glob
import re
from natsort import natsorted
from os.path import join as pjoin
from matplotlib.widgets import Slider, Button
from functions import get_active_inactive_inds
import cupy as cp
# import skimage
import cv2
from mpl_toolkits.axes_grid1 import make_axes_locatable, inset_locator
from tkinter import filedialog
import warnings
import sys

def plot_opto_group(ax, condition, title):
    labels = [f.split('_')[0]+'_'+f.split('_')[1] for f in condition]
    h_opto_values = []
    fa_opto_values = []
    h_nonopto_values = []
    fa_nonopto_values = []
    color_palette = plt.cm.Dark2(np.linspace(0, 1, len(condition)))

    for session in condition:
        folder = analysis_folder + session
        behaviour_df = np.load(folder + '/behavior.pkl', allow_pickle=True)
        try:
            opto = behaviour_df.loc[behaviour_df.opto == True]
            non_opto = behaviour_df.loc[behaviour_df.opto == False]
            h_opto = len(opto.loc[opto.outcome == 'H'])/(len(opto.loc[opto.outcome == 'H']) + len(opto.loc[opto.outcome == 'M']))
            fa_opto = len(opto.loc[opto.outcome == 'FA'])/(len(opto.loc[opto.outcome == 'FA']) + len(opto.loc[opto.outcome == 'CR']))
            h_nonopto = len(non_opto.loc[non_opto.outcome == 'H'])/(len(non_opto.loc[non_opto.outcome == 'H']) + len(non_opto.loc[non_opto.outcome == 'M']))
            fa_nonopto = len(non_opto.loc[non_opto.outcome == 'FA'])/(len(non_opto.loc[non_opto.outcome == 'FA']) + len(non_opto.loc[non_opto.outcome == 'CR']))    
            h_opto_values.append(h_opto)
            fa_opto_values.append(fa_opto)
            h_nonopto_values.append(h_nonopto)
            fa_nonopto_values.append(fa_nonopto)
        except:
            non_opto = behaviour_df
            h_opto = np.nan
            fa_opto = np.nan
            h_nonopto = len(non_opto.loc[non_opto.outcome == 'H'])/(len(non_opto.loc[non_opto.outcome == 'H']) + len(non_opto.loc[non_opto.outcome == 'M']))
            fa_nonopto = len(non_opto.loc[non_opto.outcome == 'FA'])/(len(non_opto.loc[non_opto.outcome == 'FA']) + len(non_opto.loc[non_opto.outcome == 'CR']))    
            h_opto_values.append(h_opto)
            fa_opto_values.append(fa_opto)
            h_nonopto_values.append(h_nonopto)
            fa_nonopto_values.append(fa_nonopto)

    x = [1,2,3,4]
    w = 0.6
    y = [h_nonopto_values, h_opto_values, fa_nonopto_values, fa_opto_values]
    ax.bar(x,
        height=[np.mean(yi) for yi in y],
        yerr=[np.std(yi) for yi in y],    # error bars
        capsize=12, # error bar cap width in points
        width=w,    # bar width
        tick_label=["Hit Non-Opto", "Hit Opto", "FA Non-Opto", "FA Opto"], 
        alpha = 0.2
        #    color=(0,0,0,0),  # face color transparent
        #ecolor=colors,    # error bar colors; setting this raises an error for whatever reason.
        )

    print(labels)
    print(y[1])
    for i, (session_label, color) in enumerate(zip(labels, color_palette)):
        # distribute scatter randomly across whole width of bar
        session_data =  np.transpose(y)[i]
        ax.scatter(x,session_data, color = '0.8', label = labels[i])
        ax.plot(x[0:2], session_data[0:2], '-', color= '0.8')
        ax.plot(x[2:4], session_data[2:4], '-', color= '0.8')
        
    # ax.legend(loc = 'best', fancybox=True, framealpha=0.5)
    # ax.tick_params(axis='x', labelsize=14)
    # ax.tick_params(axis='y', labelsize=14)
    ax.set_ylabel('Performance')
    ax.spines['top'].set_visible(False)
    ax.spines['right'].set_visible(False)
    ax.set_title(title)

analysis_folder = 'E:/data/analysis/'
opto_visual = ['240430_YA021_rewardVisual_opto_session2__no_cam_MG', '240501_YA021_rewardVisual_opto__no_cam_MG', '240502_YA021_rewardVisual_opto__no_cam_MG', '240503_YA021_rewardVisual_opto__no_cam_MG', '240722_MG034__no_cam_MG', '240722_MG035_opto__no_cam_MG', '240723_MG034_opto__no_cam_MG', '240723_MG035_opto__no_cam_MG', '240725_MG034_opto__no_cam_MG', '240725_MG035_opto__no_cam_MG', '240726_MG034_opto__no_cam_MG', '240726_MG035_opto__no_cam_MG']
# opto_visual = ['240722_MG034__no_cam_MG', '240722_MG035_opto__no_cam_MG', '240723_MG034_opto__no_cam_MG', '240723_MG035_opto__no_cam_MG', '240725_MG034_opto__no_cam_MG', '240725_MG035_opto__no_cam_MG', '240726_MG034_opto__no_cam_MG', '240726_MG035_opto__no_cam_MG']

opto_tactile = ['240515_YA021_rewardTactile_opto__no_cam_MG', '240516_YA021_rewardTactile_opto__no_cam_MG', '240517_YA021_rewardTactile_opto__no_cam_MG','240808_MG034_rewardTactile_opto__no_cam_MG', '240808_MG035_rewardTactile_opto__no_cam_MG', '240809_MG034_rewardTactile_opto__no_cam_MG', '240809_MG035_rewardTactile_opto__no_cam_MG', '240811_MG034_rewardTactile_opto__no_cam_MG', '240811_MG035_rewardTactile_opto__no_cam_MG', '240813_MG035_rewardTactile_opto__no_cam_MG', '240814_MG035_rewardTactile_opto__no_cam_MG']
control = ['240423_YA021_rewardVisual__no_cam_MG', '240424_YA021_rewardVisual__no_cam_MG', '240425_YA021_rewardVisual__no_cam_MG', '240426_YA021_rewardVisual__no_cam_MG']

for folder in control:
    a = analysis_folder + folder
    print('Folder {} exists = {}'.format(a, os.path.exists(a))) 
print('/n correct')
for folder in opto_visual:
    a = analysis_folder + folder
    print('Folder {} exists = {}'.format(a, os.path.exists(a))) 
print('/n correct')
for folder in opto_tactile:
    a = analysis_folder + folder
    print('Folder {} exists = {}'.format(a, os.path.exists(a))) 
print('/n correct')

plt.style.use('default')


conditions = [opto_visual, opto_tactile]
titles = ['Opto Attend Visual', 'Opto Attend Tactile']
fig, axes = plt.subplots(1, len(conditions),figsize = [16,9])
for i, axi in enumerate(axes.flat):
    plot_opto_group(ax = axi, condition = conditions[i], title = titles[i])
    axi.set_ylim([0, 1.05])
    axi.grid(axis = 'y')
    axi.tick_params(axis='x', labelrotation=15)
    axi.label_outer()

fig.tight_layout()
plt.show()
print('FUCK PYTHON AND MICROSOFT')

fig, ax = plt.subplots(figsize = [16,9])
condition = opto_visual
labels = [f.split('_')[0]+'_'+f.split('_')[1] for f in condition]
color_palette = plt.cm.Dark2(np.linspace(0, 1, len(condition)))

h_v_opto_values, h_vs_opto_values = list(), list()
fa_n_opto_values, fa_s_opto_values = list(), list()
h_v_nonopto_values, h_vs_nonopto_values = list(), list()
fa_n_nonopto_values, fa_s_nonopto_values = list(), list()

for session in condition:
    folder = analysis_folder + session
    behaviour_df = np.load(folder + '/behavior.pkl', allow_pickle=True)
    opto = behaviour_df.loc[behaviour_df.opto == True]
    non_opto = behaviour_df.loc[behaviour_df.opto == False]

    h_v_opto = len(opto.loc[(opto.outcome == 'H')&(opto.stimulus == 'visual')])/(len(opto.loc[(opto.outcome == 'H')&(opto.stimulus == 'visual')]) + len(opto.loc[(opto.outcome == 'M')&(opto.stimulus == 'visual')]))
    h_v_opto_values.append(h_v_opto)

    h_vs_opto = len(opto.loc[(opto.outcome == 'H')&(opto.stimulus == 'visual_and_somatosensory')])/(len(opto.loc[(opto.outcome == 'H')&(opto.stimulus == 'visual_and_somatosensory')]) + len(opto.loc[(opto.outcome == 'M')&(opto.stimulus == 'visual_and_somatosensory')]))
    h_vs_opto_values.append(h_vs_opto)

    h_v_nonopto = len(non_opto.loc[(non_opto.outcome == 'H')&(non_opto.stimulus == 'visual')])/(len(non_opto.loc[(non_opto.outcome == 'H')&(non_opto.stimulus == 'visual')]) + len(non_opto.loc[(non_opto.outcome == 'M')&(non_opto.stimulus == 'visual')]))
    h_v_nonopto_values.append(h_v_nonopto)

    h_vs_nonopto = len(non_opto.loc[(non_opto.outcome == 'H')&(non_opto.stimulus == 'visual_and_somatosensory')])/(len(non_opto.loc[(non_opto.outcome == 'H')&(non_opto.stimulus == 'visual_and_somatosensory')]) + len(non_opto.loc[(non_opto.outcome == 'M')&(non_opto.stimulus == 'visual_and_somatosensory')]))
    h_vs_nonopto_values.append(h_vs_nonopto)

    fa_n_opto = len(opto.loc[(opto.outcome == 'FA')&(opto.stimulus == 'none')])/(len(opto.loc[(opto.outcome == 'FA')&(opto.stimulus == 'none')]) + len(opto.loc[(opto.outcome == 'CR')&(opto.stimulus == 'none')]))
    fa_n_opto_values.append(fa_n_opto)

    fa_s_opto = len(opto.loc[(opto.outcome == 'FA')&(opto.stimulus == 'somatosensory')])/(len(opto.loc[(opto.outcome == 'FA')&(opto.stimulus == 'somatosensory')]) + len(opto.loc[(opto.outcome == 'CR')&(opto.stimulus == 'somatosensory')]))
    fa_s_opto_values.append(fa_s_opto)

    fa_n_nonopto = len(non_opto.loc[(non_opto.outcome == 'FA')&(non_opto.stimulus == 'none')])/(len(non_opto.loc[(non_opto.outcome == 'FA')&(non_opto.stimulus == 'none')]) + len(non_opto.loc[(non_opto.outcome == 'CR')&(non_opto.stimulus == 'none')]))
    fa_n_nonopto_values.append(fa_n_nonopto)

    fa_s_nonopto = len(non_opto.loc[(non_opto.outcome == 'FA')&(non_opto.stimulus == 'somatosensory')])/(len(non_opto.loc[(non_opto.outcome == 'FA')&(non_opto.stimulus == 'somatosensory')]) + len(non_opto.loc[(non_opto.outcome == 'CR')&(non_opto.stimulus == 'somatosensory')]))
    fa_s_nonopto_values.append(fa_s_nonopto)


x = [1,2,3,4, 5, 6, 7, 8]
w = 0.6
y = [h_v_nonopto_values, h_v_opto_values, h_vs_nonopto_values, h_vs_opto_values, fa_n_nonopto_values, fa_n_opto_values, fa_s_nonopto_values, fa_s_opto_values]

ax.bar(x,
    height=[np.mean(yi) for yi in y],
    yerr=[np.std(yi) for yi in y],    # error bars
    capsize=12, # error bar cap width in points
    width=w,    # bar width
    tick_label=["Hit V Non-Opto", "Hit V Opto", "Hit VS Non-Opto", "Hit VS Opto", "FA N Non-Opto", "FA N Opto", "FA S Non-Opto", "FA S Opto"], 
    alpha = 0.2
    #    color=(0,0,0,0),  # face color transparent
    #ecolor=colors,    # error bar colors; setting this raises an error for whatever reason.
    )


for i, (session_label, color) in enumerate(zip(labels, color_palette)):
    # distribute scatter randomly across whole width of bar
    session_data = np.transpose(y)[i]
    ax.scatter(x, np.transpose(y)[i], color = color, label = labels[i])
    ax.plot(x[0:2], session_data[0:2], '-', color=color)
    ax.plot(x[2:4], session_data[2:4], '-', color=color)
    ax.plot(x[4:6], session_data[4:6], '-', color=color)
    ax.plot(x[6:8], session_data[6:8], '-', color=color)

ax.legend(loc = 'best', fancybox=True, framealpha=0.5)
# ax.tick_params(axis='x', labelsize=14)
# ax.tick_params(axis='y', labelsize=14)
ax.set_ylabel('Performance')
ax.spines['top'].set_visible(False)
ax.spines['right'].set_visible(False)
ax.set_ylim([0, 1.05])
ax.grid(axis = 'y')
ax.tick_params(axis='x', labelrotation=15)
ax.label_outer()

fig.suptitle('Hit/False Alarm per stimulus opto sessions (15-18mW) Attend Visual', fontsize = 20)
fig.tight_layout()
plt.show()

print('FUCK PYTHON')

fig, ax = plt.subplots(figsize = [16,9])
condition = opto_tactile
labels = [f.split('_')[0]+'_'+f.split('_')[1] for f in condition]
color_palette = plt.cm.Dark2(np.linspace(0, 1, len(condition)))

fa_v_opto_values, h_vs_opto_values = list(), list()
fa_n_opto_values, h_s_opto_values = list(), list()
fa_v_nonopto_values, h_vs_nonopto_values = list(), list()
fa_n_nonopto_values, h_s_nonopto_values = list(), list()

for session in condition:
    folder = analysis_folder + session
    behaviour_df = np.load(folder + '/behavior.pkl', allow_pickle=True)
    opto = behaviour_df.loc[behaviour_df.opto == True]
    non_opto = behaviour_df.loc[behaviour_df.opto == False]

    fa_v_opto = len(opto.loc[(opto.outcome == 'FA')&(opto.stimulus == 'visual')])/(len(opto.loc[(opto.outcome == 'FA')&(opto.stimulus == 'visual')]) + len(opto.loc[(opto.outcome == 'CR')&(opto.stimulus == 'visual')]))
    fa_v_opto_values.append(fa_v_opto)

    h_vs_opto = len(opto.loc[(opto.outcome == 'H')&(opto.stimulus == 'visual_and_somatosensory')])/(len(opto.loc[(opto.outcome == 'H')&(opto.stimulus == 'visual_and_somatosensory')]) + len(opto.loc[(opto.outcome == 'M')&(opto.stimulus == 'visual_and_somatosensory')]))
    h_vs_opto_values.append(h_vs_opto)

    fa_v_nonopto = len(non_opto.loc[(non_opto.outcome == 'FA')&(non_opto.stimulus == 'visual')])/(len(non_opto.loc[(non_opto.outcome == 'FA')&(non_opto.stimulus == 'visual')]) + len(non_opto.loc[(non_opto.outcome == 'CR')&(non_opto.stimulus == 'visual')]))
    fa_v_nonopto_values.append(fa_v_nonopto)

    h_vs_nonopto = len(non_opto.loc[(non_opto.outcome == 'H')&(non_opto.stimulus == 'visual_and_somatosensory')])/(len(non_opto.loc[(non_opto.outcome == 'H')&(non_opto.stimulus == 'visual_and_somatosensory')]) + len(non_opto.loc[(non_opto.outcome == 'M')&(non_opto.stimulus == 'visual_and_somatosensory')]))
    h_vs_nonopto_values.append(h_vs_nonopto)

    fa_n_opto = len(opto.loc[(opto.outcome == 'FA')&(opto.stimulus == 'none')])/(len(opto.loc[(opto.outcome == 'FA')&(opto.stimulus == 'none')]) + len(opto.loc[(opto.outcome == 'CR')&(opto.stimulus == 'none')]))
    fa_n_opto_values.append(fa_n_opto)

    h_s_opto = len(opto.loc[(opto.outcome == 'H')&(opto.stimulus == 'somatosensory')])/(len(opto.loc[(opto.outcome == 'H')&(opto.stimulus == 'somatosensory')]) + len(opto.loc[(opto.outcome == 'M')&(opto.stimulus == 'somatosensory')]))
    h_s_opto_values.append(h_s_opto)

    fa_n_nonopto = len(non_opto.loc[(non_opto.outcome == 'FA')&(non_opto.stimulus == 'none')])/(len(non_opto.loc[(non_opto.outcome == 'FA')&(non_opto.stimulus == 'none')]) + len(non_opto.loc[(non_opto.outcome == 'CR')&(non_opto.stimulus == 'none')]))
    fa_n_nonopto_values.append(fa_n_nonopto)

    h_s_nonopto = len(non_opto.loc[(non_opto.outcome == 'H')&(non_opto.stimulus == 'somatosensory')])/(len(non_opto.loc[(non_opto.outcome == 'H')&(non_opto.stimulus == 'somatosensory')]) + len(non_opto.loc[(non_opto.outcome == 'M')&(non_opto.stimulus == 'somatosensory')]))
    h_s_nonopto_values.append(h_s_nonopto)


x = [1,2,3,4, 5, 6, 7, 8]
w = 0.6
y = [h_s_nonopto_values, h_s_opto_values, h_vs_nonopto_values, h_vs_opto_values, fa_n_nonopto_values, fa_n_opto_values, fa_v_nonopto_values, fa_v_opto_values]

ax.bar(x,
    height=[np.mean(yi) for yi in y],
    yerr=[np.std(yi) for yi in y],    # error bars
    capsize=12, # error bar cap width in points
    width=w,    # bar width
    tick_label=["Hit S Non-Opto", "Hit S Opto", "Hit VS Non-Opto", "Hit VS Opto", "FA N Non-Opto", "FA N Opto", "FA V Non-Opto", "FA V Opto"], 
    alpha = 0.2
    #    color=(0,0,0,0),  # face color transparent
    #ecolor=colors,    # error bar colors; setting this raises an error for whatever reason.
    )


for i, (session_label, color) in enumerate(zip(labels, color_palette)):
    # distribute scatter randomly across whole width of bar
    session_data = np.transpose(y)[i]
    ax.scatter(x, np.transpose(y)[i], color = color, label = labels[i])
    ax.plot(x[0:2], session_data[0:2], '-', color=color)
    ax.plot(x[2:4], session_data[2:4], '-', color=color)
    ax.plot(x[4:6], session_data[4:6], '-', color=color)
    ax.plot(x[6:8], session_data[6:8], '-', color=color)

ax.legend(loc = 'best', fancybox=True, framealpha=0.5)
# ax.tick_params(axis='x', labelsize=14)
# ax.tick_params(axis='y', labelsize=14)
ax.set_ylabel('Performance')
ax.spines['top'].set_visible(False)
ax.spines['right'].set_visible(False)
ax.set_ylim([0, 1.05])
ax.grid(axis = 'y')
ax.tick_params(axis='x', labelrotation=15)
ax.label_outer()

fig.suptitle('Hit/False Alarm per stimulus opto sessions (15-18mW) Attend Tactile', fontsize = 20)
fig.tight_layout()
plt.show()
print('FUCK PYTHON')