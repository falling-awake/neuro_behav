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
from scipy.stats import ks_2samp
from scipy.stats import chisquare
from scipy.stats import ttest_ind
from scipy.io import savemat
from mlxtend.evaluate import permutation_test
from statsmodels.stats.multitest import multipletests
import joypy



def load_matrices(animal, files):
    visual_context = [f for f in files if f.startswith('visual')]
    tactile_context = [f for f in files if f.startswith('tactile')]
    animals_visual = np.unique([f.split('_')[2] for f in visual_context])
    animals_tactile = np.unique([f.split('_')[2] for f in tactile_context])
    animals_both_contexts = np.array(list(set(animals_visual) & set(animals_tactile)))
    animals = np.unique([f.split('_')[2] for f in files])
    bins = np.arange(-6, 12+0.25, 0.25)
    if animal == 'all':
        visual_data = visual_context
        tactile_data = tactile_context
    if animal == 'shared':
        visual_data = np.array([f for f in visual_context if any(animal in f for animal in animals_both_contexts)])
        tactile_data = np.array([f for f in tactile_context if any(animal in f for animal in animals_both_contexts)])
    else:
        if animal not in animals:
            sys.exit('No data from specified animal')
        if animal not in animals_both_contexts:
            print('Data from this animal only from a single context')
        visual_data = np.array([f for f in visual_context if animal in f])
        tactile_data = np.array([f for f in tactile_context if animal in f])
    
    if len(visual_data) == 0:
        results_visual = dict()
    else:
        stimuli_visual = np.array([ 'visual_and_somatosensory' if 'visual_and_somatosensory' in f else f.split('_')[-2] for f in visual_data])
        outcomes_visual = np.array([f.split('_')[-1].split('.')[0] for f in visual_data])
        unique_combos_visual = list(dict.fromkeys(list(zip(stimuli_visual, outcomes_visual))))
        keys = [combo[0] + '_' + combo[1] for combo in unique_combos_visual]
        results_visual = dict.fromkeys(keys, np.array([]))
        counts_visual = dict.fromkeys(keys, 0)
        dates_counts_visual = dict()
        for combo in unique_combos_visual:
            inds = np.where(np.logical_and(stimuli_visual == combo[0], outcomes_visual == combo[1]))[0]
            if len(inds) > 0:
                for idx in inds:
                    data = np.load(visual_data[idx])
                    dates_counts_visual[visual_data[idx].split('_')[1]+'_'+combo[0]+'_'+combo[1]] = data.shape[0]
                    counts_visual[combo[0]+'_'+combo[1]] += data.shape[0]
                    results_visual[combo[0]+'_'+combo[1]] = np.hstack((results_visual[combo[0]+'_'+combo[1]], data.flatten()))
            else:
                continue
        
        for key in keys:
            results_visual[key] = results_visual[key].reshape((counts_visual[key], len(bins)-1))
    
    if len(tactile_data) == 0:
        results_tactile = dict()
    else:
        stimuli_tactile = np.array([ 'visual_and_somatosensory' if 'visual_and_somatosensory' in f else f.split('_')[-2] for f in tactile_data])
        outcomes_tactile = np.array([f.split('_')[-1].split('.')[0] for f in tactile_data])
        unique_combos_tactile = list(dict.fromkeys(list(zip(stimuli_tactile, outcomes_tactile))))
        keys = [combo[0] + '_' + combo[1] for combo in unique_combos_tactile]
        results_tactile = dict.fromkeys(keys, np.array([]))
        counts_tactile = dict.fromkeys(keys, 0)
        dates_counts_tactile = dict()
        for combo in unique_combos_tactile:
            inds = np.where(np.logical_and(stimuli_tactile == combo[0], outcomes_tactile == combo[1]))[0]
            if len(inds) > 0:
                for idx in inds:
                    data = np.load(tactile_data[idx])
                    counts_tactile[combo[0]+'_'+combo[1]] += data.shape[0]
                    dates_counts_tactile[tactile_data[idx].split('_')[1]+'_'+combo[0]+'_'+combo[1]] = data.shape[0]
                    results_tactile[combo[0]+'_'+combo[1]] = np.hstack((results_tactile[combo[0]+'_'+combo[1]], data.flatten()))
            else:
                continue
        
        for key in keys:
            results_tactile[key] = results_tactile[key].reshape((counts_tactile[key], len(bins)-1))

    return results_visual, results_tactile, dates_counts_visual,dates_counts_tactile


def plot_average_hist_per_session(data, counts, stimulus, outcome, plottitle):
    count_prev = 0
    dates = np.unique([f.split('_')[0] for f in counts.keys()])
    keys = np.array([dates[i]+'_'+stimulus+'_'+outcome for i in range(len(dates))])
    fig, ax = plt.subplots(figsize = [16,9])
    bins = np.arange(-6, 12+0.25, 0.25)
    for key in keys:
        temp_count = counts[key]
        temp_data = data[count_prev:temp_count+count_prev]
        average = np.mean(temp_data, axis = 0)
        ax.plot(bins[:-1], average, 'o', markersize = 6, label = key.split('_')[0])
        count_prev = count_prev + temp_count
    average = np.mean(data, axis = 0)
    ax.plot(bins[:-1], average, '*', markersize = 12, color = 'k', label = 'average')
    ax.legend(prop={'size': 20})
    ax.set_xticks(np.arange(-6, 14, 2))
    minor_locator = AutoMinorLocator(8)
    ax.xaxis.set_minor_locator(minor_locator)
    ax.set_xlabel('Time (s)', fontsize = 24)
    ax.set_ylabel('Lick counts per session', fontsize = 24)
    ax.tick_params(width = 3, length = 10, axis = 'both', which = 'major', labelsize = 20)
    ax.tick_params(width = 1, length = 5, axis = 'both', which = 'minor')
    ax.spines['top'].set_visible(False)
    ax.spines['right'].set_visible(False)
    ax.grid(True, which = 'both', axis = 'x', linewidth = 0.3)
    plt.title(plottitle, fontsize = 34)
    plt.show()
    print('Hello')



def permutation(group1, group2):
    samples_group1 = group1.shape[0]
    samples_group2 = group2.shape[0]
    stack = np.vstack((group1, group2))
    # shuffle = np.take(stack,np.random.permutation(stack.shape[0]),axis=0)
    np.random.shuffle(stack)
    group1_new = stack[0:samples_group1, :]
    group2_new = stack[samples_group1:, :]
    return group1_new, group2_new


def monte_carlo_difference_v2(group1, group2, n_permutations):
    sim_diffs = np.zeros((n_permutations, len(np.mean(group1, axis = 0))))
    # p_values = np.zeros((n_permutations, len(np.mean(group1, axis = 0))))
    n_bins = group1.shape[1]
    observed = np.abs(np.mean(group1, axis = 0) - np.mean(group2, axis = 0))
    for i in range(n_permutations):
        group1_shuffle, group2_shuffle = permutation(group1, group2)
        sim_diffs[i] = np.abs(np.mean(group1_shuffle, axis=0) - np.mean(group2_shuffle, axis = 0))
    p_values = np.mean(sim_diffs >= observed, axis=0)
    rejected, p_values_corrected, _, _ = multipletests(p_values, alpha=0.05, method='fdr_bh')
    return p_values, p_values_corrected


def monte_carlo_difference(group1, group2, n_permutations):
    sim_diffs = np.zeros((n_permutations, len(np.mean(group1, axis = 0))))
    # p_values = np.zeros((n_permutations, len(np.mean(group1, axis = 0))))
    n_bins = group1.shape[1]
    observed = np.abs(np.mean(group1, axis = 0) - np.mean(group2, axis = 0))
    for i in range(n_bins):
        combined_conditions = np.concatenate((group1[:, i], group2[:, i]))
        for j in range(n_permutations): 
            np.random.shuffle(combined_conditions)
            sim_diffs[j, i] = np.abs(np.mean(combined_conditions[:len(group1)]) - np.mean(combined_conditions[len(group1):]))
            # # group1_shuffle, group2_shuffle = permutation(group1, group2)
            # pooled_data = np.concatenate((np.mean(group1_shuffle, axis = 0), np.mean(group2_shuffle, axis = 0)))
            # np.random.shuffle(pooled_data)
            # sim_hist1 = pooled_data[:group1_shuffle.shape[1]]
            # sim_hist2 = pooled_data[group1_shuffle.shape[1]:]
            # sim_diffs[i] = sim_hist1 - sim_hist2
        # sim_diffs[i] = np.mean(group1_shuffle, axis=0) - np.mean(group2_shuffle, axis = 0)

    p_values = np.mean(sim_diffs >= observed, axis=0)
    p_values_corrected = p_values * len(np.mean(group1, axis = 0))
    return p_values



def monte_carlo_welch(group1, group2, n_permutations):
    num_bins = group1.shape[1]
    t_values = np.zeros(num_bins)
    for i in range(num_bins):
        t_values[i], _ = ttest_ind(group1[:,i], group2[:,i], equal_var=False)
    p_values = np.zeros(num_bins)
    for i in range(num_bins):
        combined_conditions = np.concatenate((group1[:,i], group2[:,i]))
        max_t_value = 0
        for j in range(n_permutations):
            np.random.shuffle(combined_conditions)
            t_value, _ = ttest_ind(combined_conditions[:len(group1),], combined_conditions[len(group1):,], equal_var=False)
            max_t_value = max(max_t_value, t_value)
        p_values[i] = np.sum(max_t_value >= t_values[i]) / n_permutations
        rejected, p_values_corrected, _, _ = multipletests(p_values, alpha=0.05, method='fdr_bh')
        return p_values, p_values_corrected
  

results_folder = 'E:/Users/mihaela/lick_histogram_per_trial/'
os.chdir(results_folder)
files = [f for f in os.listdir('.') if os.path.isfile(os.path.join('.', f))]
results_visual, results_tactile, dates_counts_visual, dates_counts_tactile = load_matrices('MG014', files)
plot_average_hist_per_session(results_tactile['visual_FA'], dates_counts_tactile, 'visual', 'FA', 'MG014 - reward tactile, stimulus - visual, outcome - false alarm')
bins = np.arange(-6, 12+0.25, 0.25)
# want to test -2 to 2 period
new_bins = bins[np.where((bins>=-2)&(bins<=2))[0]]


v_hit_visual = results_visual['visual_H'][:,np.where((bins>=-2)&(bins<=2))[0][:-1]]
vs_hit_visual = results_visual['visual_and_somatosensory_H'][:,np.where((bins>=-2)&(bins<=2))[0][:-1]]
v_miss_visual = results_visual['visual_M'][:,np.where((bins>=-2)&(bins<=2))[0][:-1]]
vs_miss_visual = results_visual['visual_and_somatosensory_M'][:,np.where((bins>=-2)&(bins<=2))[0][:-1]]
n_cr_visual = results_visual['none_CR'][:,np.where((bins>=-2)&(bins<=2))[0][:-1]]
n_fa_visual = results_visual['none_FA'][:,np.where((bins>=-2)&(bins<=2))[0][:-1]]
s_fa_visual = results_visual['somatosensory_FA'][:,np.where((bins>=-2)&(bins<=2))[0][:-1]]
s_cr_visual = results_visual['somatosensory_CR'][:,np.where((bins>=-2)&(bins<=2))[0][:-1]]


s_hit_tactile = results_tactile['somatosensory_H'][:,np.where((bins>=-2)&(bins<=2))[0][:-1]]
vs_hit_tactile = results_tactile['visual_and_somatosensory_H'][:,np.where((bins>=-2)&(bins<=2))[0][:-1]]
s_miss_tactile = results_tactile['somatosensory_M'][:,np.where((bins>=-2)&(bins<=2))[0][:-1]]
vs_miss_tactile = results_tactile['visual_and_somatosensory_M'][:,np.where((bins>=-2)&(bins<=2))[0][:-1]]
v_fa_tactile = results_tactile['visual_FA'][:,np.where((bins>=-2)&(bins<=2))[0][:-1]]
v_cr_tactile = results_tactile['visual_CR'][:,np.where((bins>=-2)&(bins<=2))[0][:-1]]
n_cr_tactile = results_tactile['none_CR'][:,np.where((bins>=-2)&(bins<=2))[0][:-1]]
n_fa_tactile = results_tactile['none_FA'][:,np.where((bins>=-2)&(bins<=2))[0][:-1]]
# v_hit_visual = results_visual['visual_H']
# vs_hit_visual = results_visual['visual_and_somatosensory_H']
# n_fa_visual = results_visual['none_FA']
# s_fa_visual = results_visual['somatosensory_FA']
# s_hit_tactile = results_tactile['somatosensory_H']
# vs_hit_tactile = results_tactile['visual_and_somatosensory_H']
# v_fa_tactile = results_tactile['visual_FA']
# n_fa_tactile = results_tactile['none_FA']

# results_dict = {'v_hit_visual': v_hit_visual, 'vs_hit_visual': vs_hit_visual, 'n_fa_visual': n_fa_visual, 's_fa_visual': s_fa_visual, 's_hit_tactile': s_hit_tactile, 
#                 'vs_hit_tactile': vs_hit_tactile, 'v_fa_tactile': v_fa_tactile, 'n_fa_tactile': n_fa_tactile}

# savemat("lick_histograms_MG014_new.mat", results_dict)



n_permutations = 10000    
p_values, p_values_corrected = monte_carlo_difference_v2(vs_hit_tactile,v_fa_tactile, n_permutations)
# plot results
fig, ax = plt.subplots()
plt.plot(new_bins[:-1], p_values, '-o', label = 'Permutation test', linewidth = 3)
plt.plot(new_bins[:-1], p_values_corrected, '-o', label = 'B-H correction', linewidth = 3)
plt.legend(prop={'size': 24})
# plt.plot(new_bins[:-1], p_values, '-o', label = 'Monte carlo')
plt.axhline(y=0.05, color='r', linestyle='-', linewidth = 4)
plt.xlabel('Time (s)', fontsize = 28)
plt.ylabel('p-value', fontsize = 28)
ax.tick_params(width = 3, length = 10, axis = 'both', which = 'major', labelsize = 24)
ax.spines['top'].set_visible(False)
ax.spines['right'].set_visible(False)
plt.title('MG014 - Reward tactile, V+S(H) vs V(FA)', fontsize = 34)
plt.show()



print('debug')