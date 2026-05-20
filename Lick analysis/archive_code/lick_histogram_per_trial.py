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


N_TRIALS_MIN = 50
def write_data(bins, taskType, date_animal, stimulus, outcome, outcomes, trial_types, trials, licks_per_trial, results_folder, IMAGING_RIG):
    inds = np.where(np.logical_and(outcomes == outcome, trial_types == stimulus))[0]
    data = np.array([])
    for idx in inds:
        trial = trial = licks_per_trial[idx]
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
        x = licks
        #         x = np.hstack((licks_per_trial[idx], licks_per_trial[idx+1])) - trials[idx]['photoindicator']
        #     else:
        #         x = licks_per_trial[idx] - trials[idx]['photoindicator']
        # else:
        #     if idx < len(outcomes) - 1:
        #         x = np.hstack((licks_per_trial[idx], licks_per_trial[idx+1])) - trials[idx]['sending_stim']
        #     else:
        #         x = licks_per_trial[idx] - trials[idx]['sending_stim']
        if len(x)>0:
            x = x[np.where((x>=-6)&(x<=12))]
            hist, _ = np.histogram(x, bins)
            data = np.hstack((data, hist))
    if len(data)>0:
        data = np.reshape(data, (int(len(data)/len(hist)), int(len(hist))))
        savename = results_folder + taskType+'_'+date_animal+'_'+stimulus+'_' + outcome + '.npy'
        np.save(savename, data)


def write_session(files, IMAGING_RIG, N_TRIALS_MIN):
    stimlog_file = list(filter(re.compile(".*stimlog").match, files))
    # get equivalent list of riglog files
    riglog_file = list(filter(re.compile(".*riglog").match, files))
    protocol_file = list(filter(re.compile(".*prot").match, files))

    results_folder = 'E:/Users/mihaela/lick_histogram_per_trial/'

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
        if IMAGING_RIG:
            tdiff, photoindicator_time_stim, trials = get_tdiff(lines_riglog, lines, outcomes, state, timestamp, N_TRIALS)
            trials = synch_riglog_stimlog(trials, tdiff, N_TRIALS)
            date_animal = os.getcwd().split('\\')[-2].split('_')[0] + '_' + os.getcwd().split('\\')[-2].split('_')[1]
        else:
            trials = get_info_per_trial_noPhoto(state, timestamp, N_TRIALS)
            try:
                rig_stim_diff = round(float(re.findall(r"[-+]?\d*\.\d+|\d+", list(filter(re.compile(r"### START").match, lines))[0])[0]), 6)
            except:
                continue
            trials = synch_riglog_stimlog(trials, rig_stim_diff, N_TRIALS)
            date_animal = os.getcwd().split('\\')[-1].split('_')[0] + '_' + os.getcwd().split('\\')[-1].split('_')[1]
        # dictionary of state:timestamp per trial
    
        licks = get_licks(lines_riglog)
        # licks_per_trial = get_licks_per_trial(licks, trials, N_TRIALS)
        licks_per_trial = get_licks_per_trial_v2(licks, trials, N_TRIALS)
        bins = np.arange(-6, 12+0.25, 0.25)
        unique_combos = list(set(list(zip(trial_types, outcomes))))
        for combo in unique_combos:
            if combo[0] == 'visual' and combo[1] == 'H':
                print('debug')
            write_data(bins, taskType, date_animal, combo[0], combo[1], outcomes, trial_types, trials, licks_per_trial, results_folder, IMAGING_RIG)



# Get the current script directory
# open an explorer to chose a directory
# tkinter.Tk().withdraw() # prevents an empty tkinter window from appearing
# folder_path = filedialog.askdirectory()
# os.chdir(folder_path) # enter this folder so that you can actually open files from there
folders = ['230206_MG014__no_cam_MG', '230208_MG014__no_cam_MG', '230209_MG014__no_cam_MG', '230210_MG014__no_cam_MG', '230213_MG014__no_cam_MG', '230215_MG014__no_cam_MG']
# folders = ['230116_MG014__no_cam_MG', '230117_MG014__no_cam_MG', '230119_MG014__no_cam_MG', '230120_MG014__no_cam_MG', '230127_MG014__no_cam_MG', '230202_MG014__no_cam_MG']
results = 'E:/Users/mihaela/lick_density_dataframes/'
os.chdir(results)
files_res = [f for f in os.listdir('.') if os.path.isfile(os.path.join('.', f))]
folders = list()
for f in files_res:
    folders.append(f.rsplit('_', 1)[0] + '__no_cam_MG')

for folder in folders:
    for root, subdirs, files in os.walk('E:/data/presentation'):
        for d in subdirs:
            if d == folder:
                os.chdir('E:/data/presentation' + '/' + d)
                is_files = [os.path.isfile(os.path.join('.', f)) for f in os.listdir('.')]
                if np.sum(is_files) == 0:
                    IMAGING_RIG = True
                    directories = [f for f in os.listdir('.') if os.path.isdir(os.path.join('.', f))]
                    for child in directories:
                        os.chdir('E:/data/presentation' + '/' + d + '/' + child)
                        files = [f for f in os.listdir('.') if os.path.isfile(os.path.join('.', f))]
                        write_session(files, IMAGING_RIG, N_TRIALS_MIN)
                else:
                    IMAGING_RIG = False
                    files = [f for f in os.listdir('.') if os.path.isfile(os.path.join('.', f))]
                    write_session(files, IMAGING_RIG, N_TRIALS_MIN)

                # get all files in the directory
                # files = [f for f in os.listdir(folder_path) if os.path.isfile(os.path.join(folder_path, f))]

# get a list of only stimlog files


