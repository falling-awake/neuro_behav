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
from scipy import ndimage as ndi
from pystackreg import StackReg
from matplotlib.backends.backend_agg import FigureCanvasAgg as FigureCanvas
import cv2


# experiment specific
fps = 25
pre_stim = 2
stim = 2
response = 2
punishment = 4

ones_ind = np.arange(fps*pre_stim, fps*pre_stim+fps).astype(int)
halfs_ind = np.arange(fps*pre_stim, fps*pre_stim+np.ceil(fps/2)).astype(int)
ind = np.arange(fps*pre_stim, fps*pre_stim + fps*stim).astype(int)

visual_file = 'C:\\Users\\mihaela\\Desktop\\' + '230202_MG014_df_data.npy'
tactile_file = 'C:\\Users\\mihaela\\Desktop\\' + '230209_MG014_df_data.npy'
transformation_file = 'C:\\Users\\mihaela\\Desktop\\' + 'transformation.npy'

visual_task = np.load(visual_file, allow_pickle=True)
tactile_task = np.load(tactile_file, allow_pickle=True)
transfromation_data = np.load(transformation_file, allow_pickle=True)

v_s_hit_vis_ind = [i for i in range(len(visual_task)) if ('visual_and_somatosensory' in visual_task[i].values()) and ('H' in visual_task[i].values())][0]
v_s_hit_tac_ind = [i for i in range(len(tactile_task)) if ('visual_and_somatosensory' in tactile_task[i].values()) and ('H' in tactile_task[i].values())][0]
s_hit_ind = [i for i in range(len(tactile_task)) if ('somatosensory' in tactile_task[i].values()) and ('H' in tactile_task[i].values())][0]
n_fa_vis_ind = [i for i in range(len(visual_task)) if ('none' in visual_task[i].values())][0]
v_s_map_visual = np.mean(visual_task[v_s_hit_vis_ind]['dFF'][halfs_ind, :, :], axis = 0) - np.mean(visual_task[n_fa_vis_ind]['dFF'][halfs_ind, :, :], axis = 0)
v_s_map_tactile = np.mean(tactile_task[v_s_hit_tac_ind]['dFF'][halfs_ind, :, :], axis = 0) - np.mean(tactile_task[n_fa_vis_ind]['dFF'][halfs_ind, :, :], axis = 0)

def nanpad(matrix):
    nanpadded = np.empty_like(matrix)
    nanpadded.fill(np.nan)
    nanpadded[133:416, 90:400] = matrix[133:416, 90:400]
    nanpadded = np.ma.array(nanpadded, mask = np.isnan(nanpadded))
    return nanpadded

def nanpad_unmasked(matrix):
    nanpadded = np.empty_like(matrix)
    nanpadded.fill(np.nan)
    nanpadded[133:416, 90:400] = matrix[133:416, 90:400]
    return nanpadded

## nan-padding
nanpad_reference = nanpad_unmasked(transfromation_data[0]['reference'])
nanpad_toregister =  nanpad_unmasked(transfromation_data[0]['to_register'])

## nan-padding the dFF maps as well, perhaps gonna help the mse
v_s_map_visual_nanpad = nanpad(v_s_map_visual)
v_s_map_tactile_nanpad = nanpad(v_s_map_tactile)

# cropped_reference = np.empty(shape = transfromation_data[0]['reference'][133:416, 90:400].shape)
# cropped_toregister = np.empty(shape = transfromation_data[0]['to_register'][133:416, 90:400].shape)

## first try different registrations and compare results
sr = StackReg(StackReg.RIGID_BODY)
sr.register(transfromation_data[0]['reference'], transfromation_data[0]['to_register'])
register_rigid = sr.transform(transfromation_data[0]['to_register'])
register_rigid_dff = sr.transform(np.mean(tactile_task[v_s_hit_tac_ind]['dFF'][halfs_ind, :, :], axis = 0))
register_rigid_map = sr.transform(v_s_map_tactile)
fig = plt.figure()
plt_rigid = plt.imshow(transfromation_data[0]['reference'] - register_rigid, cmap = 'gray', vmin = -1000, vmax = 1000)
colbar_rigid = plt.colorbar()
plt.title('Rigid (reference - registered)')
fig = plt.figure()
plt.imshow(np.mean(visual_task[v_s_hit_tac_ind]['dFF'][halfs_ind, :, :], axis = 0) - register_rigid_dff, cmap = 'bwr', vmin = -0.75, vmax = 0.75)
plt.colorbar()
plt.title('V+S (visual task, hit) - V+S (tactile task, hit), rigid body')

## registration with nanpadding does not work ...
# sr_nan = StackReg(StackReg.RIGID_BODY)
# sr_nan.register(nanpad_reference, nanpad_toregister)
# register_rigid_nanpad = sr_nan.transform(nanpad_toregister)


## attempt to scale them  (this is not very precise)
min1, max1 = np.mean(visual_task[v_s_hit_tac_ind]['dFF'][halfs_ind, :, :], axis = 0).min(),  np.mean(visual_task[v_s_hit_tac_ind]['dFF'][halfs_ind, :, :], axis = 0).max()
min2, max2 = register_rigid_dff.min(), register_rigid_dff.max()
scaling_factor = (max1-min1)/(max2-min2)
rigid_dff_scaled = register_rigid_dff*scaling_factor
fig = plt.figure()
plt.imshow(np.mean(visual_task[v_s_hit_tac_ind]['dFF'][halfs_ind, :, :], axis = 0) - rigid_dff_scaled, cmap = 'bwr', vmin = -0.75, vmax = 0.75)
plt.colorbar()
plt.title('Scaling attempt')

# scaling attempt with nanpadding -> actually worse than original 
reference = np.mean(visual_task[v_s_hit_tac_ind]['dFF'][halfs_ind, :, :], axis = 0)
reference_nanpad = nanpad(reference)
registered_nanpad = nanpad(register_rigid_dff)
min1, max1 = reference.min(),  reference.max()
min2, max2 = registered_nanpad.min(), registered_nanpad.max()
scaling_factor = (max1-min1)/(max2-min2)
rigid_dff_scaled_nanpad = registered_nanpad*scaling_factor
fig = plt.figure()
plt.imshow(reference_nanpad - rigid_dff_scaled_nanpad, cmap = 'bwr', vmin = -0.75, vmax = 0.75)
plt.colorbar()
plt.title('Scaling attempt with nanpadding')

## attempt to scale them v2
p1_1, p99_1 = np.percentile(np.mean(visual_task[v_s_hit_tac_ind]['dFF'][halfs_ind, :, :], axis = 0), [1, 99])
p1_2, p99_2 = np.percentile(register_rigid_dff, [1, 99])
scale_factor = (p99_1 - p1_1) / (p99_2 - p1_2)
rigid_dff_matched = (register_rigid_dff - p1_2) * scale_factor + p1_1
fig = plt.figure()
plt.imshow(np.mean(visual_task[v_s_hit_tac_ind]['dFF'][halfs_ind, :, :], axis = 0) - rigid_dff_matched, cmap = 'bwr', vmin = -0.75, vmax = 0.75)
plt.colorbar()
plt.title('Percentile scaling attempt')

## percentile scaling with nanpadding
reference_nanpad = nanpad_unmasked(np.mean(visual_task[v_s_hit_tac_ind]['dFF'][halfs_ind, :, :], axis = 0))
registered_nanpad = nanpad_unmasked(register_rigid_dff)
p1_1, p99_1 = np.nanpercentile(reference_nanpad, [1, 99])
p1_2, p99_2 = np.nanpercentile(registered_nanpad, [1, 99])
scale_factor = (p99_1 - p1_1) / (p99_2 - p1_2)
rigid_dff_matched_nanpad = (registered_nanpad - p1_2) * scale_factor + p1_1
fig = plt.figure()
plt.imshow(reference_nanpad - rigid_dff_matched_nanpad, cmap = 'bwr', vmin = -0.75, vmax = 0.75)
plt.colorbar()
plt.title('Percentile scaling attempt with nanpadding')

## attempt to scale them v3
import numpy as np
from scipy.optimize import minimize

def mse(scale_factor, matrix1, matrix2):
    scaled_matrix2 = matrix2 * scale_factor
    error = np.mean(np.square(matrix1 - scaled_matrix2))
    return error

initial_guess = np.std(np.mean(visual_task[v_s_hit_tac_ind]['dFF'][halfs_ind, :, :], axis = 0)) / np.std(register_rigid_dff)
result = minimize(mse, initial_guess, args=(np.mean(visual_task[v_s_hit_tac_ind]['dFF'][halfs_ind, :, :], axis = 0), register_rigid_dff), method='BFGS') # BFGS
scale_factor = result.x[0]

offset = np.mean(np.mean(visual_task[v_s_hit_tac_ind]['dFF'][halfs_ind, :, :], axis = 0)) - np.mean(register_rigid_dff * scale_factor)
rigid_dff_mse = register_rigid_dff * scale_factor + offset
fig = plt.figure()
plt.imshow(np.mean(visual_task[v_s_hit_tac_ind]['dFF'][halfs_ind, :, :], axis = 0) - rigid_dff_mse, cmap = 'bwr', vmin = -0.75, vmax = 0.75)
plt.colorbar()
plt.title('MSE scaling attempt')

## mse nanpadded
reference = nanpad(np.mean(visual_task[v_s_hit_tac_ind]['dFF'][halfs_ind, :, :], axis = 0))
registered_nanpad = nanpad(register_rigid_dff)
initial_guess = np.std(reference) / np.std(registered_nanpad)
result = minimize(mse, initial_guess, args=(reference, registered_nanpad), method='BFGS') # BFGS
scale_factor = result.x[0]

offset = np.mean(reference) - np.mean(registered_nanpad * scale_factor)
rigid_dff_mse_nanpad = registered_nanpad * scale_factor + offset
fig = plt.figure()
plt.imshow(reference - rigid_dff_mse_nanpad, cmap = 'bwr', vmin = -0.75, vmax = 0.75)
plt.colorbar()
plt.title('MSE scaling attempt with nanpadding')


## attempt X, try another method, this is .....
def sum_abs_diff(scale, offset):
    matrix1 = np.mean(visual_task[v_s_hit_tac_ind]['dFF'][halfs_ind, :, :], axis = 0)
    matrix2 = register_rigid_dff
    scaled_matrix2 = matrix2 * scale + offset
    return np.sum(np.abs(matrix1 - scaled_matrix2))

result = minimize(lambda x: sum_abs_diff(x[0], x[1]), [1.0, 0.0], method='Nelder-Mead')
scale_factor = result.x[0]
offset = result.x[1]
rigid_dff_abs = register_rigid_dff * scale_factor + offset
fig = plt.figure()
plt.imshow(np.mean(visual_task[v_s_hit_tac_ind]['dFF'][halfs_ind, :, :], axis = 0) - rigid_dff_abs, cmap = 'bwr', vmin = -0.75, vmax = 0.75)
plt.colorbar()
plt.title('Minimize sum of absolute difference')


## same with nanpadding ...
def sum_abs_diff(scale, offset):
    matrix1 = np.mean(visual_task[v_s_hit_tac_ind]['dFF'][halfs_ind, :, :], axis = 0)
    matrix1 = nanpad(matrix1)
    matrix2 = nanpad(register_rigid_dff)
    scaled_matrix2 = matrix2 * scale + offset
    return np.sum(np.abs(matrix1 - scaled_matrix2))

result = minimize(lambda x: sum_abs_diff(x[0], x[1]), [1.0, 0.0], method='Nelder-Mead')
scale_factor = result.x[0]
offset = result.x[1]
rigid_dff_abs_nanpad = nanpad(register_rigid_dff) * scale_factor + offset
fig = plt.figure()
plt.imshow(nanpad(np.mean(visual_task[v_s_hit_tac_ind]['dFF'][halfs_ind, :, :], axis = 0)) - rigid_dff_abs_nanpad, cmap = 'bwr', vmin = -0.75, vmax = 0.75)
plt.colorbar()
plt.title('Minimize sum of absolute difference nanpadded')

## first plot the maps subtraction as it is
fig = plt.figure()
plt.imshow(v_s_map_visual - register_rigid_map, cmap = 'bwr', vmin = -0.75, vmax = 0.75)
plt.colorbar()
plt.title('V+S map visual - V+S map tactile')

### do the same for vs maps

min1, max1 = np.mean(v_s_map_visual).min(),  np.mean(v_s_map_tactile).max()
min2, max2 = register_rigid_map.min(), register_rigid_map.max()
scaling_factor = (max1-min1)/(max2-min2)
rigid_dff_scaled = register_rigid_map*scaling_factor
fig = plt.figure()
plt.imshow(v_s_map_visual - rigid_dff_scaled, cmap = 'bwr', vmin = -0.75, vmax = 0.75)
plt.colorbar()
plt.title('Scaling attempt (V+S map visual - V+S map tactile)')

# scaling attempt with nanpadding -> actually worse than original 
reference = v_s_map_visual
reference_nanpad = nanpad(reference)
registered_nanpad = nanpad(register_rigid_map)
min1, max1 = reference.min(),  reference.max()
min2, max2 = registered_nanpad.min(), registered_nanpad.max()
scaling_factor = (max1-min1)/(max2-min2)
rigid_dff_scaled_nanpad = registered_nanpad*scaling_factor
fig = plt.figure()
plt.imshow(reference_nanpad - rigid_dff_scaled_nanpad, cmap = 'bwr', vmin = -0.75, vmax = 0.75)
plt.colorbar()
plt.title('Scaling attempt with nanpadding (V+S map visual - V+S map tactile)')

## attempt to scale them v2
p1_1, p99_1 = np.percentile(v_s_map_visual, [1, 99])
p1_2, p99_2 = np.percentile(register_rigid_map, [1, 99])
scale_factor = (p99_1 - p1_1) / (p99_2 - p1_2)
rigid_dff_matched = (register_rigid_map - p1_2) * scale_factor + p1_1
fig = plt.figure()
plt.imshow(v_s_map_visual - rigid_dff_matched, cmap = 'bwr', vmin = -0.75, vmax = 0.75)
plt.colorbar()
plt.title('Percentile scaling attempt (V+S map visual - V+S map tactile)')

## percentile scaling with nanpadding
reference_nanpad = nanpad_unmasked(v_s_map_visual)
registered_nanpad = nanpad_unmasked(register_rigid_map)
p1_1, p99_1 = np.nanpercentile(reference_nanpad, [1, 99])
p1_2, p99_2 = np.nanpercentile(registered_nanpad, [1, 99])
scale_factor = (p99_1 - p1_1) / (p99_2 - p1_2)
rigid_dff_matched_nanpad = (registered_nanpad - p1_2) * scale_factor + p1_1
fig = plt.figure()
plt.imshow(reference_nanpad - rigid_dff_matched_nanpad, cmap = 'bwr', vmin = -0.75, vmax = 0.75)
plt.colorbar()
plt.title('Percentile scaling attempt with nanpadding (V+S map visual - V+S map tactile)')

# mse
def mse(scale_factor, matrix1, matrix2):
    scaled_matrix2 = matrix2 * scale_factor
    error = np.mean(np.square(matrix1 - scaled_matrix2))
    return error

initial_guess = np.std(v_s_map_visual) / np.std(register_rigid_map)
result = minimize(mse, initial_guess, args=(v_s_map_visual, register_rigid_map), method='BFGS') # BFGS
scale_factor = result.x[0]

offset = np.mean(v_s_map_visual) - np.mean(register_rigid_map * scale_factor)
rigid_dff_mse = register_rigid_map * scale_factor + offset
fig = plt.figure()
plt.imshow(v_s_map_visual - rigid_dff_mse, cmap = 'bwr', vmin = -0.75, vmax = 0.75)
plt.colorbar()
plt.title('MSE scaling attempt (V+S map visual - V+S map tactile)')

## mse nanpadded
reference = nanpad(v_s_map_visual)
registered_nanpad = nanpad(register_rigid_map)
initial_guess = np.std(reference) / np.std(registered_nanpad)
result = minimize(mse, initial_guess, args=(reference, registered_nanpad), method='BFGS') # BFGS
scale_factor = result.x[0]

offset = np.mean(reference) - np.mean(registered_nanpad * scale_factor)
rigid_dff_mse_nanpad = registered_nanpad * scale_factor + offset
fig = plt.figure()
plt.imshow(reference - rigid_dff_mse_nanpad, cmap = 'bwr', vmin = -0.75, vmax = 0.75)
plt.colorbar()
plt.title('MSE scaling attempt with nanpadding: (V+S map visual - V+S map tactile)')

## attempt X, try another method, this is .....
def sum_abs_diff(scale, offset):
    matrix1 = v_s_map_visual
    matrix2 = register_rigid_map
    scaled_matrix2 = matrix2 * scale + offset
    return np.sum(np.abs(matrix1 - scaled_matrix2))

result = minimize(lambda x: sum_abs_diff(x[0], x[1]), [1.0, 0.0], method='Nelder-Mead')
scale_factor = result.x[0]
offset = result.x[1]
rigid_dff_abs = register_rigid_map * scale_factor + offset
fig = plt.figure()
plt.imshow(v_s_map_visual - rigid_dff_abs, cmap = 'bwr', vmin = -0.75, vmax = 0.75)
plt.colorbar()
plt.title('Minimize sum of absolute difference (V+S map visual - V+S map tactile)')


## same with nanpadding ...
def sum_abs_diff(scale, offset):
    matrix1 = v_s_map_visual
    matrix1 = nanpad(matrix1)
    matrix2 = nanpad(register_rigid_map)
    scaled_matrix2 = matrix2 * scale + offset
    return np.sum(np.abs(matrix1 - scaled_matrix2))

result = minimize(lambda x: sum_abs_diff(x[0], x[1]), [1.0, 0.0], method='Nelder-Mead')
scale_factor = result.x[0]
offset = result.x[1]
rigid_dff_abs_nanpad = nanpad(register_rigid_map) * scale_factor + offset
fig = plt.figure()
plt.imshow(nanpad(v_s_map_visual) - rigid_dff_abs_nanpad, cmap = 'bwr', vmin = -0.75, vmax = 0.75)
plt.colorbar()
plt.title('Minimize sum of absolute difference nanpadded (V+S map visual - V+S map tactile)')

# fig = plt.figure()
# plt.imshow(register_rigid_dff - np.mean(visual_task[v_s_hit_tac_ind]['dFF'][halfs_ind, :, :], axis = 0), cmap = 'bwr', vmin = -0.75, vmax = 0.75)
# plt.colorbar()
# plt.title('V+S (tactile task, hit) - V+S (visual task, hit), rigid body')
# fig = plt.figure()
# plt.imshow(v_s_map_visual-register_rigid_map, cmap = 'bwr', vmin = -0.75, vmax = 0.75)
# plt.colorbar()
# plt.title('V+S map visual - V+S map tactile, rigid body')

sr = StackReg(StackReg.SCALED_ROTATION)
sr.register(transfromation_data[0]['reference'], transfromation_data[0]['to_register'])
register_scaledrot = sr.transform(transfromation_data[0]['to_register'])
fig = plt.figure()
plt_scalerot = plt.imshow(transfromation_data[0]['reference'] - register_scaledrot, cmap = 'gray', vmin = -1000, vmax = 1000)
colbar_scalerot = plt.colorbar()
plt.title('Scaled rotation (reference - registered)')

sr = StackReg(StackReg.TRANSLATION)
sr.register(transfromation_data[0]['reference'], transfromation_data[0]['to_register'])
register_translation = sr.transform(transfromation_data[0]['to_register'])
fig = plt.figure()
plt_translation = plt.imshow(transfromation_data[0]['reference'] - register_translation, cmap = 'gray', vmin = -1000, vmax = 1000)
colbar_translation = plt.colorbar()
plt.title('Translation (reference - registered)')

sr = StackReg(StackReg.AFFINE)
sr.register(transfromation_data[0]['reference'], transfromation_data[0]['to_register'])
register_affine = sr.transform(transfromation_data[0]['to_register'])
fig = plt.figure()
plt_affine = plt.imshow(transfromation_data[0]['reference'] - register_affine, cmap = 'gray', vmin = -1000, vmax = 1000)
colbar_affine = plt.colorbar()
plt.title('Affine (reference - registered)')

## try now the same with nanpadded -> this is such a failure, python!!!
sr = StackReg(StackReg.RIGID_BODY)
sr.register(nanpad_reference, nanpad_toregister)
register_rigid_nanpad = sr.transform(nanpad_toregister)
fig = plt.figure()
plt_rigid = plt.imshow(nanpad_reference - register_rigid_nanpad, cmap = 'gray')
colbar_rigid = plt.colorbar()
plt.title('Rigid (nanpadded) (reference - registered)')

sr = StackReg(StackReg.RIGID_BODY)
sr.register(cropped_reference, cropped_toregister)
register_rigid_cropped = sr.transform(cropped_toregister)
fig = plt.figure()
plt_rigid = plt.imshow(cropped_reference - register_rigid_cropped, cmap = 'gray')
colbar_rigid = plt.colorbar()
plt.title('Rigid (cropped) (reference - registered)')






print('debug')



v_s_map = np.mean(tactile_task_transformed[v_s_hit_tac_ind]['dFF'][halfs_ind, :, :], axis = 0) - np.mean(visual_task[v_s_hit_vis_ind]['dFF'][halfs_ind, :, :], axis = 0) 

fig = plt.figure()
vs_map_plot = plt.imshow(v_s_map, cmap = 'bwr', vmin = -0.75, vmax = 0.75)
colbar = plt.colorbar()
plt.tick_params(labelbottom=False, labelleft=False, axis = 'both', bottom = False, top = False, left = False)