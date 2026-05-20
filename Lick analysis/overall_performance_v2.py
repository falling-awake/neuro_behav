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


#### functions #####
def protocol_to_color(database):
    database['protocol_color'] = np.NaN
    protocols = database.protocol_number.unique()
    palette = list(reversed(sns.color_palette("Set1", len(protocols)).as_hex()))
    for proto_i in range(len(protocols)):
        database.loc[database['protocol_number'] == proto_i+1, 'protocol_color'] = palette[proto_i]

def protocol_to_context(database):
    database['context'] = np.NaN
    protocols = database.protocol.unique()
    visual = np.array(['gradualNoGo_visual', 'learnCR_visual', 'noLearnCR_vis', 'introduce_tactile', 
                       'learnCRandRI', 'allStim-visual', 'allStim_visual', 'allStim_learnCR_visual'])
    tactile = np.array(['reward_tactile', 'learnCR_reward_tactile'])
    database.loc[database['protocol'].isin(visual), 'context'] = 'visual'
    database.loc[database['protocol'].isin(tactile), 'context'] = 'tactile'
    # database.stage_number = database.stage_number.astype(int)

def stage_number_to_words(database):
    database['stage'] = np.NaN
    stage_numbers = database.stage_number.unique()
    stages = np.array(['Stage 1', 'Stage 2', 'Stage 3'])
    for stage_i in range(len(stage_numbers)):
        database.loc[database['stage_number'] == stage_i+1, 'stage'] = stages[stage_i]


def stage_to_color(database):
    database['stage_color'] = np.NaN
    stages = database.stage_number.unique()
    palette = list(reversed(sns.color_palette("Set1", len(stages)).as_hex()))
    for stage_i in range(len(stages)):
        database.loc[database['stage_number'] == stage_i+1, 'stage_color'] = palette[stage_i]


def plot_colorbar_protoprogress(database):
    mice = database.animal.unique()
    mice.sort()
    fig, ax = plt.subplots(len(mice), figsize = [19,9])
    x = np.arange(np.min(database.n_session)-1, np.max(database.n_session)+1)
    fig.tight_layout(pad=5.0)
    for animal_i in range(len(mice)):
        protocols = list(database[database.animal == mice[animal_i]].protocol_color)
        protocols_words = list(database[database.animal == mice[animal_i]].protocol)
        sessions = list(database[database.animal == mice[animal_i]].n_session)
        unique = list(database[database.animal == mice[animal_i]].protocol.unique())
        ax[animal_i].plot([np.min(database.n_session)-1, np.max(database.n_session)+1], [0,2], color = 'w')
        for session_i in range(len(sessions)):
            if protocols_words[session_i] in unique:
                ax[animal_i].add_patch(Rectangle((sessions[session_i], 0), 1, 2, facecolor = protocols[session_i], fill = True, label = protocols_words[session_i]))
                unique.remove(protocols_words[session_i])
            else:
                ax[animal_i].add_patch(Rectangle((sessions[session_i], 0), 1, 2, facecolor = protocols[session_i], fill = True))
        ax[animal_i].tick_params(axis='both', which='major', length =10, width=2)
        pos = ax[animal_i].get_position()
        ax[animal_i].set_position([pos.x0, pos.y0, pos.width * 0.8, pos.height])
        ax[animal_i].legend(loc='center right', bbox_to_anchor=(1.3, 0.5), prop={'size':14})



def plot_colorbar_stageprogress(database):
    mice = database.animal.unique()
    mice.sort()
    fig, ax = plt.subplots(len(mice), figsize = [19,9])
    x = np.arange(np.min(database.n_session)-1, np.max(database.n_session)+1)
    fig.tight_layout(pad=5.0)
    for animal_i in range(len(mice)):
        stages = list(database[database.animal == mice[animal_i]].stage_color)
        stages_words = list(database[database.animal == mice[animal_i]].stage)
        sessions = list(database[database.animal == mice[animal_i]].n_session)
        unique = list(database[database.animal == mice[animal_i]].stage.unique())
        ax[animal_i].plot([np.min(database.n_session)-1, np.max(database.n_session)+1], [0,2], color = 'w')
        for session_i in range(len(sessions)):
            if stages_words[session_i] in unique:
                ax[animal_i].add_patch(Rectangle((sessions[session_i], 0), 1, 2, facecolor = stages[session_i], fill = True, label = stages_words[session_i]))
                unique.remove(stages_words[session_i])
            else:
                ax[animal_i].add_patch(Rectangle((sessions[session_i], 0), 1, 2, facecolor = stages[session_i], fill = True))
        ax[animal_i].tick_params(axis='both', which='major', length =10, width=2)
        pos = ax[animal_i].get_position()
        ax[animal_i].set_position([pos.x0, pos.y0, pos.width * 0.8, pos.height])
        ax[animal_i].legend(loc='center right', bbox_to_anchor=(1.3, 0.5), prop={'size':14})
    # width_px=1000
    # new = Image.new(mode="RGB", size=(width_px,120))
    # palette = list(database[mouse_database.animal == animal].protocol_color)
    # iter = len(palette)
    # for i in range(iter):
    #     newt = Image.new(mode="RGB", size=(width_px//iter,120), color=palette[i])
    #     new.paste(newt, (i*width_px//iter,10))
    # return new

def plot_progress(database, metrics):     
    mice = database.animal.unique()
    mice.sort()
    fig, ax = plt.subplots(nrows =int(np.ceil(len(mice)/2)), ncols=2, figsize = [19,9])
    # fig.tight_layout(pad=5.0)
    colors = plt.rcParams["axes.prop_cycle"]()
    row = 0
    col = 0
    for animal_i in range(len(mice)):
        if col > 1:
            col = 0
            row = row + 1
        metric = metrics[0].replace('_', ' ')
        if 'active' in metric:
            metric = metric.replace(' active', '')
        x = database.loc[database['animal'] == mice[animal_i]].n_session
        y = database.loc[database['animal'] == mice[animal_i]][metrics[0]]
        if int(np.ceil(len(mice)/2)) > 1:
            ax[row][col].plot(x,y, marker = 'o', linewidth = 4, markersize = 8, color = 'k', label = metric)
            ax[row][col].axhline(y = 1.5, color = 'k', linestyle = '--', linewidth = 2)
            ax[row][col].set_xlim([np.min(database.n_session)-1, np.max(database.n_session)+1])
            ax[row][col].tick_params(axis='both', which='major', length =10, width=2)
            ax[row][col].set_ylabel('{}'.format(metric), fontsize = 16)
            twin_ax = ax[row][col].twinx()
            if animal_i < int(np.ceil(len(mice)/2)):
                plt.setp(ax[row][col].get_xticklabels(), visible=False)
        else:
            ax[col].plot(x,y, marker = 'o', linewidth = 4, markersize = 8, color = 'k', label = metric)
            ax[col].axhline(y = 1.5, color = 'k', linestyle = '--', linewidth = 2)
            ax[col].set_xlim([np.min(database.n_session)-1, np.max(database.n_session)+1])
            ax[col].tick_params(axis='both', which='major', length =10, width=2)
            ax[col].set_ylabel('{}'.format(metric), fontsize = 16)
            twin_ax = ax[col].twinx()
            if animal_i < int(np.ceil(len(mice)/2)):
                plt.setp(ax[col].get_xticklabels(), visible=False)
        
        y_twin = database.loc[database['animal'] == mice[animal_i]][metrics[1]]
        metric = metrics[1].replace('_', ' ')
        if 'active' in metric:
            metric = metric.replace('active', '')
        twin_ax.plot(x, y_twin, marker = 'o', linewidth = 4, markersize = 8, color = 'dimgray', label = metric)
        twin_ax.tick_params(axis = 'y', which = 'major', length = 10, width = 2, color = 'dimgray', labelcolor = 'dimgray')
        # twin_ax.axline(y = 0.7, color = 'dimgray', linestyle = '--', linewidth = 2)
        twin_ax.set_ylabel('{}'.format(metric), fontsize = 16)
        twin_ax.set_title('{}'.format(mice[animal_i]), fontsize = 16)
        col = col + 1
    
    fig.tight_layout(pad = 0.5)
    print('ola')



def plot_progress_per_context(reward_visual, reward_tactile, statistic):
    fig, (ax1, ax2) = plt.subplots(1,2)
    for key, grp in reward_visual.groupby(['animal']):
        x = pd.factorize(grp['date'])[0]+1
        ax1.plot(x, grp[statistic], '-o', linewidth = 3, markersize=8, label=key)
    ax1.legend()
    ax1.axhline(y = 1.5, color = 'k', linestyle = '--', linewidth = 2)
    ax1.set_title('Reward visual context', fontsize = 20)
    ax1.set_xlabel('Number of training sessions', fontsize = 14)
    ax1.set_ylabel('D prime', fontsize = 14)

    for key, grp in reward_tactile.groupby(['animal']):
        x = pd.factorize(grp['date'])[0]+1
        ax2.plot(x, grp[statistic], '-o', linewidth = 3, markersize = 8, label=key)
    ax2.legend()
    ax2.axhline(y = 1.5, color = 'k', linestyle = '--', linewidth = 2)
    ax2.set_title('Reward tactile context', fontsize = 20)
    ax2.set_xlabel('Number of training sessions', fontsize = 14)
    ax2.set_ylabel('D prime')
    ylim = [np.min([ax1.get_ylim(), ax2.get_ylim()]), np.max([ax1.get_ylim(), ax2.get_ylim()])]
    ax1.set_ylim(ylim)
    ax2.set_ylim(ylim)
    for ax in fig.get_axes():
        ax.label_outer()


###### Reads local behavioral stats ######
# csv_file = 'C:\\Users\\Mihaela\\OneDrive - imec\\Documents\\PhD NERF\\' + 'mouse_behavior_lab_new_v3.csv'
# csv_file = 'C:\\Users\\mihaela\\Desktop\\' + 'mouse_behavior_lab_new_v3.csv' 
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
# mouse_database = imaging_database
mouse_database.reset_index(drop=True, inplace=True)
#####    Preprocessing   #####
mouse_database = mouse_database.drop_duplicates(keep = 'first')
mouse_database.dropna(axis = 0, how = 'all', inplace = True)
mouse_database.animal = [animal.upper() for animal in mouse_database.animal]
# correct for a spelling mistake
# mouse_database.rename(columns = {'n_diengaged': 'n_disengaged', 'n_visual': 'n_go', 'n_non_visual': 'n_nogo'}, inplace = True)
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
mice_plot = np.array([v for _,v in enumerate(mice) if (v.startswith('MP003') or v.startswith('MG026') or v.startswith('MG030'))])
mouse_database = mouse_database.loc[mouse_database['animal'].isin(mice_plot)]
mouse_database['protocol'] = mouse_database['protocol'].str.replace('^_+', '')
mouse_database = mouse_database[mouse_database['protocol'].str.contains('autoreward', case = False) == False]
mouse_database.reset_index(drop = True, inplace=True)

# dropping unreliable data from imaging rig
mouse_database.drop(mouse_database[(mouse_database.animal == 'MG014') & (mouse_database.date == '2023-01-23')].index, inplace=True)
mouse_database.drop(mouse_database[(mouse_database.animal == 'MG017') & (mouse_database.date == '2023-01-23')].index, inplace=True)
mouse_database.drop(mouse_database[(mouse_database.animal == 'MG018') & (mouse_database.date == '2023-01-23')].index, inplace=True)
mouse_database.drop(mouse_database[(mouse_database.animal == 'MG014') & (mouse_database.date == '2023-01-24')].index, inplace=True)
mouse_database.drop(mouse_database[(mouse_database.animal == 'MG017') & (mouse_database.date == '2023-01-24')].index, inplace=True)
mouse_database.drop(mouse_database[(mouse_database.animal == 'MG018') & (mouse_database.date == '2023-01-24')].index, inplace=True)
# other unreliable dates
mouse_database.drop(mouse_database[(mouse_database.animal == 'MG017') & (mouse_database.date == '2023-02-16')].index, inplace=True)
mouse_database.drop(mouse_database[(mouse_database.animal == 'MG016') & (mouse_database.date >= '2023-02-13')].index, inplace=True)
mouse_database.drop(mouse_database[(mouse_database.animal == 'MG014') & (mouse_database.date == '2023-02-07')].index, inplace=True)
# mouse_database = mouse_database.loc[mouse_database.date >= '2023-03-06']
mouse_database.reset_index(drop = True, inplace = True)
# dropping AD001 back to visual task data
# mouse_database.drop(mouse_database[(mouse_database.animal == 'AD001') & (mouse_database.date >= '2023-02-13')].index, inplace=True)


# mouse_database['protocol_number'] = pd.factorize(mouse_database['protocol'])[0]+1
# protocol_to_stage(mouse_database)
# mouse_database.dropna(axis = 0, inplace = True)
# mouse_database['stage_number'] = mouse_database['stage_number'].astype(int)
# stage_number_to_words(mouse_database)

mouse_database = mouse_database.round(decimals = 2)


# mouse_database.drop(mouse_database[mouse_database.date == '2023-01-03'].index, inplace = True)
# mouse_database.drop(mouse_database[mouse_database.date == '2023-01-04'].index, inplace = True)
# mouse_database = mouse_database.loc[mouse_database.groupby(['animal', 'date'])['correct_fraction_active'].idxmax()]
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
visual = mouse_database.loc[mouse_database.protocol.str.contains('visual', case = False)]
tactile = mouse_database.loc[mouse_database.protocol.str.contains('reward_tactile', case = False)]
visual['FA_active'] = 1 - visual['CR_active']
tactile['FA_active'] = 1 - tactile['CR_active']
y = [visual.Hit_active.values, visual.FA_active.values, tactile.Hit_active.values, tactile.FA_active.values]
fig, ax = plt.subplots(figsize = [16,9])
x = [1,2,3,4]
ax.plot([np.repeat(1, len(y[0])), np.repeat(2, len(y[1]))], [y[0], y[1]], 'b')
ax.plot([np.repeat(3, len(y[2])), np.repeat(4, len(y[3]))], [y[2], y[3]], 'b')
w = 0.6
ax.bar(x,
    height=[np.mean(yi) for yi in y],
    yerr=[np.std(yi) for yi in y],    # error bars
    capsize=12, # error bar cap width in points
    width=w,    # bar width
    tick_label=["Hit visual", "FA visual", "Hit tactile", "FA tactile"], 
    alpha = 0.2
    #    color=(0,0,0,0),  # face color transparent
    #ecolor=colors,    # error bar colors; setting this raises an error for whatever reason.
    )

ax.spines['top'].set_visible(False)
ax.spines['right'].set_visible(False)
ratio = 1.0
x_left, x_right = ax.get_xlim()
y_low, y_high = ax.get_ylim()
ax.set_aspect(abs((x_right-x_left)/(y_low-y_high))*ratio)
ax.set_ylim([0, 1.05])
ax.grid(axis = 'y')


pivot = mouse_database.pivot(index = 'date', columns = 'animal', values = 'D_prime_active')
pivot = mouse_database.pivot(index = 'date', columns = 'animal', values = 'correct_fraction_active')

iteration1 = mouse_database.loc[mouse_database.date<'2023-03-06']
iteration2 = mouse_database.loc[mouse_database.date>='2023-03-06']
pivot_iteration1 = iteration1.pivot(index = 'date', columns = 'animal', values = 'D_prime_active')
pivot_iteration2 = iteration2.pivot(index = 'date', columns = 'animal', values = 'D_prime_active')

fig = plt.figure()
ax = plt.subplot2grid((1, 2), (0, 0), colspan=2)
x = pivot.index.values
x = pd.factorize(pivot.index.values)[0]+1
palette = list(reversed(sns.color_palette("Pastel1", len(pivot.columns)).as_hex()))
i = 0
for m in pivot.columns:
    y = pivot[m].values
    mask = np.isfinite(y)
    if m == 'MG014':
        ax.plot(x[mask], y[mask], '-o', linewidth = 3, markersize = 6, color = 'b', label = m)
    else:
        ax.plot(x[mask], y[mask], '-o', linewidth = 3, markersize = 6, color = palette[i], label = m)
        i = i + 1
    # ax.plot(pivot[m], '-o', linewidth = 3, markersize = 6, label = m)
ax.legend(prop={'size': 14}, loc = 'upper left')
ax.set_xlabel('Training sessions', fontsize = 20)
ax.set_ylabel('D prime', fontsize = 20)
# ax.tick_params(axis='x', labelrotation=15)
ax.spines['top'].set_visible(False)
ax.spines['right'].set_visible(False)
ax.xaxis.set_tick_params(labelsize = 18)
ax.yaxis.set_tick_params(labelsize = 18)
ax.axhline(y = 1.5, color = 'k', linestyle = '--', linewidth = 2)


# plot_progress_per_context(reward_visual, reward_tactile, 'D_prime_active')
# plot_progress_per_context(reward_visual, reward_tactile, 'correct_fraction_active')

# reward_visual.drop(reward_visual[reward_visual.animal == 'AD001'].index, inplace = True)
# reward_tactile.drop(reward_tactile[reward_tactile.animal == 'AD001'].index, inplace = True)
# plot_progress_per_context(reward_visual, reward_tactile, 'D_prime_active')
# plot_progress_per_context(reward_visual, reward_tactile, 'correct_fraction_active')

# intro_tactile = np.array(['_introduce_tactile', '_allStim-visual', '_allStim_visual'])








protocol_to_color(mouse_database)
stage_to_color(mouse_database)





# mg_database = mouse_database.loc[mouse_database['animal'].isin(mg_mice)]
# mg_database.reset_index(inplace=True)
# mg_database['n_session'] = pd.factorize(mg_database['date'])[0] + 1
# mg_groupby_dprime = mg_database.loc[mg_database[mg_database.protocol_number > 1].groupby(['animal', 'date'])['D_prime_active'].idxmax()]
# mg_groupby_correct = mg_database.loc[mg_database[mg_database.protocol_number > 1].groupby(['animal', 'date'])['correct_fraction_active'].idxmax()]
# takes the mean for multiple sessions for the same animal within a day

# ad_database = mouse_database.loc[mouse_database['animal'].isin(ad_mice)]
# ad_database.reset_index(inplace = True)
# ad_database['n_session'] = pd.factorize(ad_database['date'])[0]+1
# ad_groupby_dprime = ad_database.loc[ad_database[ad_database.protocol_number > 1].groupby(['animal', 'date'])['D_prime_active'].idxmax()]
# ad_groupby_correct = ad_database.loc[ad_database[ad_database.protocol_number > 1].groupby(['animal', 'date'])['correct_fraction_active'].idxmax()]

# plot_colorbar_protoprogress(mg_groupby_dprime)
# plot_progress(mg_groupby_dprime, ['D_prime_active', 'correct_fraction_active'])
# # plot_progress(mg_groupby_correct, ['D_prime_active', 'correct_fraction_active'])
# plot_progress(ad_groupby_dprime, ['D_prime_active', 'correct_fraction_active'])
# plot_colorbar_stageprogress(mg_database)
# plot_colorbar_stageprogress(ad_database)





# Only MG mice - one plot for all

#### Look at the plot progress function, modify for 2x2 and it's better way to plot ########### 
# fig, ax = plt.subplots(2,2,figsize = [19,9])
# mg_mice.sort()
# i = 0
# j = 0
# for key, grp in mg_database.groupby(['animal']):
#     grp.plot(ax=ax[i][j], kind='line', style = '-o', ms = 10, x='n_session', y='D_prime_active', linewidth = 4, label=key)
#     ax[i][j].set_ylabel('D_prime', fontsize = 20)
#     if i == 1:
#         ax[i][j].set_xlabel('Session number', fontsize = 20)
#     else:
#         ax[i][j].set_xlabel('')
#     ax[i][j].tick_params(axis='both', which='major', labelsize=20)
#     if j == 1:
#         i = i +1
#         j = 0
#     else:
#         j = j+1  

# fig, ax = plt.subplots(figsize = [19,9])
# for key, grp in mg_database.groupby(['animal']):
#     grp.plot(ax=ax, kind='line', style = '-o', ms = 10, x='n_session', y='D_prime_active', linewidth = 4, label=key)
#     ax.set_ylabel('D_prime', fontsize = 20)
#     ax.set_xlabel('Session number', fontsize = 20)
#     ax.tick_params(axis='both', which='major', labelsize=20)
#     plt.axhline(y = 1.5, color = 'k', linestyle = '--')

# ad_mice.sort()
# fig, ax = plt.subplots(figsize = [19,9])
# for key, grp in ad_database.groupby(['animal']):
#     grp.plot(ax=ax, kind='line', style = '-o', ms = 10, x='n_session', y='D_prime_active', linewidth = 4, label=key)
#     ax.set_ylabel('D_prime', fontsize = 20)
#     ax.set_xlabel('Session number', fontsize = 20)
#     ax.tick_params(axis='both', which='major', labelsize=20)
#     plt.axhline(y = 1.5, color = 'k', linestyle = '--')

# fig, ax = plt.subplots(1,2,figsize = [19,9])
# i = 0
# for key, grp in ad_database.groupby(['animal']):
#     grp.plot(ax=ax[i], kind='line', style = '-o', ms = 10, x='n_session', y='D_prime_active', linewidth = 4, label=key)
#     ax[i].set_ylabel('D_prime', fontsize = 20)
#     if i == 1:
#         ax[i].set_xlabel('Session number', fontsize = 20)
#     else:
#         ax[i].set_xlabel('')
#     ax[i].tick_params(axis='both', which='major', labelsize=20)
#     i = i+1


# fig, ax = plt.subplots(figsize = [19,9])
# for key, grp in ad_database.groupby(['animal']):
#     grp.plot(ax=ax, kind='line', style = '-o', ms = 10, x='n_session', y='D_prime_full', linewidth = 4, label=key)
# ax.set_ylabel('D prime', fontsize = 20)
# ax.set_xlabel('Session number', fontsize = 20)
# ax.set_title('AD mice D prime', fontsize = 24)
# ax.tick_params(axis='both', which='major', labelsize=20)
# # ax.hlines(y = 1.5, xmin = mg_database_subset['n_session'].min(), xmax = mg_database_subset['n_session'].max(), linewidth = 4, colors = 'black', label = 'Expert')






# # D prime and correct rejection for MG mice
# fig, ax = plt.subplots(2, 1, figsize = [19,9])
# for key, grp in mg_database_subset.groupby(['animal']):
#     grp.plot(ax=ax[0], kind='line', style = '-o', ms = 10, x='n_session', y='D_prime_active', linewidth = 4, label=key)
# ax[0].hlines(y = 1.5, xmin = mg_database_subset['n_session'].min(), xmax = mg_database_subset['n_session'].max(), linewidth = 4, colors = 'black', label = 'Expert')
# ax[0].legend(loc = 'best')
# ax[0].set_ylabel('D prime', fontsize = 26)
# ax[0].set_xlabel('')
# # ax.set_xlabel('Session #', fontsize = 20)
# ax[0].tick_params(axis='both', which='major', labelsize=20)
# ax[0].legend(loc = 'best', prop = {'size': 18})
# # mouse = ['AA044', 'AA045', 'AA046']
# # mouse_vh = ['VH001', 'VH002']
# print('Life is good')
# # fig, ax = plt.subplots()
# for key, grp in mg_database_subset.groupby(['animal']):
#     grp.plot(ax=ax[1], kind='line', x='n_session', y='CR_active', linewidth = 4, label=key)
# plt.legend(loc = 'best')
# ax[1].set_ylabel('Correct Rejection', fontsize = 26)
# ax[1].set_xlabel('Session #', fontsize = 24)
# ax[1].tick_params(axis='both', which='major', labelsize=20)
# print('Results')
# ind = mg_database_subset['n_session'].unique()
# ind.sort()
# ind = ind[3:]
# weigths = pd.DataFrame(data = np.array([mg7_weight, mg8_weight, mg11_weight, mg12_weight]).transpose(), columns = mg_database_subset['animal'].unique(), index = ind)
# fig, ax = plt.subplots(figsize = [16,9])
# for _, key in enumerate(np.array(weigths.columns)):
#     weigths.plot(ax = ax, y = key, kind = 'line', linewidth = 4, label = key)
# plt.xticks(fontsize = 20)
# plt.yticks(fontsize = 20)
# ax.set_xlabel('Session #', fontsize = 24)
# ax.set_ylabel('Weight %', fontsize = 24)
# ax.legend(loc = 'best', prop = {'size':18})

# aa_mice = mouse_database[mouse_database['animal'].isin(['AA044', 'AA045', 'AA046'])] # exmple for now

# this goes through the animals, finds multisession based on repeating dates, removes that chunk from the data and replaces it by mean across rows
# more useful: for repeating sessions, just take the mean over d prime 
# for mouse in mice:
#     ind = mouse_database[mouse_database['animal'] == mouse][mouse_database[mouse_database['animal'] == mouse].duplicated('date', keep = False)].sort_values('date').index
#     mouse_database.loc[ind, 'multi_session'] = True
#     temp = mouse_database.loc[ind]
#     mouse_database.drop(ind, axis = 0, inplace=True)
#     temp2 = temp[:].groupby('date').transform('mean').drop_duplicates()
#     temp2['animal'] = mouse
#     temp2['date'] = temp.date.unique()
#     mouse_database = pd.concat([mouse_database, temp2], ignore_index=True)
# # TODO: identify multiple sessions from same day-animal, substitute for median/average


print('Life is beautiful')
# TODO: maybe better not to alter the dataset itself, but at plotting chose what to do 
# mouse_database.set_index(['date', 'animal']) # date, animal as index
# subset = mouse_database[mouse_database['animal'] == 'AA044'][['date', 'D_prime_full', 'D_prime_active', 'D_prime_end_removed']]
# subset = subset.sort_values('date')
# subset.reset_index(inplace = True)
# unique_date = subset.date.unique() 
# from here on can loop through dates and select maximum: subset[subset['date'] == uniuqe_date[13]]['D_prime_full'].max()
# error: if col does not exist, if value doesnt - returns 0 rows X n columns
# to plot multiple animals: subset data for what we want, take working days in the time interval,
    # for each date, take mean or max per session [first fix a vec of dates, and the asssign vec of corresponding values]

##### Read lab spreadsheet #######
SHEET_ID = '1trBeHPRxLwme5Cafwyl-UhfFH-fMSyEqTHT6BMrPHpA'
SHEET_NAME = 'log2021'
url = f'https://docs.google.com/spreadsheets/d/{SHEET_ID}/gviz/tq?tqx=out:csv&sheet={SHEET_NAME}'
log2021 = pd.read_csv(url)
log2021 = log2021.loc[:, ~log2021.columns.str.contains('^Unnamed')]

mg_mice = ['MG014', 'MG016', 'MG017', 'MG018']
ad_mice = ['AD001', 'AD002', 'AD004', 'AD005']
log_mg = log2021.loc[log2021['Mouse ID'].isin(mg_mice)]
log_ad = log2021.loc[log2021['Mouse ID'].isin(ad_mice)]
log_mg['weight [g]'] = log_mg['weight [g]'].astype(float)
log_ad['weight [g]'] = log_ad['weight [g]'].astype(float)
log_mg['Date [YYMMDD]'] = log_mg['Date [YYMMDD]'].astype(int)
log_ad['Date [YYMMDD]'] = log_ad['Date [YYMMDD]'].astype(int)
wr_mg = log_mg.loc[log_mg['paradigm'] == 'water restriction start', ['weight [g]', 'Mouse ID', 'Date [YYMMDD]']]
wr_ad = log_ad.loc[log_ad['paradigm'] == 'water restriction start', ['weight [g]', 'Mouse ID', 'Date [YYMMDD]']]
# if len(wr_mg['Date [YYMMDD]'].unique()) == 1:
#     log_mg.loc[log_mg['Date [YYMMDD]'] > np.array(wr_mg['Date [YYMMDD]'])[0]]

######### MG weight figure ########
wr_mg.loc[wr_mg['Mouse ID'] == mg_mice[0], 'weight [g]'].to_numpy()[0]
tmp = wr_mg.loc[wr_mg['Mouse ID'] == mg_mice[0], 'Date [YYMMDD]'].to_numpy()[0]
# log_mg.loc[(log_mg['Mouse ID'] == mg_mice[0]) & (log_mg['Date [YYMMDD]'] > tmp), 'weight [g]']
weight_mg = log_mg.loc[(log_mg['Mouse ID'] == mg_mice[0]) & (log_mg['Date [YYMMDD]'] > tmp), 'weight [g]'].to_numpy()/wr_mg.loc[wr_mg['Mouse ID'] == mg_mice[0], 'weight [g]'].to_numpy()[0]
fig, ax = plt.subplots(figsize = [19, 9])
x = pd.factorize(log_mg[(log_mg['Mouse ID'] == mg_mice[0]) & (log_mg['Date [YYMMDD]'] > tmp)]['Date [YYMMDD]'])[0]+1
y = weight_mg
plt.plot(x,y, '-o', linewidth = 4, markersize = 10, color = 'red', label = mg_mice[0])

tmp = wr_mg.loc[wr_mg['Mouse ID'] == mg_mice[1], 'Date [YYMMDD]'].to_numpy()[0]
weight_mg = log_mg.loc[(log_mg['Mouse ID'] == mg_mice[1]) & (log_mg['Date [YYMMDD]'] > tmp), 'weight [g]'].to_numpy()/wr_mg.loc[wr_mg['Mouse ID'] == mg_mice[1], 'weight [g]'].to_numpy()[0]
x = pd.factorize(log_mg[(log_mg['Mouse ID'] == mg_mice[1]) & (log_mg['Date [YYMMDD]'] > tmp)]['Date [YYMMDD]'])[0]+1
y = weight_mg
plt.plot(x,y, '-o', linewidth = 4, markersize = 10, color = 'blue', label = mg_mice[1])

tmp = wr_mg.loc[wr_mg['Mouse ID'] == mg_mice[2], 'Date [YYMMDD]'].to_numpy()[0]
weight_mg = log_mg.loc[(log_mg['Mouse ID'] == mg_mice[2]) & (log_mg['Date [YYMMDD]'] > tmp), 'weight [g]'].to_numpy()/wr_mg.loc[wr_mg['Mouse ID'] == mg_mice[2], 'weight [g]'].to_numpy()[0]
x = pd.factorize(log_mg[(log_mg['Mouse ID'] == mg_mice[2]) & (log_mg['Date [YYMMDD]'] > tmp)]['Date [YYMMDD]'])[0]+1
y = weight_mg
plt.plot(x,y, '-o', linewidth = 4, markersize = 10, color = 'green', label = mg_mice[2])

tmp = wr_mg.loc[wr_mg['Mouse ID'] == mg_mice[3], 'Date [YYMMDD]'].to_numpy()[0]
weight_mg = log_mg.loc[(log_mg['Mouse ID'] == mg_mice[3]) & (log_mg['Date [YYMMDD]'] > tmp), 'weight [g]'].to_numpy()/wr_mg.loc[wr_mg['Mouse ID'] == mg_mice[3], 'weight [g]'].to_numpy()[0]
x = pd.factorize(log_mg[(log_mg['Mouse ID'] == mg_mice[3]) & (log_mg['Date [YYMMDD]'] > tmp)]['Date [YYMMDD]'])[0]+1
y = weight_mg
plt.plot(x,y, '-o', linewidth = 4, markersize = 10, color = 'darkorchid', label = mg_mice[3])
ax.legend(loc = 'best', prop = {'size':18})
ax.set_ylabel('Weight', fontsize = 20)
ax.set_xlabel('Session number', fontsize = 20)
ax.set_title('MG mice weight', fontsize = 24)
ax.tick_params(axis='both', which='major', labelsize=20)

##### AD mice weights ########
wr_ad.loc[wr_ad['Mouse ID'] == ad_mice[0], 'weight [g]'].to_numpy()[0]
tmp = wr_ad.loc[wr_ad['Mouse ID'] == ad_mice[0], 'Date [YYMMDD]'].to_numpy()[0]
weight_ad = log_ad.loc[(log_ad['Mouse ID'] == ad_mice[0]) & (log_ad['Date [YYMMDD]'] > tmp), 'weight [g]'].to_numpy()/wr_ad.loc[wr_ad['Mouse ID'] == ad_mice[0], 'weight [g]'].to_numpy()[0]
fig, ax = plt.subplots(figsize = [19, 9])
x = pd.factorize(log_ad[(log_ad['Mouse ID'] == ad_mice[0]) & (log_ad['Date [YYMMDD]'] > tmp)]['Date [YYMMDD]'])[0]+1
y = weight_ad
plt.plot(x,y, '-o', linewidth = 4, markersize = 10, color = 'red', label = ad_mice[0])
wr_ad.loc[wr_ad['Mouse ID'] == ad_mice[1], 'weight [g]'].to_numpy()[0]
tmp = wr_ad.loc[wr_ad['Mouse ID'] == ad_mice[1], 'Date [YYMMDD]'].to_numpy()[0]
weight_ad = log_ad.loc[(log_ad['Mouse ID'] == ad_mice[1]) & (log_ad['Date [YYMMDD]'] > tmp), 'weight [g]'].to_numpy()/wr_ad.loc[wr_ad['Mouse ID'] == ad_mice[1], 'weight [g]'].to_numpy()[0]
x = pd.factorize(log_ad[(log_ad['Mouse ID'] == ad_mice[1]) & (log_ad['Date [YYMMDD]'] > tmp)]['Date [YYMMDD]'])[0]+1
y = weight_ad
plt.plot(x,y, '-o', linewidth = 4, markersize = 10, color = 'green', label = ad_mice[1])
ax.legend(loc = 'best', prop = {'size':18})
ax.set_ylabel('Weight', fontsize = 20)
ax.set_xlabel('Session number', fontsize = 20)
ax.set_title('AD mice weight', fontsize = 24)
ax.tick_params(axis='both', which='major', labelsize=20)

