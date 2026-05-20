from cProfile import label
from operator import ge
import os
from os.path import exists
import re
import sys
import csv
from time import time
from turtle import color
import numpy as np
import matplotlib.pyplot as plt
import matplotlib
import tkinter
from tkinter import filedialog
from pathlib import Path
from collections import deque
import pandas as pd
import seaborn as sns
from functions import *
from itertools import groupby
from plotting_functions import *

from pyparsing import line, line_end

def plot_helper(df_overall, columns, counts_overall):
    bins = np.arange(-6, df_overall.max().max()+0.25, 0.25)
    fig, ax = plt.subplots(4, 1, figsize = [16,9])
    for col in range(len(columns)):
        x = df_overall[columns[col]]
        x = x[~np.isnan(x)]
        hist, edges = np.histogram(x, bins)
        hist = hist/counts_overall[columns[col]]
        ax[col].bar(edges[:-1], hist, width=np.diff(edges), fill = False, align="edge", linewidth = 3)
        ax[col].set_title('{}'.format(columns[col]), fontsize = 18)
        ax[col].set_xticks(np.arange(-6, df_overall.max().max(), 2))
        minor_locator = AutoMinorLocator(8)
        ax[col].xaxis.set_minor_locator(minor_locator)
        ax[col].tick_params(width = 3, length = 10, axis = 'both', which = 'major')
        ax[col].tick_params(width = 1, length = 5, axis = 'both', which = 'minor')
    fig.tight_layout()
    for ax in fig.get_axes():
        ax.label_outer()
    return fig

def read_data(data):
    df_overall = pd.read_pickle(data[0])
    counts_overall = df_overall.loc[0].to_dict()
    df_overall = df_overall.tail(-1)
    for data_i in range(1, len(data)):
        df = pd.read_pickle(data[data_i])
        counts = df.loc[0].to_dict()
        df = df.tail(-1)
        counts_overall = {k: counts.get(k,0) + counts_overall.get(k,0) for k in set(counts_overall) & set(counts)}
        df_overall = pd.concat([df_overall, df], axis = 0, ignore_index=True)
    df_overall.sort_values(by = list(df_overall.columns), inplace = True)
    df_overall = df_overall[df_overall>-6.0]
    n_sessions = len(data)
    return df_overall, counts_overall, n_sessions



results_folder = 'E:/Users/mihaela/lick_density_dataframes/'
os.chdir(results_folder)

files = np.array([f for f in os.listdir(results_folder) if os.path.isfile(os.path.join(results_folder, f))])
visual_data = np.array([f for f in files if '_visual' in f])
tactile_data = np.array([f for f in files if '_tactile' in f])
animals_visual = np.unique([f.split('_')[1] for f in visual_data])
animals_tactile = np.unique([f.split('_')[1] for f in tactile_data])
animals_both_contexts = np.array(list(set(animals_visual) & set(animals_tactile)))
# shared_visual = np.array([f for f in visual_data if any(animal in f for animal in animals_both_contexts)])
# shared_tactile = np.array([f for f in tactile_data if any(animal in f for animal in animals_both_contexts)])
MG014_visual = np.array([f for f in visual_data if 'MG014' in f])
MG014_tactile = np.array([f for f in tactile_data if 'MG014' in f])



visual_df, counts_visual, visual_sessions = read_data(MG014_visual)
columns = list(visual_df.columns)
go_columns = [col for col in columns if ('H' in col or 'M' in col)]
nogo_columns = [col for col in columns if ('FA' in col or 'CR' in col)]
# fig1 = plot_helper(visual_df, go_columns, counts_visual)
# fig2 = plot_helper(visual_df, nogo_columns, counts_visual)

tactile_df, counts_tactile, tactile_sessions = read_data(MG014_tactile)
columns = list(tactile_df.columns)
go_columns = [col for col in columns if ('H' in col or 'M' in col)]
nogo_columns = [col for col in columns if ('FA' in col or 'CR' in col)]
# fig3 = plot_helper(tactile_df, go_columns, counts_tactile)
# fig4 = plot_helper(tactile_df, nogo_columns, counts_tactile)

# figs = [fig1, fig2, fig3, fig4]
# y_max = list()
# for figi in figs:
#     for ax in figi.get_axes():
#         y_max.append(ax.get_ylim()[1])

# for figi in figs:
#     for ax in figi.get_axes():
#         ax.set_ylim([0, np.max(y_max)])
# print('debug')

# plt.figure(figsize=(8,6))
# x = tactile_df.visual_FA
# x = x[~np.isnan(x)]
# bins = np.arange(-6, visual_df.max().max()+0.25, 0.25)
# hist, edges = np.histogram(x, bins)
# hist = hist/counts_tactile['visual_FA']
# plt.bar(edges[:-1], hist, width=np.diff(edges), ec='none', fill = True, alpha = 0.3, align='edge', label='reward tactile, V(FA)')
# x = tactile_df.somatosensory_H
# x = x[~np.isnan(x)]
# bins = np.arange(-6, visual_df.max().max()+0.25, 0.25)
# hist, edges = np.histogram(x, bins)
# hist = hist/counts_tactile['somatosensory_H']
# plt.bar(edges[:-1], hist, width=np.diff(edges), ec='none', fill = True, alpha = 0.3, align='edge', label='reward tactile, S(H)')
# plt.legend()


fig, ax = plt.subplots(2,1, figsize = [16, 9], sharex=True)
sns.kdeplot(ax = ax[0], data=visual_df.visual_H, label = 'Reward visual, V(H)', linewidth = 2)
sns.kdeplot(ax = ax[0], data = visual_df.visual_and_somatosensory_H, label = 'Reward visual, V+S(H)', linewidth = 2)
ax[0].axvline(x=0, ymin=0, ymax=1, color = 'k', linewidth = 2)
ax[0].set_xticks(np.arange(-6, 16, 2))
minor_locator = AutoMinorLocator(8)
ax[0].xaxis.set_minor_locator(minor_locator)
ax[0].set_ylabel('Lick density', fontsize = 18)
ax[0].set_xlabel('Time (s)', fontsize = 18)
ax[0].tick_params(width = 3, length = 10, axis = 'both', which = 'major', labelsize = 16)
ax[0].tick_params(width = 1, length = 5, axis = 'both', which = 'minor')
ax[0].grid(True, which = 'both', axis = 'x', linewidth = 0.3)
ax[0].spines['top'].set_visible(False)
ax[0].spines['right'].set_visible(False)
ax[0].legend(prop = {'size': 16})

sns.kdeplot(ax = ax[1], data = tactile_df.somatosensory_H, label = 'Reward tactile, S(H)', linewidth = 2)
sns.kdeplot(ax = ax[1], data = tactile_df.visual_and_somatosensory_H, label = 'Reward tactile, V+S(H)', linewidth = 2)
ax[1].axvline(x=0, ymin=0, ymax=1, color = 'k', linewidth = 2)
ax[1].set_xticks(np.arange(-6, 16, 2))
minor_locator = AutoMinorLocator(8)
ax[1].xaxis.set_minor_locator(minor_locator)
ax[1].set_xlabel('Time (s)', fontsize = 18)
ax[1].set_ylabel('Lick density', fontsize = 18)
ax[1].tick_params(width = 3, length = 10, axis = 'both', which = 'major', labelsize = 16)
ax[1].tick_params(width = 1, length = 5, axis = 'both', which = 'minor')
ax[1].grid(True, which = 'both', axis = 'x', linewidth = 0.3)
ax[1].spines['top'].set_visible(False)
ax[1].spines['right'].set_visible(False)
ax[1].legend(prop = {'size': 16})
for ax in fig.get_axes():
    ax.label_outer()

plt.show()

fig, ax = plt.subplots(2,1, figsize = [16, 9], sharex=True)
sns.kdeplot(ax = ax[0], data=visual_df.visual_H, label = 'Reward visual, V(H)', linewidth = 2)
sns.kdeplot(ax = ax[0], data = visual_df.none_FA, label = 'Reward visual, N(FA)', linewidth = 2)
sns.kdeplot(ax = ax[0], data = visual_df.somatosensory_FA, label = 'Reward visual, S(FA)', linewidth = 2)

ax[0].axvline(x=0, ymin=0, ymax=1, color = 'k', linewidth = 2)
ax[0].set_xticks(np.arange(-6, 16, 2))
minor_locator = AutoMinorLocator(8)
ax[0].xaxis.set_minor_locator(minor_locator)
ax[0].set_ylabel('Lick density', fontsize = 18)
ax[0].set_xlabel('Time (s)', fontsize = 18)
ax[0].tick_params(width = 3, length = 10, axis = 'both', which = 'major', labelsize = 16)
ax[0].tick_params(width = 1, length = 5, axis = 'both', which = 'minor')
ax[0].grid(True, which = 'both', axis = 'x', linewidth = 0.3)
ax[0].spines['top'].set_visible(False)
ax[0].spines['right'].set_visible(False)
ax[0].legend(prop = {'size': 16})

sns.kdeplot(ax = ax[1], data = tactile_df.somatosensory_H, label = 'Reward tactile, S(H)', linewidth = 2)
sns.kdeplot(ax = ax[1], data = tactile_df.none_FA, label = 'Reward tactile, N(FA)', linewidth = 2)
sns.kdeplot(ax = ax[1], data = tactile_df.visual_FA, label = 'Reward tactile, V(FA)', linewidth = 2)

ax[1].axvline(x=0, ymin=0, ymax=1, color = 'k', linewidth = 2)
ax[1].set_xticks(np.arange(-6, 16, 2))
minor_locator = AutoMinorLocator(8)
ax[1].xaxis.set_minor_locator(minor_locator)
ax[1].set_xlabel('Time (s)', fontsize = 18)
ax[1].set_ylabel('Lick density', fontsize = 18)
ax[1].tick_params(width = 3, length = 10, axis = 'both', which = 'major', labelsize = 16)
ax[1].tick_params(width = 1, length = 5, axis = 'both', which = 'minor')
ax[1].grid(True, which = 'both', axis = 'x', linewidth = 0.3)
ax[1].spines['top'].set_visible(False)
ax[1].spines['right'].set_visible(False)
ax[1].legend(prop = {'size': 16})
for ax in fig.get_axes():
    ax.label_outer()

plt.show()



fig, ax = plt.subplots(2,1,figsize = (16,9), sharex=True)
sns.kdeplot(ax = ax[0], data = tactile_df.somatosensory_H, label = 'reward tactile, S(H)', linewidth = 2)
sns.kdeplot(ax = ax[0], data = tactile_df.none_FA, label = 'reward tactile, N(FA)', linewidth = 2)
sns.kdeplot(ax = ax[0], data = tactile_df.visual_FA, label = 'reward tactile, V(FA)', linewidth = 2)

ax[0].axvline(x=0, ymin=0, ymax=1, color = 'k', linewidth = 2)
ax[0].set_xticks(np.arange(-6, tactile_df.max().max(), 2))
minor_locator = AutoMinorLocator(8)
ax[0].xaxis.set_minor_locator(minor_locator)
ax[0].set_xlabel('Time (s)', fontsize = 14)
ax[0].set_ylabel('Lick density', fontsize = 14)
ax[0].tick_params(width = 3, length = 10, axis = 'both', which = 'major')
ax[0].tick_params(width = 1, length = 5, axis = 'both', which = 'minor')
ax[0].grid(True, which = 'both', axis = 'x', linewidth = 0.3)
ax[0].legend()

# plt.tight_layout()
# plt.show()

# fig, ax = plt.subplots(figsize = (16,9))
sns.kdeplot(ax = ax[1], data = tactile_df.visual_and_somatosensory_H, label = 'reward tactile, V+S(H)', linewidth = 2)
sns.kdeplot(ax = ax[1], data = tactile_df.somatosensory_H, label = 'reward tactile, S(H)', linewidth = 2)
ax[1].legend()
ax[1].set_xticks(np.arange(-6, tactile_df.max().max(), 2))
minor_locator = AutoMinorLocator(8)
ax[1].xaxis.set_minor_locator(minor_locator)
ax[1].set_xlabel('Time (s)', fontsize = 14)
ax[1].set_ylabel('Lick density', fontsize = 14)
ax[1].tick_params(width = 3, length = 10, axis = 'both', which = 'major')
ax[1].tick_params(width = 1, length = 5, axis = 'both', which = 'minor')
ax[1].axvline(x=0, ymin=0, ymax=1, color = 'k', linewidth = 2)
ax[1].grid(True, which = 'both', axis = 'x', linewidth = 0.3)
for ax in fig.get_axes():
    ax.label_outer()

# plot misses and CR per context
fig, ax = plt.subplots(2,1,figsize = (16,9), sharex=True)
sns.kdeplot(ax = ax[0], data = tactile_df.somatosensory_M, label = 'reward tactile, S(M)', linewidth = 2)
sns.kdeplot(ax = ax[0], data = tactile_df.visual_and_somatosensory_M, label = 'reward tactile, V+S(M)', linewidth = 2)
sns.kdeplot(ax = ax[0], data = tactile_df.none_CR, label = 'reward tactile, N(CR)', linewidth = 2)
sns.kdeplot(ax = ax[0], data = tactile_df.visual_CR, label = 'reward tactile, V(CR)', linewidth = 2)

ax[0].axvline(x=0, ymin=0, ymax=1, color = 'k', linewidth = 2)
ax[0].set_xticks(np.arange(-6, tactile_df.max().max(), 2))
minor_locator = AutoMinorLocator(8)
ax[0].xaxis.set_minor_locator(minor_locator)
ax[0].set_xlabel('Time (s)', fontsize = 14)
ax[0].set_ylabel('Lick density', fontsize = 14)
ax[0].tick_params(width = 3, length = 10, axis = 'both', which = 'major')
ax[0].tick_params(width = 1, length = 5, axis = 'both', which = 'minor')
ax[0].grid(True, which = 'both', axis = 'x', linewidth = 0.3)
ax[0].legend()

sns.kdeplot(ax = ax[1], data = visual_df.visual_M, label = 'reward visual, V(M)', linewidth = 2)
sns.kdeplot(ax = ax[1], data = visual_df.visual_and_somatosensory_M, label = 'reward visual, V+S(M)', linewidth = 2)
sns.kdeplot(ax = ax[1], data = visual_df.none_CR, label = 'reward visual, N(CR)', linewidth = 2)
sns.kdeplot(ax = ax[1], data = visual_df.somatosensory_CR, label = 'reward visual, S(CR)', linewidth = 2)
ax[1].legend()
ax[1].set_xticks(np.arange(-6, tactile_df.max().max(), 2))
minor_locator = AutoMinorLocator(8)
ax[1].xaxis.set_minor_locator(minor_locator)
ax[1].set_xlabel('Time (s)', fontsize = 14)
ax[1].set_ylabel('Lick density', fontsize = 14)
ax[1].tick_params(width = 3, length = 10, axis = 'both', which = 'major')
ax[1].tick_params(width = 1, length = 5, axis = 'both', which = 'minor')
ax[1].axvline(x=0, ymin=0, ymax=1, color = 'k', linewidth = 2)
ax[1].grid(True, which = 'both', axis = 'x', linewidth = 0.3)
for ax in fig.get_axes():
    ax.label_outer()



fig, ax = plt.subplots(2,1,figsize = (16,9), sharex=True)
sns.kdeplot(ax = ax[0], data = visual_df.visual_H, label = 'reward visual, V(H)', linewidth = 2)
sns.kdeplot(ax = ax[0], data = visual_df.none_FA, label = 'reward visual, N(FA)', linewidth = 2)
sns.kdeplot(ax = ax[0], data = visual_df.somatosensory_FA, label = 'reward visual, S(FA)', linewidth = 2)

ax[0].axvline(x=0, ymin=0, ymax=1, color = 'k', linewidth = 2)
ax[0].set_xticks(np.arange(-6, tactile_df.max().max(), 2))
minor_locator = AutoMinorLocator(8)
ax[0].xaxis.set_minor_locator(minor_locator)
ax[0].set_xlabel('Time (s)', fontsize = 14)
ax[0].set_ylabel('Lick density', fontsize = 14)
ax[0].tick_params(width = 3, length = 10, axis = 'both', which = 'major')
ax[0].tick_params(width = 1, length = 5, axis = 'both', which = 'minor')
ax[0].grid(True, which = 'both', axis = 'x', linewidth = 0.3)
ax[0].legend()

# plt.tight_layout()
# plt.show()

# fig, ax = plt.subplots(figsize = (16,9))
sns.kdeplot(ax = ax[1], data = visual_df.visual_and_somatosensory_H, label = 'reward visual, V+S(H)', linewidth = 2)
sns.kdeplot(ax = ax[1], data = visual_df.visual_H, label = 'reward visual, V(H)', linewidth = 2)
ax[1].legend()
ax[1].set_xticks(np.arange(-6, tactile_df.max().max(), 2))
minor_locator = AutoMinorLocator(8)
ax[1].xaxis.set_minor_locator(minor_locator)
ax[1].set_xlabel('Time (s)', fontsize = 14)
ax[1].set_ylabel('Lick density', fontsize = 14)
ax[1].tick_params(width = 3, length = 10, axis = 'both', which = 'major')
ax[1].tick_params(width = 1, length = 5, axis = 'both', which = 'minor')
ax[1].axvline(x=0, ymin=0, ymax=1, color = 'k', linewidth = 2)
ax[1].grid(True, which = 'both', axis = 'x', linewidth = 0.3)
for ax in fig.get_axes():
    ax.label_outer()

plt.suptitle('MG014, average lick density across sessions and contexts', fontsize = 18)
# plt.tight_layout()
plt.show()

fig, ax = plt.subplots(figsize = (16,9))
sns.kdeplot(tactile_df.visual_FA, label = 'reward tactile, V(FA)', linewidth = 2)
sns.kdeplot(tactile_df.somatosensory_H, label = 'reward tactile, S(H)', linewidth = 2)
sns.kdeplot(visual_df.visual_H, label = 'reward visual, V(H)', linewidth = 2)
sns.kdeplot(visual_df.somatosensory_FA, label = 'reward visual, S(FA)', linewidth = 2)
plt.legend()
ax.set_xticks(np.arange(-6, tactile_df.max().max(), 2))
minor_locator = AutoMinorLocator(8)
ax.xaxis.set_minor_locator(minor_locator)
ax.set_xlabel('Time (s)', fontsize = 18)
ax.set_ylabel('Lick density', fontsize = 18)
ax.tick_params(width = 3, length = 10, axis = 'both', which = 'major')
ax.tick_params(width = 1, length = 5, axis = 'both', which = 'minor')
ax.grid(True, which = 'both', axis = 'x', linewidth = 0.3)
plt.tight_layout()
plt.show()



to_save = 'E:/Users/mihaela/only_experts_in_both_contexts.npy'
np.save(to_save, [visual_df, counts_visual, visual_sessions, tactile_df, counts_tactile, tactile_sessions])
# visual_df, counts_visual, visual_sessions, tactile_df, counts_tactile, tactile_sessions = np.load('E:/Users/mihaela/MG014_expert_both_contexts.npy', allow_pickle = True)
# animals_visual, animals_tactile, visual_df, counts_visual, visual_sessions, tactile_df, counts_tactile, tactile_sessions = np.load('E:/Users/mihaela/experts_both_contexts_all_data.npy', allow_pickle=True)