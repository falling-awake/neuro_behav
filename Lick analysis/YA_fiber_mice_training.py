from cProfile import label
from operator import ge
import os
import re
import sys
from time import time
from turtle import color
import numpy as np
import pandas as pd
import matplotlib.pyplot as plt
import matplotlib
import tkinter
from tkinter import filedialog
from scipy.stats import norm
from pathlib import Path
from collections import deque
import seaborn as sns
from PIL import Image, ImageDraw
from matplotlib.patches import Rectangle

from pyparsing import line, line_end
from functions import *
from plotting_functions import *



###### Reads local behavioral stats ######
csv_file = 'C:\\Users\\mihaela\\Desktop\\' + 'mouse_behavior_v4.csv' 
# imaging_csv = 'C:\\Users\\mihaela\\Desktop\\' + 'mouse_behavior_imagingRig.csv'
imaging_csv = 'C:\\Users\\mihaela\\Desktop\\' + 'mouse_behavior_imagingRig_v2.csv'


# imaging_csv = 'C:\\Users\\Mihaela\\OneDrive - imec\\Documents\\PhD NERF\\' + 'mouse_behavior_imagingRig.csv'
behavior_database = pd.read_csv(csv_file)
imaging_database = pd.read_csv(imaging_csv)
# mouse_database = imaging_csv
### THIS IS MANUAL FOR NOW, Manually known this columns are empty!!! #####
# behavior_database.drop(['D_prime_end_removed', 'licks_iti_to_trial'], axis = 1, inplace = True)
# imaging_database = pd.read_csv(imaging_csv)
imaging_database.drop('licks_iti_to_trial', axis = 1, inplace = True)
mouse_database = pd.concat([behavior_database, imaging_database], axis = 0, join = 'inner')
mouse_database.reset_index(drop=True, inplace=True)
mouse_database = mouse_database.drop_duplicates(keep = 'first')
mouse_database.dropna(axis = 0, how = 'all', inplace = True)
mouse_database.animal = [animal.upper() for animal in mouse_database.animal]
# correct for a spelling mistake
mouse_database.rename(columns = {'n_diengaged': 'n_disengaged', 'n_visual': 'n_go', 'n_non_visual': 'n_nogo'}, inplace = True)
mouse_database['engaged_fraction'] = mouse_database.n_engaged/mouse_database.N_TRIALS
mouse_database['disengaged_fraction'] = mouse_database.n_disengaged/mouse_database.N_TRIALS
mouse_database = mouse_database[mouse_database['protocol'].str.contains('test', case = False) == False]
mouse_database = mouse_database[mouse_database['animal'].str.contains('test', case = False) == False]

# mouse_database = mouse_database[(mouse_database['N_TRIALS'] >= 100) & (mouse_database['engaged_fraction']>=0.4)]
mouse_database.reset_index(drop=True, inplace=True)
mouse_database['date'] = mouse_database['date'].astype(int)
mouse_database['date'] = mouse_database['date'].apply(lambda x: pd.to_datetime(str(x), format='%y%m%d'))
mouse_database = mouse_database[mouse_database.date.dt.weekday < 5]
df = mouse_database.loc[(mouse_database['N_TRIALS'] < 120) | (mouse_database['engaged_fraction'] <= 0.6)]
mouse_database.drop(df.index, inplace=True)
mouse_database.reset_index(drop=True, inplace=True)

# mouse_database['date'] = mouse_database['date'].dt.date

mouse_database = mouse_database.sort_values('date')
mice = mouse_database.animal.unique()
mice.sort()
mice_plot = np.array([v for _,v in enumerate(mice) if v.startswith('YA021')])
mouse_database = mouse_database.loc[mouse_database['animal'].isin(mice_plot)]
mouse_database['protocol'] = mouse_database['protocol'].str.replace('^_+', '')
mouse_database = mouse_database[mouse_database['protocol'].str.contains('autoreward', case = False) == False]
mouse_database.reset_index(drop = True, inplace=True)
mouse_database = mouse_database.round(decimals = 2)


mouse_database.dropna(subset = 'D_prime_active', inplace = True)
mouse_database = mouse_database.loc[mouse_database.groupby(['animal', 'date'])['D_prime_active'].idxmax()]
# mouse_database = mouse_database.loc[mouse_database.D_prime_active >= 1.5]
mouse_database.reset_index(drop = True, inplace = True)


# tactile_protocols = np.array(['_reward_tactile', '_learnCR_reward_tactile'])
# reward_tactile = mouse_database.loc[mouse_database['protocol'].isin(tactile_protocols)]
# reward_visual = mouse_database.drop(reward_tactile.index)
# reward_visual.reset_index(inplace=True, drop = True)
# reward_tactile.reset_index(inplace = True, drop = True)


# to fix the labels
# visual_pivot = reward_visual.pivot(index = 'date', columns = 'animal', values = 'D_prime_active')
# tactile_pivot = reward_tactile.pivot(index = 'date', columns = 'animal', values = 'D_prime_active')
# pivot = pd.concat([visual_pivot, tactile_pivot])
# visual = mouse_database.loc[mouse_database.protocol.str.contains('visual', case = False)]
# tactile = mouse_database.loc[mouse_database.protocol.str.contains('reward_tactile', case = False)]
# visual['FA_active'] = 1 - visual['CR_active']
# tactile['FA_active'] = 1 - tactile['CR_active']
# y = [visual.Hit_active.values, visual.FA_active.values, tactile.Hit_active.values, tactile.FA_active.values]
# fig, ax = plt.subplots(figsize = [16,9])
# x = [1,2,3,4]
# ax.plot([np.repeat(1, len(y[0])), np.repeat(2, len(y[1]))], [y[0], y[1]], 'b')
# ax.plot([np.repeat(3, len(y[2])), np.repeat(4, len(y[3]))], [y[2], y[3]], 'b')
# w = 0.6
# ax.bar(x,
#     height=[np.mean(yi) for yi in y],
#     yerr=[np.std(yi) for yi in y],    # error bars
#     capsize=12, # error bar cap width in points
#     width=w,    # bar width
#     tick_label=["Hit visual", "FA visual", "Hit tactile", "FA tactile"], 
#     alpha = 0.2
#     #    color=(0,0,0,0),  # face color transparent
#     #ecolor=colors,    # error bar colors; setting this raises an error for whatever reason.
#     )mou

# ax.spines['top'].set_visible(False)
# ax.spines['right'].set_visible(False)
# ratio = 1.0
# x_left, x_right = ax.get_xlim()
# y_low, y_high = ax.get_ylim()
# ax.set_aspect(abs((x_right-x_left)/(y_low-y_high))*ratio)
# ax.set_ylim([0, 1.05])
# ax.grid(axis = 'y')


pivot = mouse_database.pivot(index = 'date', columns = 'animal', values = 'D_prime_active')
pivot = mouse_database.pivot(index = 'date', columns = 'animal', values = 'correct_fraction_active')

fig = plt.figure()
ax = plt.subplot2grid((1, 2), (0, 0), colspan=2)
x = pivot.index.values
x = pd.factorize(pivot.index.values)[0]+1
palette = list(reversed(sns.color_palette("Pastel1", len(pivot.columns)).as_hex()))
i = 0
for m in pivot.columns:
    y = pivot[m].values
    mask = np.isfinite(y)
    ax.plot(x[mask], y[mask], '-o', linewidth = 3, markersize = 6, color = palette[i], label = m)
    i = i + 1
    # ax.plot(pivot[m], '-o', linewidth = 3, markersize = 6, label = m)
ax.legend(prop={'size': 14}, loc = 'best')
ax.set_xlabel('Training sessions', fontsize = 30)
ax.set_ylabel('D prime', fontsize = 30)
# ax.tick_params(axis='x', labelrotation=15)
ax.spines['top'].set_visible(False)
ax.spines['right'].set_visible(False)
ax.xaxis.set_tick_params(labelsize = 24)
ax.yaxis.set_tick_params(labelsize = 24)
ax.axhline(y = 1.5, color = 'k', linestyle = '--', linewidth = 2)
y_range = ax.get_yticks()
ax.set_yticks(np.arange(np.min(y_range), np.max(y_range), (np.diff(y_range)[0])/2))
ax.set_xticks(x[::2])
plt.title('Training progress overview', fontsize = 40)




