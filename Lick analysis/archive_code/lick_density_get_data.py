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

# ... 
def condition(x, a, b):
    return x > a and x < b

# Global assumptions
N_TRIALS = 400
N_TRIALS_MIN = 50
inactive_window_size = 20
window_size = 50
IMAGING_RIG = True

# Get the current script directory
# open an explorer to chose a directory
tkinter.Tk().withdraw() # prevents an empty tkinter window from appearing
folder_path = filedialog.askdirectory()
os.chdir(folder_path) # enter this folder so that you can actually open files from there

# get all files in the directory
files = [f for f in os.listdir(folder_path) if os.path.isfile(os.path.join(folder_path, f))]

# get a list of only stimlog files
stimlog_file = list(filter(re.compile(".*stimlog").match, files))
# get equivalent list of riglog files
riglog_file = list(filter(re.compile(".*riglog").match, files))
protocol_file = list(filter(re.compile(".*prot").match, files))

results_folder = 'E:/Users/mihaela/lick_density_dataframes/'


for stimlog in range(len(stimlog_file)):
    with open(stimlog_file[stimlog], 'r') as f:
        lines = f.readlines()


    trials_info = list(filter(re.compile(r"# id").match, lines))
    # lines[lines.index(trials_info[-1])+1::] = [] # in case some unfinished logging
    trials_states = list(filter(re.compile(r"2 ").match, lines))
    trial_types = list(filter(re.compile(r"3 ").match, lines))

    if len(trials_info) < N_TRIALS_MIN:
        continue
    
    N_TRIALS = len(trials_info)
    trial_types = get_trial_types(trial_types, N_TRIALS)

    # make sure to open the correct riglog file
    file_name = stimlog_file[stimlog].split('.')[0]
    riglog_name = list(filter(re.compile(file_name).match, riglog_file))[0]
    protocol_name = list(filter(re.compile(file_name).match, protocol_file))[0]
    with open(riglog_name, 'r') as f:
        lines_riglog = f.readlines()

    with open(protocol_name, 'r') as f:
        lines_protocol = f.readlines()

    # difference in time (s) between riglog and stimlog
    try:
        learnCR = [text for text in lines_protocol if 'learnCR' in text][0].split('\n')[0].split(' = ')[-1]
    except:
        learnCR = 'False'
    try:
        punishEarlyLicks = [text for text in lines_protocol if 'punishEarlyLicks' in text][0].split('\n')[0].split(' = ')[-1]
    except:
        punishEarlyLicks = 'False'
    try:
        repeatIncorrect = [text for text in lines_protocol if 'repeatIncorrect' in text][0].split('\n')[0].split(' = ')[-1]
    except:
        repeatIncorrect = 'False'
    taskType = [text for text in lines_protocol if 'taskType' in text][0].split('\n')[0].split('=')[-1].strip(' "')
    protocol_variables = [learnCR, punishEarlyLicks, repeatIncorrect]
    outcomes = get_trials_outcome(trials_info) # in human language
    state, timestamp = get_state_timestamp(trials_states)
    # in case we have removed something from stimlog, do the same from riglog.. 
    # ind = [i for i, v in enumerate(lines_riglog) if v.startswith('[0,') and v.endswith(', ' + str(N_TRIALS+1)+']\n')]
    # if len(ind) !=0:
    #     lines_riglog[ind[0]::] = []

    # for now, for AA mice only performance curves
    # if folder_path.split('/')[-1].split('_')[1].startswith('AA'):
    #     fig, ax = plt.subplots(figsize = [16, 9])
    #     plot_local_performance(ax, outcomes, window_size, N_TRIALS)
    #     plot_title = 'Date: ' + folder_path.split('/')[-1].split('_')[0] + ', Animal: ' + folder_path.split('/')[-1].split('_')[1]
    #     ax.set_title(plot_title, fontsize = 45)
    #     savefig_title = stimlog_file[stimlog].split('.')[0] + '_behavior.png'
    #     # TODO: fix axis tick labels size + add xlabel
    #     plt.savefig(savefig_title)
    # else:
    if IMAGING_RIG:
        tdiff, photoindicator_time_stim, trials = get_tdiff(lines_riglog, lines, outcomes, state, timestamp, N_TRIALS)
        trials = synch_riglog_stimlog(trials, tdiff, N_TRIALS)
        date_animal = folder_path.split('/')[-2].split('_')[0] + '_' + folder_path.split('/')[-2].split('_')[1]
    else:
        trials = get_info_per_trial_noPhoto(state, timestamp, N_TRIALS)
        try:
            rig_stim_diff = round(float(re.findall(r"[-+]?\d*\.\d+|\d+", list(filter(re.compile(r"### START").match, lines))[0])[0]), 6)
        except:
            continue
        trials = synch_riglog_stimlog(trials, rig_stim_diff, N_TRIALS)
        date_animal = folder_path.split('/')[-1].split('_')[0] + '_' + folder_path.split('/')[-1].split('_')[1]
    # dictionary of state:timestamp per trial
   
    licks = get_licks(lines_riglog)
    # licks_per_trial = get_licks_per_trial(licks, trials, N_TRIALS)
    licks_per_trial = get_licks_per_trial_v2(licks, trials, N_TRIALS)
    hist = [len(licks_per_trial[idx]) for idx in range(len(licks_per_trial))]
    inds_active, ind_inactive = get_active_inactive_inds(outcomes, hist, inactive_window_size)

    # I need trial types, outcomes, licks per trial, trials
    lick_df = pd.DataFrame()
    unique_combos = list(set(list(zip(trial_types, outcomes))))
    for combo in unique_combos:
        if combo[0] == 'visual' and combo[1] == 'H':
            print('Debug')
        licks_combo = np.array([])
        stim = combo[0]
        outcome = combo[1]
        inds = np.where(np.logical_and(trial_types == stim, outcomes == outcome))[0]
        inds_eng = np.sort(np.array(list(set(inds) & set(inds_active))))
        licks_combo = np.hstack((licks_combo, len(inds_eng)))
        if len(inds_eng):
            # want the licks with iti before and after
            for idx in inds_eng:
                trial = licks_per_trial[idx]
                if idx>0:
                    iti_before = np.array([v for i,v in enumerate(trial) if (v>=trials[idx]['trial_setup']) and (v<=trials[idx]['pre_stim'])])
                else:
                    iti_before = np.array([])
                trial_licks = np.array([v for i,v in enumerate(trial) if (v>=trials[idx]['pre_stim']) and (v<=trials[idx]['trial_end'])])
                if idx<len(outcomes)-1:
                    licks_next = licks_per_trial[idx+1]
                    iti_next = np.array([v for i,v in enumerate(licks_next) if (v>=trials[idx+1]['trial_setup']) and (v<=trials[idx+1]['pre_stim'])])
                if IMAGING_RIG:
                    licks = np.hstack((iti_before, trial_licks, iti_next)) - trials[idx]['photoindicator']
                else:
                    licks = np.hstack((iti_before, trial_licks, iti_next)) - trials[idx]['sending_stim']
                licks_combo = np.hstack((licks_combo, licks))
        licks_combo[1:].sort()
        column = combo[0]+'_'+combo[1]
        lick_df = pd.concat([lick_df, pd.DataFrame({column: pd.Series(licks_combo)})], axis=1)
    save_name = results_folder + date_animal + '_' + taskType + '_' + str(stimlog) + '.pkl'
    lick_df.to_pickle(save_name)
    print('Dataframe saved')
    # df = pd.read_pickle("my_data.pkl")

