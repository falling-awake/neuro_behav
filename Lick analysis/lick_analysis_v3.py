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
import glob
import joypy

from pyparsing import line, line_end

# ... 
def condition(x, a, b):
    return x > a and x < b

# Global assumptions
N_TRIALS = 400
N_TRIALS_MIN = 100
inactive_window_size = 20
window_size = 20
IMAGING_RIG = True
OPTO = False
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

# for writing to csv
fieldnames = ['date', 'animal', 'protocol', 'session', 'N_TRIALS', 'n_visual', 'n_non_visual', 'learnCR',
    'punishEarlyLicks', 'repeatIncorrect', 'D_prime_full', 'Hit_full', 'CR_full', 'EL_full', 'D_prime_active', 'Hit_active', 'CR_active', 
    'n_engaged', 'n_diengaged', 'n_hit', 'n_miss', 'n_cr', 'n_fa', 'n_correct', 'correct_fraction', 'correct_fraction_active']
# absolute location of the csv file
# csv_file = 'C:\\Users\\Mihaela\\OneDrive - imec\\Documents\\PhD NERF\\' + 'mouse_behavior.csv'
# csv_file = 'C:\\Users\\bvis1\\Documents\\Code\\stimpy\\python_code\\tools\\' + 'mouse_behavior_lab.csv'
csv_file = 'C:\\Users\\mihaela\\Desktop\\' + 'mouse_behavior_imagingRig.csv'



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
    if N_TRIALS < N_TRIALS_MIN:
        continue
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
    else:
        trials = get_info_per_trial_noPhoto(state, timestamp, N_TRIALS)
        try:
            rig_stim_diff = round(float(re.findall(r"[-+]?\d*\.\d+|\d+", list(filter(re.compile(r"### START").match, lines))[0])[0]), 6)
        except:
            continue
        trials = synch_riglog_stimlog(trials, rig_stim_diff, N_TRIALS)
    # dictionary of state:timestamp per trial
   
    licks = get_licks(lines_riglog)
    # licks_per_trial = get_licks_per_trial(licks, trials, N_TRIALS)
    licks_per_trial_v2 = get_licks_per_trial_v2(licks, trials, N_TRIALS)
    # hist_iti, hist_prestim, hist_stim, hist_resp = get_lick_hist_per_trial_stim_till_resp(licks, trials)

    hist = [len(licks_per_trial_v2[idx]) for idx in range(len(licks_per_trial_v2))]
    try:
        inds_active, ind_inactive = get_active_inactive_inds(outcomes, hist, inactive_window_size)
        d_prime_cens, outcomes_cens = d_prime_session_cens(outcomes, ind_inactive)
        outcomes_cens = np.array(outcomes_cens)
    except:
        hist = np.array([])
        inds_active = np.array([])
        ind_inactive = np.array([])
        d_prime_cens = np.NaN
        outcomes_cens = np.array([])

    if not any(outcomes == 'NOT'):
        nogo_ind_by_cat, go_ind_by_cat, nogo_categories, go_categoris = get_inds_per_trial_type(trial_types, outcomes)
        group_count_none = [len(nogo_ind_by_cat[i]) for i in range(len(nogo_categories))]
        group_count_vis = [len(go_ind_by_cat[i]) for i in range(len(go_categoris))]
        # TODO: why this works and histogram not?! Investigate!
        # licks_per_trial = get_licks_per_trial(licks, trials, N_TRIALS)
        if IMAGING_RIG:
            try:
                date_animal = 'Date: ' + folder_path.split('/')[-2].split('_')[0] + ', Animal: ' + folder_path.split('/')[-2].split('_')[1] + ', Imaging rig: ' + str(IMAGING_RIG)
                date = folder_path.split('/')[-2].split('_')[0]
                animal = folder_path.split('/')[-2].split('_')[1]
            except:
                date_animal = 'Date: ' + folder_path.split('/')[-1].split('_')[0] + ', Animal: ' + folder_path.split('/')[-1].split('_')[1]
                date = folder_path.split('/')[-1].split('_')[0]
                animal = folder_path.split('/')[-1].split('_')[1]

        else:
            date_animal = 'Date: ' + folder_path.split('/')[-1].split('_')[0] + ', Animal: ' + folder_path.split('/')[-1].split('_')[1]
            date = folder_path.split('/')[-1].split('_')[0]
            animal = folder_path.split('/')[-1].split('_')[1]
        protocol = re.split('\d+', stimlog_file[stimlog].split('.')[0])[-1]
        savefig_title = stimlog_file[stimlog].split('.')[0] + '_behavior_yyplot_hist.png'
        plot_title = date_animal
        try:
            plot_behavior_yyplot_and_hist_figure(outcomes, trial_types, window_size, np.sum(group_count_vis), np.sum(group_count_none), licks, trials, protocol_variables, plot_title, savefig_title, IMAGING_RIG)
        # plt.savefig(desktop+folder_path.split('/')[-1]+'_behavior_yyplot_hist.png')
        except:
            print('Lick histogram could not be obtained. No plot, sorry!')
            plot_behavior_yyplot_and_info(outcomes, window_size, np.sum(group_count_vis), np.sum(group_count_none), trials, protocol_variables,plot_title, savefig_title)
        
        print('I love chocolate')
        # plot_licks_per_trial_unsorted(outcomes, trials, trial_types, licks_per_trial)
        savefig_title = stimlog_file[stimlog].split('.')[0] + '_licks_raster_hist.png'
        plot_licks_sorted_and_hist_figure(outcomes, trial_types, licks_per_trial_v2, trials, plot_title, savefig_title, IMAGING_RIG)
        if len(np.unique(trial_types)) == 4:
            licks_per_trial = get_licks_per_trial_v2(licks, trials, N_TRIALS)
            savefig_title = stimlog_file[stimlog].split('.')[0] + '_licks_raster_new.png'
            plot_licks_per_outcome(outcomes, trial_types, licks_per_trial, trials, plot_title, savefig_title, IMAGING_RIG)
        
    
    if OPTO:
        opto_inds = np.array([i for i in range(len(trials)) if 'opto' in trials[i].keys()])
        if len(opto_inds)>0:
            licks_per_trial = get_licks_per_trial_v2(licks, trials, N_TRIALS)
            savefig_title = stimlog_file[stimlog].split('.')[0] + '_licks_raster_new_opto.png'
            try:
                plot_licks_per_outcome_opto(outcomes, trial_types, licks_per_trial, trials, plot_title, savefig_title, IMAGING_RIG = True)
            except:
                print('premature opto, no plot')
            opto = np.array([True if 'opto' in trials[i].keys() else False for i in range(len(trials))])
            licks_per_trial = get_licks_per_trial_v2(licks, trials, N_TRIALS)
        else:
            licks_per_trial = get_licks_per_trial_v2(licks, trials, N_TRIALS)
            opto = np.array([False for idx in range(len(trials))])
    
    else:
        licks_per_trial = get_licks_per_trial_v2(licks, trials, N_TRIALS)
        opto = np.array([False for idx in range(len(trials))]) 
    df = pd.DataFrame({'stimulus': trial_types, 'outcome': outcomes, 'opto': opto, 'licks': licks_per_trial_v2, 'trial_timing': trials})
    analysis_folder = 'E:/data/analysis/'
    results_folder = analysis_folder + folder_path.split('/')[-1]
    if not os.path.exists(results_folder):
        os.makedirs(results_folder)
    df.to_pickle(results_folder+'/behavior.pkl')
    session_data = {'date': date, 'animal': animal,
        'protocol': protocol, 'session': stimlog_file[stimlog].split('.')[0].split('_')[1], 'N_TRIALS': N_TRIALS, 
        'n_visual': np.sum(group_count_vis), 'n_non_visual': np.sum(group_count_none), 
        'learnCR': learnCR, 'punishEarlyLicks': punishEarlyLicks, 
        'repeatIncorrect': repeatIncorrect, 'D_prime_full': d_prime_session(outcomes, len(outcomes)), 
        'Hit_full': np.sum(outcomes == 'H')/(np.sum(outcomes == 'H') + np.sum(outcomes == 'M')), 
        'CR_full': np.sum(outcomes == 'CR')/(np.sum(outcomes == 'CR')+np.sum(outcomes == 'FA')), 
        'EL_full': np.sum(outcomes == 'EL')/N_TRIALS, 
        'D_prime_active': d_prime_cens,
        'Hit_active':np.sum(outcomes[inds_active] == 'H')/(np.sum(outcomes[inds_active] == 'H') + np.sum(outcomes[inds_active] == 'M')) if len(inds_active)>0 else np.NaN, 
        'CR_active': np.sum(outcomes[inds_active] == 'CR')/(np.sum(outcomes[inds_active] == 'CR') + np.sum(outcomes[inds_active] == 'FA')) if len(inds_active)>0 else np.NaN, 
        'n_engaged': len(inds_active), 'n_diengaged':len(ind_inactive),
        'n_hit': np.sum(outcomes == 'H'), 'n_miss': np.sum(outcomes == 'M'),
        'n_cr': np.sum(outcomes == 'CR'), 'n_fa': np.sum(outcomes == 'FA'),
        'n_correct': np.sum(outcomes== 'H') + np.sum(outcomes == 'CR'),
        'correct_fraction': (np.sum(outcomes== 'H') + np.sum(outcomes == 'CR'))/N_TRIALS, 
        'correct_fraction_active': (np.sum(outcomes[inds_active] == 'H') + np.sum(outcomes[inds_active] == 'CR'))/len(inds_active)}

    # if exists(csv_file):
    #     with open(csv_file, 'a+', newline='') as file:
    #         writer = csv.DictWriter(file, fieldnames=fieldnames)
    #         writer.writerow(session_data)
    # else:
    #     with open(csv_file, 'w') as file:
    #         writer = csv.DictWriter(file, fieldnames=fieldnames)
    #         writer.writeheader()
    #         writer.writerow(session_data)
    
    print('Life is beautiful')


    
    # np.save(outputfile, outcomes)