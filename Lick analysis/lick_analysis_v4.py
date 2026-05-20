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

from pyparsing import line, line_end

# ... 
def condition(x, a, b):
    return x > a and x < b

# Global assumptions
N_TRIALS = 400
N_TRIALS_MIN = 20
inactive_window_size = 20
window_size = 20
IMAGING_RIG = True

# Get the current script directory
# open an explorer to chose a directory
tkinter.Tk().withdraw() # prevents an empty tkinter window from appearing
folder_path = filedialog.askdirectory()
os.chdir(folder_path) # enter this folder so that you can actually open files from there
sessions = glob.glob('*')
analysis_folder = 'E:/data/analysis/'

def get_single_session(folder_path, IMAGING_RIG):
    files = [f for f in os.listdir(folder_path) if os.path.isfile(os.path.join(folder_path, f))]

    # get a list of only stimlog files
    stimlog_file = list(filter(re.compile(".*stimlog").match, files))
    # get equivalent list of riglog files
    riglog_file = list(filter(re.compile(".*riglog").match, files))
    protocol_file = list(filter(re.compile(".*prot").match, files))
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
            if sum(np.isnan(tdiff)) == N_TRIALS:
                rig_stim_diff = round(float(re.findall(r"[-+]?\d*\.\d+|\d+", list(filter(re.compile(r"### START").match, lines))[0])[0]), 6)
                trials = synch_riglog_stimlog(trials, rig_stim_diff, N_TRIALS)
            else:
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
        licks_per_trial_v1 = get_licks_per_trial(licks, trials, N_TRIALS)
        licks_per_trial_v2 = get_licks_per_trial_v2(licks, trials, N_TRIALS)
        protocol = re.split('\d+', stimlog_file[stimlog].split('.')[0])[-1]
        # licks_per_trial = get_licks_per_trial(licks, trials, N_TRIALS)
        # imaging = np.array(list(filter(re.compile(r"\[1, |\[6, |\[7, |\[8, ").match, lines_riglog))) # 1-imaging, 6-cam1, 7-cam2, 8-cam3
        # imaging_time = list()
        # imaging_id = list()
        # if len(imaging):
        #     for idx in range(len(imaging)):
        #         imaging_time.append(float(re.findall(r'\[(.*?)\]', imaging[idx])[0].split(',')[2])/1000)
        #         imaging_id.append(int(re.findall(r'\[(.*?)\]', imaging[idx])[0].split(',')[-1]))
            
        return outcomes, trials, trial_types, licks_per_trial_v1, licks_per_trial_v2, protocol_variables, protocol


# for writing to csv
fieldnames = ['date', 'animal', 'protocol', 'session', 'N_TRIALS', 'n_visual', 'n_non_visual', 'learnCR',
    'punishEarlyLicks', 'repeatIncorrect', 'D_prime_full', 'Hit_full', 'CR_full', 'EL_full', 'D_prime_active', 'Hit_active', 'CR_active', 
    'Hit_end_removed', 'CR_end_removed', 'licks_iti_to_trial', 'n_engaged', 'n_diengaged', 'n_hit', 'n_miss', 'n_cr', 'n_fa', 'n_correct', 'correct_fraction', 'correct_fraction_active']
# absolute location of the csv file
# csv_file = 'C:\\Users\\Mihaela\\OneDrive - imec\\Documents\\PhD NERF\\' + 'mouse_behavior.csv'
# csv_file = 'C:\\Users\\bvis1\\Documents\\Code\\stimpy\\python_code\\tools\\' + 'mouse_behavior_lab.csv'
csv_file = 'C:\\Users\\mihaela\\Desktop\\' + 'mouse_behavior_imagingRig_v2.csv'

outcomes = np.array([])
trials = np.array([])
trial_types = np.array([])
licks_per_trial_v1 = np.array([])
licks_per_trial_v2 = np.array([])
# imaging_time = np.array([])
# imaging_id = np.array([])
for session in sessions:
    if os.path.isdir(folder_path+'/'+session):
        os.chdir(folder_path+'/'+session)
    else:
        continue
    outcomes_session, trials_session, trial_types_session, licks_per_trial_v1_session, licks_per_trial_v2_session, protocol_variables, protocol = get_single_session(folder_path = folder_path+'/'+session, IMAGING_RIG = IMAGING_RIG)
    outcomes = np.hstack((outcomes, np.array(outcomes_session)))
    trials = np.hstack((trials, np.array(trials_session)))
    trial_types = np.hstack((trial_types, np.array(trial_types_session)))
    try:
        licks_per_trial_v1 = np.hstack((licks_per_trial_v1, np.array(licks_per_trial_v1_session)))
        licks_per_trial_v2 = np.hstack((licks_per_trial_v2, np.array(licks_per_trial_v2_session)))
    except:
        licks_per_trial_v1 = np.array([])
        licks_per_trial_v2 = np.array([])
    # imaging_time = np.hstack((imaging_time, np.array(imaging_time_session)))
    # imaging_id = np.hstack((imaging_id, np.array(imaging_time_session)))

# get all files in the directory

    # hist_iti, hist_prestim, hist_stim, hist_resp = get_lick_hist_per_trial_stim_till_resp(licks, trials)

hist = [len(licks_per_trial_v1[idx]) for idx in range(len(licks_per_trial_v1))]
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
if not (any(outcomes == 'NOT')):
    nogo_ind_by_cat, go_ind_by_cat, nogo_categories, go_categoris = get_inds_per_trial_type(trial_types, outcomes)
    group_count_none = [len(nogo_ind_by_cat[i]) for i in range(len(nogo_categories))]
    group_count_vis = [len(go_ind_by_cat[i]) for i in range(len(go_categoris))]
    # TODO: why this works and histogram not?! Investigate!
    # licks_per_trial = get_licks_per_trial(licks, trials, N_TRIALS)

    date_animal = 'Date: ' + folder_path.split('/')[-1].split('_')[0] + ', Animal: ' + folder_path.split('/')[-1].split('_')[1]

    savefig_title = folder_path + '/' +folder_path.split('/')[-1].split('_')[0] + '_' + folder_path.split('/')[-1].split('_')[1] + '_behavior_yyplot_hist.png'
    plot_title = date_animal

    plot_behavior_yyplot_and_info_v2(outcomes, window_size, np.sum(group_count_vis), np.sum(group_count_none), trials, protocol_variables, licks_per_trial_v1, plot_title, savefig_title)

    print('I love chocolate')
    # plot_licks_per_trial_unsorted(outcomes, trials, trial_types, licks_per_trial)
    savefig_title = folder_path + '/' + folder_path.split('/')[-1].split('_')[0] + '_' + folder_path.split('/')[-1].split('_')[1] + '_licks_raster_hist.png'
    plot_licks_sorted_and_hist_figure(outcomes, trial_types, licks_per_trial_v1, trials, plot_title, savefig_title, IMAGING_RIG)
    if len(np.unique(trial_types)) == 4:
        savefig_title = folder_path + '/' +folder_path.split('/')[-1].split('_')[0] + '_' + folder_path.split('/')[-1].split('_')[1] + '_licks_raster_new.png'
        plot_licks_per_outcome(outcomes, trial_types, licks_per_trial_v2, trials, plot_title, savefig_title, IMAGING_RIG)

opto_inds = np.array([i for i in range(len(trials)) if 'opto' in trials[i].keys()])
PASSIVE = any(outcomes == 'NOT')
if len(opto_inds)>0:
    opto = np.array([True if 'opto' in trials[i].keys() else False for i in range(len(trials))])
    if not PASSIVE:
        savefig_title = folder_path.split('/')[-1].split('_')[0] + '_' + folder_path.split('/')[-1].split('_')[1] + '_licks_raster_new_opto.png'
        plot_licks_per_outcome_opto(outcomes, trial_types, licks_per_trial_v2, trials, plot_title, savefig_title, IMAGING_RIG = True)
        print('plot opto vs no opto')

N_TRIALS = len(trials)
if len(opto_inds)>0:
    if PASSIVE:
        df = pd.DataFrame({'stimulus': trial_types, 'outcome': outcomes,'opto': opto, 'licks': np.array([None for i in range(len(outcomes))]), 'trial_timing': trials})
    else:
        df = pd.DataFrame({'stimulus': trial_types, 'outcome': outcomes,'opto': opto, 'licks': licks_per_trial_v2, 'trial_timing': trials})

else:
    if PASSIVE:
        if licks_per_trial_v2.size == 0:
            df = pd.DataFrame({'stimulus': trial_types, 'outcome': outcomes, 'trial_timing': trials})
        else:
            df = pd.DataFrame({'stimulus': trial_types, 'outcome': outcomes, 'licks': licks_per_trial_v2, 'trial_timing': trials})

    else:
        df = pd.DataFrame({'stimulus': trial_types, 'outcome': outcomes, 'licks': licks_per_trial_v2, 'trial_timing': trials})

results_folder = analysis_folder + folder_path.split('/')[-1]
if not os.path.exists(results_folder):
    os.makedirs(results_folder)
df.to_pickle(results_folder+'/behavior.pkl')
# for i,t in enumerate(trials):
#     if IMAGING_RIG:
#         photo = t['photoindicator']
#     else:
#         photo = t['sending_stim']
#     licks_per_trial_v2[i] = licks_per_trial_v2[i] - photo
#     for k in t.keys():
#         t[k] = t[k]-photo

print('debug')

session_data = {'date': folder_path.split('/')[-1].split('_')[0], 
    'animal': folder_path.split('/')[-1].split('_')[1],
    'protocol': protocol, 'session': 'merged_recordings', 'N_TRIALS': N_TRIALS, 
    'n_visual': np.sum(group_count_vis), 'n_non_visual': np.sum(group_count_none), 
    'learnCR': protocol_variables[0], 'punishEarlyLicks': protocol_variables[1], 
    'repeatIncorrect': protocol_variables[2], 'D_prime_full': d_prime_session(outcomes, len(outcomes)), 
    'Hit_full': np.sum(outcomes == 'H')/(np.sum(outcomes == 'H') + np.sum(outcomes == 'M')), 
    'CR_full': np.sum(outcomes == 'CR')/(np.sum(outcomes == 'CR')+np.sum(outcomes == 'FA')), 
    'EL_full': np.sum(outcomes == 'EL')/N_TRIALS, 
    'D_prime_active': d_prime_cens,
    'Hit_active':np.sum(outcomes[inds_active] == 'H')/(np.sum(outcomes[inds_active] == 'H') + np.sum(outcomes[inds_active] == 'M')) if len(inds_active)>0 else np.NaN, 
    'CR_active': np.sum(outcomes[inds_active] == 'CR')/(np.sum(outcomes[inds_active] == 'CR') + np.sum(outcomes[inds_active] == 'FA')) if len(inds_active)>0 else np.NaN, 
    'Hit_end_removed':np.sum(outcomes_cens == 'H')/(np.sum(outcomes_cens == 'H') + np.sum(outcomes_cens == 'M')), 
    'CR_end_removed':np.sum(outcomes_cens == 'CR')/(np.sum(outcomes_cens == 'CR') + np.sum(outcomes_cens == 'FA')), 
    'n_engaged': len(inds_active), 'n_diengaged':len(ind_inactive),
    'n_hit': np.sum(outcomes == 'H'), 'n_miss': np.sum(outcomes == 'M'),
    'n_cr': np.sum(outcomes == 'CR'), 'n_fa': np.sum(outcomes == 'FA'),
    'n_correct': np.sum(outcomes== 'H') + np.sum(outcomes == 'CR'),
    'correct_fraction': (np.sum(outcomes== 'H') + np.sum(outcomes == 'CR'))/N_TRIALS, 
    'correct_fraction_active': (np.sum(outcomes[inds_active] == 'H') + np.sum(outcomes[inds_active] == 'CR'))/len(inds_active)}

if exists(csv_file):
    with open(csv_file, 'a+', newline='') as file:
        writer = csv.DictWriter(file, fieldnames=fieldnames)
        writer.writerow(session_data)
else:
    with open(csv_file, 'w') as file:
        writer = csv.DictWriter(file, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerow(session_data)

    # plot_title = date_animal + protocol
    
    # fig, ax = plt.subplots(figsize = [16,9])
    # savefig_title = stimlog_file[stimlog].split('.')[0] + '_licks_sorted.png'
    # lick_df = plot_licks_sorted(ax, outcomes, trial_types, licks_per_trial, trials)
    # plt.title(date_animal, fontsize = 45)
    # plt.savefig(savefig_title, format = 'png')
    # # savefig_title = stimlog_file[stimlog].split('.')[0] + '_behavior_yyplot_hist_poster.png'
    # # plot_behavior_yyplot_and_hist_figure_poster(outcomes, window_size, licks, trials, plot_title, savefig_title)
    # savefig_title = stimlog_file[stimlog].split('.')[0] + '_licks_bystimtype_hist.png'
    # plot_licks_bystim_hist_figure(outcomes, trial_types, licks_per_trial, trials, plot_title, savefig_title)
    
    
print('Life is beautiful')
