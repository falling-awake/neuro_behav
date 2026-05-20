from cProfile import label
from operator import ge
import os
import re
import sys
from turtle import color
import numpy as np
import matplotlib.pyplot as plt
import matplotlib
from matplotlib.ticker import AutoMinorLocator
from pathlib import Path
from collections import deque
import pandas as pd
import seaborn as sns
from scipy.stats import norm  
from pyparsing import line, line_end
from itertools import groupby
import ast


def check_folders_consistency(stimrig_path, imaging_path):
    date = stimrig_path.split('/')[-2].split('_')[0]
    animal = stimrig_path.split('/')[-2].split('_')[1]
    session = stimrig_path.split('/')[-1]
    if (date != imaging_path.split('/')[-2].split('_')[0]):
        print('Riglogs and imaging folders are not from the same date!')
        return False
    if (animal != imaging_path.split('/')[-2].split('_')[1]):
        print('Riglogs and imaging data are not from the same animal!')
        return False
    if (session != imaging_path.split('/')[-1]):
        print('Riglogs and imaging data are not from the same session!')
        return False
    return True

def get_info_per_trial_noPhoto(state, timestamp, N_TRIALS):
    # ind = [i for i,v in enumerate(state) if v is not None]
    # state = [state[i] for i in ind]
    # state = state[:max(i for i,v in enumerate(state) if v == 'trial_end')+1]
    # timestamp = [timestamp[i] for i in ind]
    # # timestamp = timestamp[:len(state)]
    # timestamp.sort()
    state_new = np.array([x for _,x in sorted(zip(timestamp, state))])
    prestim_inds = np.array([i for i, s in enumerate(state_new) if 'pre_stim' in s], dtype = 'int')
    end_inds = np.array([i for i, s in enumerate(state_new) if 'trial_end' in s], dtype = 'int')
    setup_inds = np.array([i for i, s in enumerate(state_new) if 'trial_setup' in s], dtype = 'int')
    trials = list()
    trial_timestamps = timestamp[prestim_inds[0]:end_inds[0]+1]
    trial_states = state_new[prestim_inds[0]:end_inds[0]+1]
    trial_dict = dict(zip(trial_states, trial_timestamps))
    trials.append(trial_dict)
    end_inds = end_inds[1:]
    if len(setup_inds) == N_TRIALS:
        setup_inds = setup_inds[1:]
        
    for trial_id in range(len(setup_inds)):
        trial_timestamps = timestamp[setup_inds[trial_id]:end_inds[trial_id]+1]
        trial_states = state_new[setup_inds[trial_id]:end_inds[trial_id]+1]
        trial_dict = dict(zip(trial_states, trial_timestamps))
        trials.append(trial_dict)
    return trials


def get_protocol_variable(protocol_variables):
    ind = [i for i,v in enumerate(protocol_variables) if 'repeatIncorrect' in v]
    if len(ind) == 0:
        repeatIncorrect = np.NaN
    else:
        repeatIncorrect = protocol_variables[ind[0]].split(' = ')[1][:-1]
    ind = [i for i,v in enumerate(protocol_variables) if 'punishEarlyLicks' in v]
    if len(ind) == 0:
        punishEarlyLicks = np.NaN
    else: 
        punishEarlyLicks = protocol_variables[ind[0]].split(' = ')[1]
    ind = [i for i,v in enumerate(protocol_variables) if 'learnCR' in v]
    if len(ind) == 0:
        learnCR = np.NaN
    else:
        learnCR = protocol_variables[ind[0]].split(' = ')[1]

    return repeatIncorrect, punishEarlyLicks, learnCR


def local_performance_over_trial(outcomes, window_size):
    ''' 
    rolling-window hit-rate calculation
    h = h/(h+m), where h - hit, m - miss
    input: 
    outcomes - numpy array of trial outcomes within a session
    window_size - integer, number of trials to consider per window
    '''
    if window_size > len(outcomes):
        print('Window size must be smaller than the number of trials')
        return
    hit_rate = list()
    cr_rate = list()
    el_rate = list()
    for idx in range(len(outcomes)-window_size):
        local_outcomes = outcomes[idx:idx+window_size]
        local_outcomes = np.array(local_outcomes)
        local_hit = np.sum(local_outcomes == 'H')/(np.sum(local_outcomes == 'M') + np.sum(local_outcomes == 'H'))
        local_cr = np.sum(local_outcomes == 'CR')/(np.sum(local_outcomes == 'CR') + np.sum(local_outcomes == 'FA'))
        local_el = np.sum(local_outcomes == 'EL')/len(local_outcomes)
        hit_rate.append(local_hit)
        cr_rate.append(local_cr)
        el_rate.append(local_el)
    return hit_rate, cr_rate, el_rate


def get_lick_hist_per_trial_stim_till_resp(licks, trials):
    N_TRIALS = len(trials)
    bins = np.array([])
    bins = np.hstack((bins, trials[0]['pre_stim']))
    for i in range(N_TRIALS):
        bins = np.hstack((bins, trials[i]['trial_end']))
    
    
    licks_iti = np.array([])
    licks_prestim = np.array([])
    licks_stim = np.array([])
    licks_resp = np.array([])
    first_trial = [licks[i] for i, v in enumerate(licks) if v>=trials[0]['pre_stim'] and v<trials[0]['trial_end']]
    pre_stim = [first_trial[i] for i, v in enumerate(first_trial) if v>=trials[0]['pre_stim'] and v<trials[0]['photoindicator']]
    licks_prestim = np.hstack((licks_prestim, pre_stim))
    stim = [first_trial[i] for i,v in enumerate(first_trial) if v>=trials[0]['photoindicator'] and v<trials[0]['sense_resp']]
    licks_stim = np.hstack((licks_stim, stim))
    resp = [first_trial[i] for i,v in enumerate(first_trial) if v>=trials[0]['sense_resp'] and v<=trials[0]['trial_end']]
    licks_resp = np.hstack((licks_resp, resp))
    
    for idx in range(1, len(trials)):
        pre_stim = [licks[i] for i, v in enumerate(licks) if v>=trials[idx]['pre_stim'] and v<trials[idx]['photoindicator']]
        licks_prestim = np.hstack((licks_prestim, pre_stim))
        stim = [licks[i] for i,v in enumerate(licks) if v>=trials[idx]['photoindicator'] and v<=trials[idx]['sense_resp']]
        licks_stim = np.hstack((licks_stim, stim))
        resp = [licks[i] for i,v in enumerate(licks) if v>trials[idx]['sense_resp'] and v<=trials[idx]['trial_end']]
        licks_resp = np.hstack((licks_resp, resp))
    to_del = np.array([])
    for i in range(1,len(bins)):
        if bins[i] < bins[i-1]:
            to_del = np.hstack((to_del, i))
    
    if len(to_del) > 0:
        bins = np.delete(bins, range(int(to_del[0]), N_TRIALS))
        temp = np.array([i for i,v in enumerate(licks_iti) if v > trials[int(to_del[0])]['trial_end']])
        if len(temp) > 0:
            licks_iti = np.delete(licks_iti, temp)
        hist_iti, _= np.histogram(licks_iti, bins)
        temp = np.array([i for i,v in enumerate(licks_prestim) if v > trials[int(to_del[0])]['trial_end']])
        if len(temp) > 0:
            licks_prestim = np.delete(licks_prestim, temp)
        hist_prestim, _ = np.histogram(licks_prestim, bins)
        temp = np.array([i for i,v in enumerate(licks_stim) if v > trials[int(to_del[0])]['trial_end']])
        if len(temp) > 0:
            licks_stim = np.delete(licks_stim, temp)
        hist_stim, _ = np.histogram(licks_stim, bins)
        temp = np.array([i for i,v in enumerate(licks_resp) if v > trials[int(to_del[0])]['trial_end']])
        if len(temp) > 0:
            licks_resp = np.delete(licks_resp, temp)
        hist_resp, _= np.histogram(licks_resp, bins)
    else: 
        hist_iti, _= np.histogram(licks_iti, bins)
        hist_prestim, _ = np.histogram(licks_prestim, bins)
        hist_stim, _ = np.histogram(licks_stim, bins)
        hist_resp, _= np.histogram(licks_resp, bins)
    return hist_iti, hist_prestim, hist_stim, hist_resp



def get_lick_hist_per_trial(licks, trials, IMAGING_RIG = True):
    N_TRIALS = len(trials)
    bins = np.array([])
    bins = np.hstack((bins, trials[0]['pre_stim']))
    for i in range(N_TRIALS):
        bins = np.hstack((bins, trials[i]['trial_end']))
    
    licks_iti = np.array([])
    licks_prestim = np.array([])
    licks_el = np.array([])
    licks_rest = np.array([])
    first_trial = [licks[i] for i, v in enumerate(licks) if v>=trials[0]['pre_stim'] and v<trials[0]['trial_end']]
    if IMAGING_RIG:
        pre_stim = [first_trial[i] for i, v in enumerate(first_trial) if v>=trials[0]['pre_stim'] and v<trials[0]['photoindicator']]
    else:
        pre_stim = [first_trial[i] for i, v in enumerate(first_trial) if v>=trials[0]['pre_stim'] and v<trials[0]['sending_stim']]
    licks_prestim = np.hstack((licks_prestim, pre_stim))
    if 'sense_resp' not in trials[0]:
        if IMAGING_RIG:
            el = [first_trial[i] for i,v in enumerate(first_trial) if v>=trials[0]['photoindicator'] and v<=trials[0]['punishment']]
        else:
            el = [first_trial[i] for i,v in enumerate(first_trial) if v>=trials[0]['sending_stim'] and v<=trials[0]['punishment']]
        licks_el = np.hstack((licks_el, el))
        rest = [first_trial[i] for i,v in enumerate(first_trial) if v>=trials[0]['punishment'] and v<=trials[0]['trial_end']]
        licks_rest = np.hstack((licks_rest, rest))
    else:
        rest = [first_trial[i] for i,v in enumerate(first_trial) if v>=trials[0]['sense_resp'] and v<=trials[0]['trial_end']]
        licks_rest = np.hstack((licks_rest, rest))

    for idx in range(1, len(trials)):
        iti = [licks[i] for i, v in enumerate(licks) if v>=trials[idx]['trial_setup'] and v<trials[idx]['pre_stim']]
        licks_iti = np.hstack((licks_iti, iti))
        if IMAGING_RIG:
            pre_stim = [licks[i] for i,v in enumerate(licks) if v>=trials[idx]['pre_stim'] and v<trials[idx]['photoindicator']]
        else:
            pre_stim = [licks[i] for i,v in enumerate(licks) if v>=trials[idx]['pre_stim'] and v<trials[idx]['sending_stim']]
        licks_prestim = np.hstack((licks_prestim, pre_stim))
        if 'sense_resp' not in trials[idx]:
            if IMAGING_RIG:
                el = [licks[i] for i,v in enumerate(licks) if v>=trials[idx]['photoindicator'] and v<trials[idx]['punishment']]
            else:
                el = [licks[i] for i,v in enumerate(licks) if v>=trials[idx]['sending_stim'] and v<trials[idx]['punishment']]
            licks_el = np.hstack((licks_el, el))
            rest = [licks[i] for i,v in enumerate(licks) if v>=trials[idx]['punishment'] and v<=trials[idx]['trial_end']]
            licks_rest = np.hstack((licks_rest, rest))
        else:
            rest = [licks[i] for i,v in enumerate(licks) if v>=trials[idx]['sense_resp'] and v<=trials[idx]['trial_end']]
            licks_rest = np.hstack((licks_rest, rest))
    to_del = np.array([])
    for i in range(1,len(bins)):
        if bins[i] < bins[i-1]:
            to_del = np.hstack((to_del, i))
    
    if len(to_del) > 0:
        bins = np.delete(bins, range(int(to_del[0]), N_TRIALS))
        temp = np.array([i for i,v in enumerate(licks_iti) if v > trials[int(to_del[0])]['trial_end']])
        if len(temp) > 0:
            licks_iti = np.delete(licks_iti, temp)
        hist_iti, _= np.histogram(licks_iti, bins)
        temp = np.array([i for i,v in enumerate(licks_prestim) if v > trials[int(to_del[0])]['trial_end']])
        if len(temp) > 0:
            licks_prestim = np.delete(licks_prestim, temp)
        hist_prestim, _ = np.histogram(licks_prestim, bins)
        temp = np.array([i for i,v in enumerate(licks_el) if v > trials[int(to_del[0])]['trial_end']])
        if len(temp) > 0:
            licks_el = np.delete(licks_el, temp)
        hist_el, _ = np.histogram(licks_el, bins)
        temp = np.array([i for i,v in enumerate(licks_rest) if v > trials[int(to_del[0])]['trial_end']])
        if len(temp) > 0:
            licks_rest = np.delete(licks_rest, temp)
        hist_rest, _= np.histogram(licks_rest, bins)
    else: 
        hist_iti, _= np.histogram(licks_iti, bins)
        hist_prestim, _ = np.histogram(licks_prestim, bins)
        hist_el, _ = np.histogram(licks_el, bins)
        hist_rest, _= np.histogram(licks_rest, bins)
    return hist_iti, hist_prestim, hist_el, hist_rest


def d_prime_session(outcomes,index):
    outcomes_sub = outcomes[0:index]
    outcomes_sub = np.array(outcomes_sub)
    h_rate =  np.sum(outcomes_sub == 'H')/(np.sum(outcomes_sub == 'M') + np.sum(outcomes_sub == 'H')) 
    f_rate = np.sum(outcomes_sub == 'FA')/(np.sum(outcomes_sub == 'CR') + np.sum(outcomes_sub == 'FA'))     
    Z = norm.ppf
    if h_rate == 0:
        h_rate = 0.001
    if h_rate == 1:
        h_rate = 0.999
    if f_rate == 0:
        f_rate = 0.001
    if f_rate == 1:
        f_rate = 0.999                       
    d_prime = Z(h_rate) - Z(f_rate)
    return d_prime

def get_active_inactive_inds(outcomes, hist, window_size):
    outcomes = np.array(outcomes)
    inds_active = np.array(np.arange(0, len(outcomes)))
    hist = np.array(hist)
    zero_counts = np.array([sum( 1 for _ in g) for i,g in groupby(hist) if i == 0])
    zero_inds = np.array([i for i in range(len(hist)) if hist[i] ==0])
    diff_zero_inds = np.hstack((1, np.diff(zero_inds)))
    if len(zero_inds)>0:
        first_zero_ind = np.hstack((zero_inds[0], np.array([zero_inds[i] for i in range(len(diff_zero_inds)) if diff_zero_inds[i]!=1])))
    else:
        first_zero_ind = np.array([])
    # last = outcomes[len(outcomes)-30:len(outcomes)]
    # if np.sum(last == 'M') + np.sum(last == 'CR') == 30:
    #     outcomes = np.delete(outcomes, np.arange(len(outcomes)-1, len(outcomes)-1-30, -1))

    to_remove = np.where(zero_counts>=window_size)
    inds_inactive = np.array([])
    if len(to_remove[0])>0:
        # temp = np.arange(first_zero_ind[to_remove], first_zero_ind[to_remove]+zero_counts[to_remove])
        temp = np.hstack((np.arange(first_zero_ind[to_remove[0][i]], first_zero_ind[to_remove[0][i]]+zero_counts[to_remove[0][i]]) for i in range(len(to_remove[0]))))
        if temp[0] <=3:
            temp = np.hstack((np.arange(0, temp[0]), temp))
        inds_inactive = np.hstack((inds_inactive, temp))
        # outcomes = np.delete(outcomes, temp)
        # hist = np.delete(hist, temp)
        zero_counts = np.delete(zero_counts, to_remove)
        first_zero_ind = np.delete(first_zero_ind, to_remove)
    # to_remove = np.array([])
    for idx in range(len(first_zero_ind)):
        temp = np.arange(first_zero_ind[idx],first_zero_ind[idx]+window_size)
        if temp[-1] > len(outcomes)-1:
            temp_ind = np.where(temp == len(outcomes)-1)[0][0]
            if np.sum(hist[temp[:temp_ind+1]]) <=3:
                temp = temp[:temp_ind+1]
                inds_inactive = np.hstack((inds_inactive, temp))
                break
            else:
                continue
        if np.sum(hist[temp]) <=3:
            inds_inactive = np.hstack((inds_inactive, temp))
    if len(inds_inactive)>0:
        inds_inactive = inds_inactive.astype(int)
        inds_inactive.sort()
        inds_inactive = np.unique(inds_inactive) # just in case
        # if there two windwos of inactivity spaced <=3 trials away - merge them
        if np.sum(np.diff(inds_inactive)) > len(inds_inactive)-1:
            wind_breaks = np.where(np.diff(inds_inactive)>1)[0]
            if len(wind_breaks) == 1 and (inds_inactive[wind_breaks[0]+1] - inds_inactive[wind_breaks[0]]) <=3:
                inds_inactive = np.array(range(inds_inactive[0], inds_inactive[-1]+1))
            temp_del = np.array([])
            if len(inds_inactive[0:wind_breaks[0]+1]) < window_size:
                tem_del = np.hstack((temp_del, inds_inactive[0:wind_breaks[0]+1]))
            for i in range(1,len(wind_breaks)-1):
                temp = inds_inactive[wind_breaks[i]+1:wind_breaks[i+1]+1]
                if len(temp) < window_size:
                    temp_del = np.hstack((tem_del, temp))
            if len(inds_inactive[wind_breaks[-1]+1::]) < 0:
                temp_del = np.hstack((temp_del, inds_inactive[wind_breaks[-1]+1::]))
            if len(temp_del)>0:
                inds_inactive = np.delete(inds_inactive, temp_del)
        inds_active = np.delete(inds_active, inds_inactive)
    else:
        inds_inactive = np.array([])
    return inds_active, inds_inactive


def d_prime_session_cens(outcomes, inds_inactive):
    N_TRIALS = len(outcomes)
    inds = np.array(list(set(np.array(range(0, N_TRIALS))) - set(inds_inactive)))
    outcomes_cens = outcomes[inds]
    # break_inds = np.where(np.hstack((1, np.diff(inds_inactive)))!=1)[0]
    # if len(break_inds)>0:
    #     last_window = inds_inactive[break_inds[-1]:]
    # else:
    #     last_window = inds_inactive

    # # check whether the last inactivity window is at the end of the session
    # if len(inds_inactive) > 0 and (last_window[-1] == N_TRIALS -1 or N_TRIALS-1-last_window[-1] <=10):
    #     outcomes_cens = outcomes[:last_window[0]]
    # else:
    #     outcomes_cens = outcomes
    
    Z = norm.ppf
    h_rate =  np.sum(outcomes_cens == 'H')/(np.sum(outcomes_cens == 'M') + np.sum(outcomes_cens == 'H')) 
    f_rate = np.sum(outcomes_cens == 'FA')/(np.sum(outcomes_cens == 'CR') + np.sum(outcomes_cens == 'FA'))
    if h_rate == 0:
        h_rate = 0.001
    if h_rate == 1:
        h_rate = 0.999
    if f_rate == 0:
        f_rate = 0.001
    if f_rate == 1:
        f_rate = 0.999 
    d_prime = Z(h_rate) - Z(f_rate)
    return d_prime, outcomes_cens


def get_info_per_trial(state, timestamp, photoindicator_time, N_TRIALS):
    ind = [i for i,v in enumerate(state) if v is not None]
    state = [state[i] for i in ind]
    if state[0] == 'trial_setup':
        state = state[1:]
        ind = ind[1:]
    state = state[:max(i for i,v in enumerate(state) if v == 'trial_end')+1]
    timestamp = [timestamp[i] for i in ind]
    # timestamp = timestamp[:len(state)]
    timestamp_new = timestamp + photoindicator_time
    photo_state = ['photoindicator' for i in range(N_TRIALS)]
    state_new = [x for _,x in sorted(zip(timestamp_new, state + photo_state))]
    timestamp_new.sort()
    prestim_inds = [i for i, s in enumerate(state_new) if 'pre_stim' in s]
    end_inds = [i for i, s in enumerate(state_new) if 'trial_end' in s]
    setup_inds = [i for i, s in enumerate(state_new) if 'trial_setup' in s]
    trials = list()
    first_trial_timestamps = timestamp_new[prestim_inds[0]:end_inds[0]+1]
    first_trial_states = state_new[prestim_inds[0]:end_inds[0]+1]
    trial_dict = dict(zip(first_trial_states, first_trial_timestamps))
    trials.append(trial_dict)
    end_inds.pop(0)
    for trial_id in range(len(prestim_inds)-1):
        trial_timestamps = timestamp_new[setup_inds[trial_id]:end_inds[trial_id]+1]
        trial_states = state_new[setup_inds[trial_id]:end_inds[trial_id]+1]
        trial_dict = dict(zip(trial_states, trial_timestamps))
        trials.append(trial_dict)

    return trials
    

# from stimlog and riglog
def get_timestamps_reward(outcomes, trials, riglog_lines):
    # hit trials get rewarded
    hit_inds = [i for i, s in enumerate(outcomes) if s == 'H']
    reward_stimlog = list()
    reward_riglog = list()
    for idx in range(len(hit_inds)):
        reward_stimlog.append(trials[hit_inds[idx]]['reward'])
    
    riglog_reward_lines = list(filter(re.compile(r"\[4, ").match, riglog_lines))
    for idx in range(len(riglog_reward_lines)):
        reward_riglog.append(int(re.findall(r'\[(.*?)\]', riglog_reward_lines[idx])[0].split(',')[1])/1000)

    return reward_stimlog, reward_riglog


# get time difference between riglog and stimlog
def get_tdiff(riglog_lines, stimlog_lines, outcomes, state, timestamp, N_TRIALS):
    # photoindicator on from stimlog
    photoindicator_stimlog = list(filter(re.compile(r"1 ").match, stimlog_lines))
    photoindicator_stimlog_list = list()
    for i in range(len(photoindicator_stimlog)):
        line = photoindicator_stimlog[i]
        line = line.replace('[', '').replace(']', '').replace(',', '').replace('\n', '')
        line = line.split(' ')
        photoindicator_stimlog_list.append([ast.literal_eval(line[1]), ast.literal_eval(line[2])])

    # photoindicator_true = [i for i in photoindicator_stimlog if '[True,' in i]
    photoindicator_time = [array[0] for array in photoindicator_stimlog_list if True in array]
    # for idx in range(len(photoindicator_true)):
    #     photoindicator_time.append(float(re.findall(r"[-+]?(?:\d*\.\d+|\d+)", photoindicator_true[idx])[1]))

    # riglog screen info
    screen_riglog = np.array(list(filter(re.compile(r"\[0, ").match, riglog_lines)))
    screen_riglog_list = list()
    for i in range(len(screen_riglog)):
        screen_riglog_list.append(ast.literal_eval(screen_riglog[i]))
    
    screen_riglog_list = [array for array in screen_riglog_list if not (array[-1] == 0 or array[-1] > N_TRIALS)]
    opto_riglog = np.array(list(filter(re.compile(r"\[15, ").match, riglog_lines))) ## CHANGED FOR 1
      
    if len(screen_riglog_list) == 0:
        print('Photoindicator not working! Check the set up!')
        trials = get_info_per_trial(state, timestamp, photoindicator_time, N_TRIALS)
        reward_stimlog, reward_riglog = get_timestamps_reward(outcomes, trials, riglog_lines)
        try:
            tdiff = abs(np.subtract(reward_stimlog, reward_riglog))
        except:
            if len(reward_riglog)>len(reward_stimlog):
                reward_riglog = reward_riglog[0:len(reward_stimlog)]
                tdiff = abs(np.subtract(reward_stimlog, reward_riglog))
            else:
                reward_stimlog = reward_stimlog[0:len(reward_riglog)]
                tdiff = abs(np.subtract(reward_stimlog, reward_riglog))
    else:
        # irregular_ind = np.array([i for i, v in enumerate(screen_riglog) if v.endswith(', 0]\n')])
        # if len(irregular_ind) > 0:
        #     screen_riglog = np.delete(screen_riglog, irregular_ind)
        screen_riglog_start = screen_riglog_list[::2] #CHANGED
        screen_riglog_time = [screen_riglog_start[i][1]/1000 for i in range(len(screen_riglog_start))]
        # for idx in range(len(screen_riglog_start)):
        #     screen_riglog_time.append(float(re.findall(r'\[(.*?)\]', screen_riglog_start[idx])[0].split(',')[2])/1000)
        # sometimes riglog registers more trials than stimlog
        # if len(screen_riglog_start) > N_TRIALS:
        #     screen_riglog_start = screen_riglog_start[0:N_TRIALS]
        #     screen_riglog_time = screen_riglog_time[0:N_TRIALS]

        # but if there are less trials, look at rewards for synchronization
        if len(screen_riglog_start) != N_TRIALS:
            print('Check riglog photoindicator, something is wrong!')
            trials = get_info_per_trial(state, timestamp, photoindicator_time, N_TRIALS)
            reward_stimlog, reward_riglog = get_timestamps_reward(outcomes, trials, riglog_lines)
            if len(reward_riglog) != len(reward_stimlog):
                sys.exit('Not all rewards are in both riglog and stimlog!! Terminating!!!')
            tdiff = abs(np.subtract(reward_stimlog, reward_riglog))
        else:
            if len(photoindicator_time) > N_TRIALS:
                photoindicator_time = photoindicator_time[:N_TRIALS]
            tdiff = np.subtract(photoindicator_time, screen_riglog_time)
            if len(opto_riglog)>0:
                opto_start = opto_riglog[::2]
                opto_riglog_time = list()
                for idx in range(len(opto_start)):
                    opto_riglog_time.append(float(re.findall(r'\[(.*?)\]', opto_start[idx])[0].split(',')[2])/1000)
                opto_state = np.array(['opto' for i in range(len(opto_riglog_time))])
                opto_riglog_time = np.array(opto_riglog_time)
                opto_riglog_time = opto_riglog_time + np.mean(tdiff)
                timestamp_new = np.hstack((timestamp, opto_riglog_time))
                state_new = np.hstack((np.array(state), opto_state))
                state_new = [x for _,x in sorted(zip(timestamp_new, state_new))]
                timestamp_new = np.sort(timestamp_new)
                timestamp = timestamp_new
                state = state_new
            trials = get_info_per_trial(state, timestamp, photoindicator_time, N_TRIALS)


    if len(tdiff) != N_TRIALS:
        print('Synching performed based on reward time logs')
        tdiff = [np.mean(tdiff) for i in range(N_TRIALS)]

    return tdiff, photoindicator_time, trials


# trial outcomes in human language
def map_outcomes(n):
    if n == 1:
        return 'M'
    elif n == 2:
        return 'H'
    elif n == 3:
        return 'CR'
    elif n == 4:
        return 'FA'
    elif n == 5:
        return 'EL'
    elif n == 6:
        return 'AR'
    elif n == 7:
        return 'NOT'

# within trial states in human language
def map_state(n):
    if n == 0:
        return 'trial_setup'
    elif n == 1:
        return 'pre_stim'
    elif n == 2:
        return 'sending_stim'
    elif n == 3:
        return 'sense_resp'
    elif n == 4:
        return 'reward'
    elif n == 5:
        return 'punishment'
    elif n == 6:
        return 'trial_end'

# get vector of trial outcomes coded in English :)
def get_trials_outcome(trials_info):
    # Trial outcomes in an array
    outcomes = list()
    for trial_id in range(0, len(trials_info)):
        outcomes.append(int(re.search(r'(\d+)\D+$', trials_info[trial_id]).group(1)))

    outcomes_human = list(map(map_outcomes, outcomes))
    outcomes_human = np.array(outcomes_human)    
    return outcomes_human

# get vectors of trial states and corresponding timestamps from stimlog
def get_state_timestamp(trials_states):
    state = list()
    timestamp = list()
    for idx in range(len(trials_states)):
        # if idx == len(trials_states)-1:
        #     print('we are at the end')
        state.append(int(re.findall(r'\[(.*?)\]', trials_states[idx])[0].split(',')[0])) 
        timestamp.append(np.fromstring(trials_states[idx], dtype = float, sep = ' ')[1])

    state_human = list(map(map_state, state))
    return state_human, timestamp


# stimlog is later than riglog
def synch_riglog_stimlog(trials, tdiff, N_TRIALS):
    for trial_id in range(N_TRIALS):
        for key in trials[trial_id]:
            if hasattr(tdiff, "__len__"):
                trials[trial_id][key] = trials[trial_id][key] - tdiff[trial_id]
            else:
                trials[trial_id][key] = trials[trial_id][key] - tdiff
    return trials


# vector of all licks, including rewarded ones
def get_licks(riglog_lines):
    licks_lines = list(filter(re.compile(r"\[3, ").match, riglog_lines))
    reward_lines = list(filter(re.compile(r"\[4, ").match, riglog_lines))
    licks = list()
    rewards = list()
    for idx in range(len(licks_lines)):
        licks.append(float(re.findall(r'\[(.*?)\]', licks_lines[idx])[0].split(',')[2])/1000)

    for idx in range(len(reward_lines)):
        rewards.append(float(re.findall(r'\[(.*?)\]', reward_lines[idx])[0].split(',')[2])/1000)

    licks = licks + rewards
    licks = np.array(licks)
    licks = np.sort(licks)
    return licks

def get_trial_types(trial_types, N_TRIALS):
    # tbd = [i for i, v in enumerate(trial_types) if 'to_be_determined' in v]
    # outcome_inds = list(set([i for i in range(len(trial_types))]) - set(tbd))
    # trial_types = [trial_types[outcome_inds[i]] for i in range(len(outcome_inds))]
    possible_outcomes = np.array(['hit', 'miss', 'correct_rejection', 'false_alarm', 'early_lick', 'auto_reward', 'nothing'])
    trial_types = np.array([trial_types[i] for i,v in enumerate(trial_types) if any(outcome in v for outcome in possible_outcomes)])
    if len(trial_types) != N_TRIALS:
        print('Trial types are not equal to N Trials')
        sys.exit()
    
    types_vec = list()
    for idx in range(N_TRIALS):
       types_vec.append(re.findall(r'\[(.*?)\]', trial_types[idx])[0].split(',')[0].strip('\''))

    types_vec = np.array(types_vec)
    return types_vec

def get_licks_per_trial_v2(licks, trials, N_TRIALS):
    licks = np.array(licks)
    trials = np.array(trials)
    licks_per_trial = list()
    for trial_id in range(N_TRIALS):
        if trial_id == 0:
            lick_inds = np.array([i for i,v in enumerate(licks) if v>= trials[trial_id]['pre_stim'] and v<trials[trial_id]['trial_end']])
            if len(lick_inds)>0:
                licks_per_trial.append(licks[lick_inds])
            else:
                licks_per_trial.append(np.array([]))
        else:
            lick_inds = np.array([i for i,v in enumerate(licks) if v>= trials[trial_id]['trial_setup'] and v<trials[trial_id]['trial_end']])
            if len(lick_inds)>0:
                if any((licks[lick_inds] - trials[trial_id]['sending_stim'])<-7):
                    print(trial_id)
                    print('debug')
                licks_per_trial.append(licks[lick_inds])
            else:
                licks_per_trial.append(np.array([]))
    licks_per_trial = np.array(licks_per_trial)
    return licks_per_trial

def get_imaging_per_trial(imaging_time, imaging_id, trials):
    imaging_time = np.array(imaging_time)
    imaging_id = np.array(imaging_id)
    frame_time_per_trial = list()
    frame_id_per_trial = list()
    for trial_id in range(len(trials)):
        if 'trial_setup' in trials[trial_id].keys():
            ind = np.array([i for i,v in enumerate(imaging_time) if v>= trials[trial_id]['trial_setup'] and v<trials[trial_id]['trial_end']])
        else:
            ind = np.array([i for i,v in enumerate(imaging_time) if v>= trials[trial_id]['pre_stim'] and v<trials[trial_id]['trial_end']])
        if len(ind):
            frame_time_per_trial.append(imaging_time[ind])
            frame_id_per_trial.append(imaging_id[ind])
    frame_time_per_trial = np.array(frame_time_per_trial)
    frame_id_per_trial = np.array(frame_id_per_trial)
    return frame_time_per_trial, frame_id_per_trial
        


def get_licks_per_trial(licks, trials, N_TRIALS):
    licks_per_trial = list()
    licks = np.array(licks)
    trials = np.array(trials)
    for trial_id in range(N_TRIALS-1):
        lick_inds = [i for i,v in enumerate(licks) if v>= trials[trial_id]['pre_stim'] and v<trials[trial_id+1]['pre_stim']]
        if len(lick_inds) == 0:
            licks_per_trial.append([])
        else:
            temp = licks[lick_inds[0]:lick_inds[-1]+1]
            licks_per_trial.append(temp)
    lick_inds = [i for i,v in enumerate(licks) if v>=trials[trial_id+1]['pre_stim'] and v<=trials[trial_id+1]['trial_end']]
    if len(lick_inds) == 0:
        licks_per_trial.append([])
    else:
        
        temp = licks[lick_inds[0]:lick_inds[-1]+1]
        licks_per_trial.append(temp)
    
    # for trial_id in range(N_TRIALS):
    #     if trial_id == 0:
    #         licks_inds = [i for i, v in enumerate(licks) if v >= trials[trial_id]['pre_stim'] and v<=trials[trial_id]['trial_end']]
    #     else:
    #         licks_inds = [i for i, v in enumerate(licks) if v >= trials[trial_id]['trial_setup'] and v<=trials[trial_id]['trial_end']]
    #     if len(licks_inds) == 0:
    #         licks_per_trial.append([])
    #     else:
    #         temp = licks[licks_inds[0]:licks_inds[-1]+1]
    #         licks_per_trial.append(temp)
    
    return licks_per_trial


def get_inds_per_trial_type(trial_types, outcomes):
    trial_types = np.array(trial_types)
    go_trial_modalities = np.unique(trial_types[outcomes == 'H'])
    nogo_inds = np.array([i for i, v in enumerate(trial_types) if v not in go_trial_modalities])
    go_inds = np.array([i for i, v in enumerate(trial_types) if v in go_trial_modalities])
    nogo_outcomes_categories = np.array(list(set([outcomes[i] for i in nogo_inds])))
    nogo_outcomes_categories = np.sort(nogo_outcomes_categories)
    if len(nogo_inds)>0:
        nogo_outcomes = outcomes[nogo_inds]
    else:
        nogo_outcomes = np.array([])
    go_outcomes = outcomes[go_inds]
    temp = list()
    for idx in range(len(nogo_outcomes_categories)):
        temp.append([nogo_inds[i] for i, v in enumerate(nogo_outcomes) if v == nogo_outcomes_categories[idx]])


    go_outcomes_categories = np.array(list(set([outcomes[i] for i in go_inds])))
    go_outcomes_categories = np.sort(go_outcomes_categories)
    if len(go_outcomes_categories) == 3:
        go_outcomes_categories = go_outcomes_categories[[2,0,1]]
    elif 'M' in outcomes or 'H' in outcomes:
        go_cat_temp = np.array(['M', 'EL', 'H'])
        if not 'H' in go_outcomes_categories:
            go_cat_temp = go_cat_temp[go_cat_temp != 'H']
        if not 'EL' in go_outcomes_categories:
            go_cat_temp = go_cat_temp[go_cat_temp != 'EL']
        if not 'M' in go_outcomes_categories:
            go_cat_temp = go_cat_temp[go_cat_temp != 'M']
        go_outcomes_categories = go_cat_temp
    temp2 = list()
    for idx in range(len(go_outcomes_categories)):
        temp2.append([go_inds[i] for i, v in enumerate(go_outcomes) if v == go_outcomes_categories[idx]])

    return temp, temp2, nogo_outcomes_categories, go_outcomes_categories


def get_correct_color_category(category):
    if category == 'H':
        return 'limegreen'
    elif category == 'M':
        return 'crimson'
    elif category == 'EL':
        return 'gold'
    elif category == 'CR':
        return 'forestgreen'
    elif category == 'FA':
        return 'palevioletred'
    elif category == 'AR':
        return 'darkolivegreen'
    elif category == 'NOT':
        return 'steelblue'


def get_trial_time_diffs(trials, outcomes, IMAGING_RIG = True):
    inds_corr_reject = [i for i, v in enumerate(outcomes) if v == 'CR']
    inds_miss = [i for i,v in enumerate(outcomes) if v == 'M']
    resp_win = list() # length of the response window
    no_resp = list() # no response time window
    iti = list()
    pre_stim = list()
    if len(inds_corr_reject):
        for idx in range(len(inds_corr_reject)):
            resp_win.append(trials[inds_corr_reject[idx]]['trial_end'] - trials[inds_corr_reject[idx]]['sense_resp'])
            if IMAGING_RIG:
                no_resp.append(trials[inds_corr_reject[idx]]['sense_resp'] - trials[inds_corr_reject[idx]]['photoindicator'])
            else:
                no_resp.append(trials[inds_corr_reject[idx]]['sense_resp'] - trials[inds_corr_reject[idx]]['sending_stim'])
    elif len(inds_miss):
        for idx in range(len(inds_miss)):
            resp_win.append(trials[inds_miss[idx]]['trial_end'] - trials[inds_miss[idx]]['sense_resp'])
            if IMAGING_RIG:
                no_resp.append(trials[inds_miss[idx]]['sense_resp'] - trials[inds_miss[idx]]['photoindicator'])
            else:
                no_resp.append(trials[inds_miss[idx]]['sense_resp'] - trials[inds_miss[idx]]['sending_stim'])
    else:
        sys.exit('Cannot calculate delay and response windows')


    # if 'AR' in outcomes:
    #     for idx in range(len(trials)):
    #         # resp_win.append(trials[idx]['trial_end'] - trials[idx]['sense_resp'])
    #         no_resp.append(trials[idx]['sense_resp'] - trials[idx]['photoindicator'])
    # elif len(inds_corr_reject) >0:
    #     for idx in range(len(inds_corr_reject)):
    #         resp_win.append(trials[inds_corr_reject[idx]]['trial_end'] - trials[inds_corr_reject[idx]]['sense_resp'])
    #         no_resp.append(trials[inds_corr_reject[idx]]['sense_resp'] - trials[inds_corr_reject[idx]]['photoindicator'])
    # else:
    #     sys.exit('Look manually! Response windows cannot be calculated under current assumptions.')  
    resp_win = round(np.mean(resp_win))
    no_resp = round(np.mean(no_resp))

    for idx in range(1, len(trials)):
        try:
            iti.append(trials[idx]['pre_stim'] - trials[idx]['trial_setup'])
        except:
            pass
        if IMAGING_RIG:
            try:
                pre_stim.append(trials[idx]['photoindicator'] - trials[idx]['pre_stim'])
            except:
                pass
        else:
            pre_stim.append(trials[idx]['sending_stim'] - trials[idx]['pre_stim'])
    iti = round(np.mean(iti))
    pre_stim = round(np.mean(pre_stim))

    return iti, pre_stim, no_resp, resp_win


def get_licks_df(outcomes, trial_types, licks_per_trial, trials):
    N_TRIALS = len(trials)
    none_ind_by_cat, visual_ind_by_cat, non_categories, visual_categoris = get_inds_per_trial_type(trial_types, outcomes)
    
    max_x = 0
    count = 0
    non_df = pd.DataFrame()    
    # plot non-visual trials'licks
    for non_ic in range(len(none_ind_by_cat)):
        licks = np.array([])
        for idx in range(len(none_ind_by_cat[non_ic])):
            x = licks_per_trial[none_ind_by_cat[non_ic][idx]] - trials[none_ind_by_cat[non_ic][idx]]['photoindicator']
            x = np.array(x) # just to be fucking sure
            licks = np.hstack((licks, x))
            if len(x) != 0 and np.max(x) > max_x:
                max_x = np.max(x)
            count = count + 1
        non_df = pd.concat([non_df, pd.DataFrame({non_categories[non_ic]: pd.Series(licks)})], axis=1)
    non_df.columns = pd.MultiIndex.from_product([['non_visual'], non_categories])
    
    # plot visual trials' licks
    vis_df = pd.DataFrame()
    for vis_ic in range(len(visual_ind_by_cat)):
        licks = np.array([])
        for idx in range(len(visual_ind_by_cat[vis_ic])):
            if outcomes[visual_ind_by_cat[vis_ic][idx]] == 'H' and visual_ind_by_cat[vis_ic][idx] != N_TRIALS-1:
                ti = visual_ind_by_cat[vis_ic][idx]
                x1 = licks_per_trial[ti] - trials[ti]['photoindicator']
                x2 = licks_per_trial[ti+1]- trials[ti]['photoindicator']
                x2 = [x2[i] for i, v in enumerate(x2) if v<=max_x]
                licks = np.hstack((licks, x1, x2))
            else: 
                x = licks_per_trial[visual_ind_by_cat[vis_ic][idx]] - trials[visual_ind_by_cat[vis_ic][idx]]['photoindicator']
                licks = np.hstack((licks, x))
            if len(x) != 0 and np.max(x) > max_x:
                max_x = np.max(x)
            count = count + 1
        vis_df = pd.concat([vis_df, pd.DataFrame({visual_categoris[vis_ic]: pd.Series(licks)})], axis=1)
       
    vis_df.columns = pd.MultiIndex.from_product([['visual'], visual_categoris])
    lick_df = pd.concat([vis_df, non_df], axis = 1)

    # colors for another plot
    # if len(non_categories) == 3:
    #     none_colors = ['forestgreen', 'gold', 'palevioletred']
    #     visual_colors = ['crimson', 'gold', 'limegreen']
    # else: 
    #     none_colors = ['forestgreen', 'palevioletred']
    #     visual_colors = ['crimson', 'limegreen']
    
    return lick_df

def get_behavior(stimrig_path):
    os.chdir(stimrig_path) # enter this folder so that you can actually open files from there
    # get all files in the directory
    files = [f for f in os.listdir(stimrig_path) if os.path.isfile(os.path.join(stimrig_path, f))]
    # get a list of only stimlog files
    stimlog_file = list(filter(re.compile(".*stimlog").match, files))
    # get equivalent list of riglog files
    riglog_file = list(filter(re.compile(".*riglog").match, files))
    protocol_file = list(filter(re.compile(".*prot").match, files))
    # read stimlog file
    with open(stimlog_file[0], 'r') as f:
            lines = f.readlines()
            
    trials_info = list(filter(re.compile(r"# id").match, lines))
    trials_states = list(filter(re.compile(r"2 ").match, lines))
    trial_types = list(filter(re.compile(r"3 ").match, lines))

    N_TRIALS = len(trials_info)
    trial_types = get_trial_types(trial_types, N_TRIALS)

    with open(riglog_file[0], 'r') as f:
        lines_riglog = f.readlines()

    with open(protocol_file[0], 'r') as f:
        lines_protocol = f.readlines()
    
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
    protocol_variables = [learnCR, punishEarlyLicks, repeatIncorrect]
    taskType = [text for text in lines_protocol if 'taskType' in text][0].split('\n')[0].split('=')[-1].strip(' "')
    outcomes = get_trials_outcome(trials_info) # in human language
    state, timestamp = get_state_timestamp(trials_states)
    tdiff, photoindicator_time_stim, trials = get_tdiff(lines_riglog, lines, outcomes, state, timestamp, N_TRIALS)
    # dictionary of state:timestamp per trial
    trials = synch_riglog_stimlog(trials, tdiff, N_TRIALS)
    for trial_i in range(len(trials)):
        if 'photoindicator' not in trials[trial_i]:
            print('Missing photoindicator data for trial {}'.format(trial_i))
    licks = get_licks(lines_riglog)
    return N_TRIALS, trial_types, outcomes, trials, licks, protocol_variables, taskType, lines_riglog

def evaluate_behavior(outcomes, hist, inactive_window_size):
    try:
        inds_active, inds_inactive = get_active_inactive_inds(outcomes, hist, inactive_window_size)
        d_prime_cens, outcomes_cens = d_prime_session_cens(outcomes, inds_inactive)
        outcomes_cens = np.array(outcomes_cens)
    except:
        print('Could not obtain engaged period, setting metrics empty')
        inds_active = np.array([])
        ind_inactive = np.array([])
        d_prime_cens = np.NaN
        outcomes_cens = np.array([])
    return inds_active, inds_inactive, d_prime_cens, outcomes_cens