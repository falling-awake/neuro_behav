from functions import *
import os
from pickle import TRUE
import re
# from this import d
import tkinter
import numpy as np
import matplotlib.pyplot as plt
import tkinter 
import scipy   
from tkinter import filedialog
from pathlib import Path
from scipy import stats 
from scipy.stats import norm  
import math


def yyplot_hit_d(ax, outcomes, window_size):
    # cutoff is for local d prime values, for visualization purposes
    N_TRIALS = len(outcomes)
    outcomes = np.array(outcomes)
    x = np.arange(window_size, N_TRIALS)
    hit_rate, cr_rate, el_rate = local_performance_over_trial(outcomes, window_size)
    hit_percent = [element*100 for element in hit_rate]
    cr_percent = [element*100 for element in cr_rate]
    fa_rate = np.subtract(np.ones(len(cr_rate)), cr_rate)
    fa_percent = [element*100 for element in fa_rate]
    el_percent = [element*100 for element in el_rate]  

    line1 = ax.plot(x, hit_percent, color = 'b', linewidth = 3)
    line2 = ax.plot(x, cr_percent, color = 'darkorange', linewidth = 3)
    if 'EL' in outcomes:
        line3 = ax.plot(x, el_percent, color = 'g', linewidth = 3)
    ax.set_ylabel('Performance rates (%)', fontsize = 24)
    ax.yaxis.set_tick_params(labelsize = 18)

    ax.set_title('Performance curves', fontsize = 24)
    ax.set_xlabel('Trial number', fontsize = 24)
    ax.xaxis.set_tick_params(labelsize = 20)
    
    ax2 = ax.twinx()
    Z = norm.ppf
    d = np.array([])
    for i in range(len(hit_rate)):
        if hit_rate[i] == 0:
            hit_rate[i] = 0.001
        if hit_rate[i] == 1:
            hit_rate[i] = 0.999
        if fa_rate[i] == 0:
            fa_rate[i] = 0.001
        if fa_rate[i] == 1:
            fa_rate[i] = 0.999
        d_loc = Z(hit_rate[i]) - Z(fa_rate[i])
        d = np.hstack((d, d_loc))
    line4 = ax2.plot(x,d, color = 'purple', linewidth = 3)
    ax2.set_ylabel('D prime', color='darkmagenta', fontsize = 24)
    ax2.yaxis.set_tick_params(labelsize = 20)
    ax2.tick_params(axis='y', color='darkmagenta', labelcolor='darkmagenta')
    ax2.spines['right'].set_color('darkmagenta')    
    if 'EL' in outcomes:
        ax2.legend(line1 + line2 + line3 + line4, ['H','CR', 'EL', 'D prime'], prop={'size': 18}, bbox_to_anchor = (1.1, 1.3), ncol = 2, frameon = False)
    else:
        ax2.legend(line1 + line2 + line4, ['H','CR', 'D prime'], prop={'size': 18}, bbox_to_anchor = (1.1, 1.3), ncol = 2, frameon = False)


    # last = outcomes[len(outcomes)-30:len(outcomes)]
    # last = np.array(last)
    # # texclude = yyplot_hit_d(x, hit_rate, fa_rate, 0.5)
    # # exclude last 30 sessions from calculation of d prime
    # if np.sum(last == 'M') + np.sum(last == 'CR') == 30:
    #     outcomes = outcomes[0:len(outcomes)-30]
    #     N_TRIALS_active = len(outcomes)
    # else:
    #     N_TRIALS_active = len(outcomes)
    return ax2

    #plt.show()


def plot_lick_histogram_over_trials(ax, licks, trials, sep):
    hist_iti, hist_prestim, hist_el, hist_rest = get_lick_hist_per_trial(licks, trials)
    hist = hist_iti + hist_prestim + hist_el + hist_rest
    if sep:
        ax.bar(np.arange(1, len(trials)*2+1), np.repeat(hist_iti,2), color ='violet', label = 'ITI', width = 2)
        ax.bar(np.arange(1, len(trials)*2+1), np.repeat(hist_prestim,2), bottom = np.repeat(hist_iti,2), color = 'darkorange', label = 'pre_stim', width = 2)
        ax.bar(np.arange(1, len(trials)*2+1), np.repeat(hist_el,2), bottom = np.repeat(hist_iti,2)+np.repeat(hist_prestim,2), color = 'g', label = 'EL', width = 2)
        ax.bar(np.arange(1, len(trials)*2+1), np.repeat(hist_rest,2), bottom = np.repeat(hist_iti,2)+np.repeat(hist_prestim,2)+np.repeat(hist_el,2), color = 'cornflowerblue', label = 'rest', width = 2)
    else:    
        # hist, _= np.histogram(licks, bins)
        ax.bar(np.arange(1, len(trials)*2+1), np.repeat(hist,2), width = 2)
    ax.set_title('Lick histogram over trials', fontsize = 24)
    ax.set_ylabel('number of licks', fontsize = 24)
    return hist


def plot_lick_histogram_over_trials_annotated(ax, licks, trials, outcomes, trial_types, window_size=20, IMAGING_RIG = True):
    trial_types = np.array(trial_types)
    hist_iti, hist_prestim, hist_el, hist_rest = get_lick_hist_per_trial(licks, trials, IMAGING_RIG)
    hist = hist_iti + hist_prestim + hist_el + hist_rest
    inds_active, ind_inactive = get_active_inactive_inds(outcomes, hist, window_size)
    ymax = np.max(hist) + 0.05*np.max(hist)
    # last_v = np.max([i for i,v in enumerate(trial_types) if v == 'visual' or v == 'visual_and_somatosensory'])
    # for i in range(last_v-1):
    #     if trial_types[i] == 'visual' or 'visual_and_somatosensory':
    #         rect = plt.Rectangle((i*2, 0), 2, ymax, color = 'papayawhip', alpha = 0.8)
    #         ax.add_artist(rect)
    # rect = plt.Rectangle((last_v*2, 0), 2, ymax, color = 'papayawhip', alpha = 0.8, label = 'go trial')
    # ax.add_artist(rect)
    if len(hist) < len(trials):
        trials = trials[0:len(hist)-len(trials):]
    ax.bar(np.arange(1, len(trials)*2+1), np.repeat(hist_iti,2), color ='violet', label = 'ITI', width=1)
    ax.bar(np.arange(1, len(trials)*2+1), np.repeat(hist_prestim,2) + np.repeat(hist_el, 2) + np.repeat(hist_rest, 2), bottom = np.repeat(hist_iti, 2), color = 'darkorange', label = 'trial', width=1)
    
    if len(ind_inactive) !=0:
        if np.sum(np.array(np.hstack((1, np.diff(ind_inactive))))) == len(ind_inactive):
            rect = plt.Rectangle((ind_inactive[0]*2, 0), len(ind_inactive)*2, ymax, edgecolor = 'k', facecolor = 'none', label = 'disengaged', lw = 2)
            ax.add_artist(rect)
        else:
            td = np.array(np.hstack((1, np.diff(ind_inactive))))
            break_ind = [i for i in range(len(td)) if td[i]!=1]
            rect = plt.Rectangle((ind_inactive[0]*2, 0), len(ind_inactive[0:break_ind[0]])*2, ymax, edgecolor = 'k', facecolor = 'none', label = 'disengaged', lw = 2)
            ax.add_artist(rect)
            if len(break_ind) == 1:
                patch = ind_inactive[break_ind[0]:]
                rect = plt.Rectangle((patch[0]*2, 0), len(patch)*2, ymax, edgecolor = 'k', facecolor = 'none', lw = 2)
                ax.add_artist(rect)
            else:
                for i in range(1, len(break_ind)):
                    patch = ind_inactive[break_ind[i-1]:break_ind[i]]
                    rect = plt.Rectangle((patch[0]*2, 0), len(patch)*2, ymax, edgecolor = 'k', facecolor = 'none', lw=2)
                    ax.add_artist(rect)
                patch = ind_inactive[break_ind[-1]:]
                rect = plt.Rectangle((patch[0]*2, 0), len(patch)*2, ymax, edgecolor = 'k', facecolor = 'none', lw = 2)
                ax.add_artist(rect)
    ax.set_title('Lick histogram over trials', fontsize = 24)

def plot_local_performance(ax, outcomes, window_size, N_TRIALS):
    '''
    plots local performance rate
    '''
    outcomes = np.array(outcomes)
    hit_rate, cr_rate, el_rate = local_performance_over_trial(outcomes, window_size)
    x = np.arange(window_size, N_TRIALS)
    hit_percent = [element*100 for element in hit_rate]
    miss_rate = np.subtract(np.ones(len(hit_rate)), hit_rate)
    miss_percent = [element*100 for element in miss_rate]
    cr_percent = [element*100 for element in cr_rate]
    fa_rate = np.subtract(np.ones(len(cr_rate)), cr_rate)
    fa_percent = [element*100 for element in fa_rate]  
    el_percent = [element*100 for element in el_rate] 
    last = outcomes[len(outcomes)-30:len(outcomes)]
    last = np.array(last)
    # texclude = yyplot_hit_d(x, hit_rate, fa_rate, 0.5)
    # exclude last 30 sessions from calculation of d prime
    if np.sum(last == 'M') + np.sum(last == 'CR') == 30:
        outcomes = outcomes[0:len(outcomes)-30]
        N_TRIALS_active = len(outcomes)
    else:
        N_TRIALS_active = len(outcomes)
    # we can keep only inds_survived for the calculation of d_prime      
    
    if len(x) != len(hit_rate):
        print('Something went wrong in the definition of the x-axis')
        return

    ax.plot(x, hit_percent, linewidth = 3, label = 'H')
   # plt.plot(x, miss_percent, linewidth = 2, label = 'Miss rate')
    ax.plot(x, cr_percent, linewidth = 3, label = 'CR')
  #  plt.plot(x, fa_percent, linewidth = 2, label = 'False alarm')
    if 'EL' in outcomes:
        ax.plot(x, el_percent, linewidth = 3, label = 'EL')
   # plt.plot(x, d_prime, linewidth = 2, label = 'D prime')

    ax.set_ylabel('Local performance rate (%)', fontsize = 16)
    ax.set_xlabel('Trial number', fontsize = 20)
    ax.xaxis.set_tick_params(labelsize = 18)
    ax.yaxis.set_tick_params(labelsize = 18)
    # d_prime_info = 'D = ' + str( round(d_prime, 3))
    ax.set_title('Performance curves, window size = ' +str(window_size), fontsize = 24)
    ax.legend(prop={'size': 18}, loc = 'best')
    return N_TRIALS_active


def session_info(ax, outcomes, hist, visual_count, non_count, protocol_variables):
    # d_prime = d_prime_session(outcomes,len(outcomes))
    inds_active, ind_inactive = get_active_inactive_inds(outcomes, hist, 20)
    d_prime, _ = d_prime_session_cens(outcomes, ind_inactive)
    info_trial_count = ', #Visual trials: ' + str(visual_count) + ', #Non-visual trials: ' + str(non_count)
    outcomes = np.array(outcomes)
    outcomes = outcomes[inds_active]
    n_hit = np.sum(outcomes == 'H')/(np.sum(outcomes == 'M') + np.sum(outcomes == 'H'))
    n_cr = np.sum(outcomes == 'CR')/(np.sum(outcomes == 'CR') + np.sum(outcomes == 'FA'))
    percent_correct = (np.sum(outcomes == 'H') + np.sum(outcomes == 'CR'))/len(outcomes)
    ax.set_xlabel('_') . set_visible(False)
    ax.set_ylabel('_') . set_visible(False)
    plt.axis('off') 
    #ax2.plot(x, hit_percent, linewidth = 2, label = 'Hit rate')
    # ax.text(-0.15,0.8-0.3, 'Hit = ' 
    #     + str(round(n_hit*100,2)) + '%, CR = '  
    #     + str(round(n_cr*100,2)) + '%, ' + ', '.join(protocol_variables), fontsize = 23)  
    ax.text(-0.15,0.8-0.3, 'Hit = ' 
        + str(round(n_hit*100,2)) + '%, CR = '  
        + str(round(n_cr*100,2)) + '%, correct = ' + str(round(percent_correct*100,2)) +'%', fontsize = 23)  
    ax.text(-0.15,0.6-0.3, ' #hits = ' + str(np.sum(outcomes == 'H'))  
        + ', D prime= ' + str( round(d_prime, 3)) +  info_trial_count, fontsize = 23)

def plot_licks_sorted(ax, outcomes, trial_types, licks_per_trial, trials, IMAGING_RIG = True):
    N_TRIALS = len(trials)
    iti, pre_stim, no_resp, resp_win = get_trial_time_diffs(trials, outcomes, IMAGING_RIG)
    nogo_ind_by_cat, go_ind_by_cat, nogo_categories, go_categoris = get_inds_per_trial_type(trial_types, outcomes)
    nogo_categories = np.array(nogo_categories)
    go_categoris = np.array(go_categoris)
    
    group_count_nogo = [len(nogo_ind_by_cat[i]) for i in range(len(nogo_categories))]
    group_count_go = [len(go_ind_by_cat[i]) for i in range(len(go_categoris))]
    max_x = 0
    count = 0
    non_df = pd.DataFrame()
    vline = ax.vlines(x=0 + no_resp, ymin=0, ymax=N_TRIALS, colors='green', ls='--', lw=5, label = 'Response cue')
    stim_line = ax.vlines(x = 0, ymin = 0, ymax = N_TRIALS, colors = 'k', ls = '-', lw = 6, label = 'Stimulus onset')
    # plot non-visual trials'licks
    for non_ic in range(len(nogo_ind_by_cat)):
        licks = np.array([])
        for idx in range(len(nogo_ind_by_cat[non_ic])):
            if IMAGING_RIG:
                try:
                    x = licks_per_trial[nogo_ind_by_cat[non_ic][idx]] - trials[nogo_ind_by_cat[non_ic][idx]]['photoindicator']
                except:
                    x = licks_per_trial[nogo_ind_by_cat[non_ic][idx]] - trials[nogo_ind_by_cat[non_ic][idx]]['sending_stim']
            else:
                x = licks_per_trial[nogo_ind_by_cat[non_ic][idx]] - trials[nogo_ind_by_cat[non_ic][idx]]['sending_stim']
            x = np.array(x) # just to be fucking sure
            y = [count for i in range(len(licks_per_trial[nogo_ind_by_cat[non_ic][idx]]))]
            ax.plot(x, y, 'bo', markersize = 3)
            licks = np.hstack((licks, x))
            if 'punishment' in trials[nogo_ind_by_cat[non_ic][idx]]:
                if IMAGING_RIG:
                    punishment = trials[nogo_ind_by_cat[non_ic][idx]]['punishment'] - trials[nogo_ind_by_cat[non_ic][idx]]['photoindicator']
                else:
                    punishment = trials[nogo_ind_by_cat[non_ic][idx]]['punishment'] - trials[nogo_ind_by_cat[non_ic][idx]]['sending_stim']
                pun, = ax.plot(punishment, count, 'ro', markersize = 3, label = 'punishment')
            if len(x) != 0 and np.max(x) > max_x:
                max_x = np.max(x)
            count = count + 1
        non_df = pd.concat([non_df, pd.DataFrame({nogo_categories[non_ic]: pd.Series(licks)})], axis=1)
    non_df.columns = pd.MultiIndex.from_product([['nogo'], nogo_categories])
    
    # plot visual trials' licks
    vis_df = pd.DataFrame()
    for vis_ic in range(len(go_ind_by_cat)):
        licks = np.array([])
        for idx in range(len(go_ind_by_cat[vis_ic])):
            # if outcomes[visual_ind_by_cat[vis_ic][idx]] == 'H' and visual_ind_by_cat[vis_ic][idx] != N_TRIALS-1:
            #     ti = visual_ind_by_cat[vis_ic][idx]
            #     x1 = licks_per_trial[ti] - trials[ti]['photoindicator']
            #     x2 = licks_per_trial[ti+1]- trials[ti]['photoindicator']
            #     x2 = [x2[i] for i, v in enumerate(x2) if v<=max_x]
            #     y1 = [count for i in range(len(x1))]
            #     y2 = [count for i in range(len(x2))]
            #     ax.plot(x1,y1, 'bo', markersize = 3)
            #     licks = np.hstack((licks, x1, x2))
            #     if outcomes[ti+1] == 'CR':
            #         ax.plot(x2,y2, 'o', color = 'forestgreen', markersize = 3)
            #     elif outcomes[ti+1] == 'EL':
            #         ax.plot(x2,y2, 'o', color = 'gold', markersize = 3)
            #     else:
            #         ax.plot(x2,y2, 'o', color = 'b', markersize = 3)
            # else:
            if IMAGING_RIG:
                try: 
                    x = licks_per_trial[go_ind_by_cat[vis_ic][idx]] - trials[go_ind_by_cat[vis_ic][idx]]['photoindicator']
                except:
                    x = licks_per_trial[go_ind_by_cat[vis_ic][idx]] - trials[go_ind_by_cat[vis_ic][idx]]['sending_stim']
            else:
                x = licks_per_trial[go_ind_by_cat[vis_ic][idx]] - trials[go_ind_by_cat[vis_ic][idx]]['sending_stim']
            y = [count for i in range(len(licks_per_trial[go_ind_by_cat[vis_ic][idx]]))]
            ax.plot(x, y, 'bo', markersize = 3)
            licks = np.hstack((licks, x))
            if len(x) != 0 and np.max(x) > max_x:
                max_x = np.max(x)
            if 'punishment' in trials[go_ind_by_cat[vis_ic][idx]]:
                if IMAGING_RIG:
                    punishment = trials[go_ind_by_cat[vis_ic][idx]]['punishment'] - trials[go_ind_by_cat[vis_ic][idx]]['photoindicator']
                else:
                    punishment = trials[go_ind_by_cat[vis_ic][idx]]['punishment'] - trials[go_ind_by_cat[vis_ic][idx]]['sending_stim']
                pun, = ax.plot(punishment, count, 'ro', markersize = 3, label = 'punishment')
            count = count + 1
        vis_df = pd.concat([vis_df, pd.DataFrame({go_categoris[vis_ic]: pd.Series(licks)})], axis=1)
       
    vis_df.columns = pd.MultiIndex.from_product([['go'], go_categoris])
    lick_df = pd.concat([vis_df, non_df], axis = 1)

    ax.set_xticks([0 - pre_stim, 0, 0 + no_resp, 0 + no_resp + resp_win, round(max_x)])
    ax.xaxis.set_tick_params(labelsize = 20)
    ax.set_xlabel('Time (s)', fontsize = 24)
    ax.xaxis.set_label_coords(.85, -.05)
    # ax[0].xaxis.set_tick_params(labelsize=20)
    # ax.tick_params(labelbottom = False, width = 5, axis = 'both')
    ax.tick_params(width = 5, axis = 'both')
    if 'EL' in nogo_categories or 'EL' in go_categoris:
        rect = plt.Rectangle((0, 0), no_resp, N_TRIALS, color = 'khaki', label = 'early lick window')
        ax.add_artist(rect)
    ax.hlines(y=np.sum(group_count_nogo), xmin= 0 - pre_stim, xmax= round(max_x), linewidth=5, color='k')

    # lines and legend

    if 'EL' in nogo_categories or 'EL' in go_categoris:
        lines = [pun, vline, rect]
    elif any('punishment' in trial for trial in trials):
        lines = [pun, vline]
    else:
        lines = vline
    
    try:
        legend = ax.legend(lines, [line.get_label() for line in lines], loc = 'best', prop = {'size':18})
    except: 
        legend = ax.legend(loc = 'best', prop = {'size':18})

    legend.legendHandles[0].set_markersize(10)

    # annotations
    max_xlim = ax.get_xlim()[-1]
    x_lim = ax.get_xlim()
    yticks = [i for i in range(0, N_TRIALS+1, 100)]
    if N_TRIALS not in yticks:
        yticks.append(N_TRIALS)
    ax.set_yticks(yticks)
    ax.yaxis.set_tick_params(labelsize = 20)
    # annotation
    text_units = np.sum(np.abs(np.array(x_lim)))*0.16
    arrow_units = np.sum(np.abs(np.array(x_lim)))*0.12
    if np.sum(group_count_nogo):
        ax.annotate('Nogo = ' + str(np.sum(group_count_nogo)), xy=(0 - pre_stim - text_units, 0),xytext=(0 - pre_stim - text_units, 0), annotation_clip=False, fontsize = 25, rotation = 90)
        ax.annotate('', xy=(0 - pre_stim - arrow_units, 0),xytext=(0 - pre_stim - arrow_units, np.sum(group_count_nogo)), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 5), annotation_clip=False)
        ax.annotate('', xy=(0 - pre_stim - arrow_units, np.sum(group_count_nogo)),xytext=(0 - pre_stim - arrow_units, np.sum(group_count_nogo) + np.sum(group_count_go)), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 5), annotation_clip=False)
        ax.annotate('Go = '+ str(np.sum(group_count_go)), xy=(0 - pre_stim - text_units, 0),xytext=(0 - pre_stim - text_units, np.sum(group_count_nogo) +np.sum(group_count_go)/3), annotation_clip=False, fontsize = 25, rotation = 90)
    else:
        ax.annotate('', xy=(0 - pre_stim - abs(x_lim[0])*0.5, 0),xytext=(0 - pre_stim - abs(x_lim[0])*0.5, np.sum(group_count_nogo)), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 5), annotation_clip=False)
        ax.annotate('', xy=(0 - pre_stim - abs(x_lim[0])*0.5, np.sum(group_count_nogo)),xytext=(0 - pre_stim - abs(x_lim[0])*0.5, np.sum(group_count_nogo) + np.sum(group_count_go)), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 5), annotation_clip=False)
        ax.annotate('Go = '+ str(np.sum(group_count_go)), xy=(0 - pre_stim - abs(x_lim[0])*0.75, 0),xytext=(0 - pre_stim - abs(x_lim[0])*0.75, np.sum(group_count_nogo) +np.sum(group_count_go)/3), annotation_clip=False, fontsize = 25, rotation = 90)

    # if len(non_categories) == 3:
    #     none_colors = ['forestgreen', 'gold', 'palevioletred']
    #     visual_colors = ['crimson', 'gold', 'limegreen']
    # else: 
    #     none_colors = ['forestgreen', 'palevioletred']
    #     visual_colors = ['crimson', 'limegreen']
    for idx in range(len(nogo_categories)):
        if idx == 0:
            col = get_correct_color_category(nogo_categories[idx])
            ax.annotate('', xy=(max_xlim + max_xlim*0.03, 0),xytext=(max_xlim + max_xlim*0.03, group_count_nogo[0]), arrowprops=dict(arrowstyle='-',color = col, lw = 10), annotation_clip=False)
            text = nogo_categories[0]
            ax.annotate(text, xy=(max_xlim + max_xlim*0.05, 0),xytext=(max_xlim + max_xlim*0.05, group_count_nogo[0]/4), annotation_clip=False, fontsize = 25)
        else:
            col = get_correct_color_category(nogo_categories[idx])
            text = nogo_categories[idx]
            ax.annotate('', xy=(max_xlim + max_xlim*0.03, np.cumsum(group_count_nogo[0:idx])[-1]),xytext=(max_xlim + max_xlim*0.03, np.cumsum(group_count_nogo[0:idx+1])[-1]), arrowprops=dict(arrowstyle='-',color=col, lw = 10), annotation_clip=False)
            if group_count_nogo[idx]/N_TRIALS < 0.05 and idx ==1:
                ax.annotate(text, xy=(max_xlim + max_xlim*0.05, np.cumsum(group_count_nogo[0:idx])[-1]),xytext=(max_xlim + max_xlim*0.05, np.cumsum(group_count_nogo[0:idx])[-1] - np.cumsum(group_count_nogo[0:idx])[-1]/6), annotation_clip=False, fontsize = 25)
            else:
                ax.annotate(text, xy=(max_xlim + max_xlim*0.05, np.cumsum(group_count_nogo[0:idx])[-1]),xytext=(max_xlim + max_xlim*0.05, np.cumsum(group_count_nogo[0:idx])[-1] +group_count_nogo[idx]/4), annotation_clip=False, fontsize = 25)
    for idx in range(len(go_categoris)):
        if len(go_categoris) == 3:
            if idx == 0:
                col = get_correct_color_category(go_categoris[idx])
                ax.annotate('', xy=(max_xlim + max_xlim*0.03, np.sum(group_count_nogo)),xytext=(max_xlim + max_xlim*0.03, np.sum(group_count_nogo) + group_count_go[0]), arrowprops=dict(arrowstyle='-',color=col, lw = 10), annotation_clip=False)
                text = go_categoris[0]
                ax.annotate(text, xy=(max_xlim + max_xlim*0.05, np.sum(group_count_nogo)),xytext=(max_xlim + max_xlim*0.05, np.sum(group_count_nogo) + group_count_go[0]/4), annotation_clip=False, fontsize = 25)
            elif idx == 2:
                col = get_correct_color_category(go_categoris[idx])
                ax.annotate('', xy=(max_xlim + max_xlim*0.03,np.sum(group_count_nogo) + np.cumsum(group_count_go[0:idx])[-1]),xytext=(max_xlim + max_xlim*0.03, np.sum(group_count_nogo) + np.cumsum(group_count_go[0:idx+1])[-1]), arrowprops=dict(arrowstyle='-',color=col, lw = 10), annotation_clip=False)
                text = go_categoris[idx]
                ax.annotate(text, xy=(max_xlim + max_xlim*0.05,np.sum(group_count_nogo) + np.cumsum(group_count_go[0:idx])[-1]),xytext=(max_xlim + max_xlim*0.05, np.sum(group_count_nogo) + np.sum(group_count_go) - group_count_go[idx]/4), annotation_clip=False, fontsize = 25)
            else:
                col = get_correct_color_category(go_categoris[idx])
                ax.annotate('', xy=(max_xlim + max_xlim*0.03,np.sum(group_count_nogo) + np.cumsum(group_count_go[0:idx])[-1]),xytext=(max_xlim + max_xlim*0.03, np.sum(group_count_nogo) + np.cumsum(group_count_go[0:idx+1])[-1]), arrowprops=dict(arrowstyle='-',color=col, lw = 10), annotation_clip=False)
                text = go_categoris[idx]
                if group_count_go[idx] < 0.05:
                    ax.annotate(text, xy=(max_xlim + max_xlim*0.05,np.sum(group_count_nogo) + np.cumsum(group_count_go[0:idx])[-1]),xytext=(max_xlim + max_xlim*0.05, np.sum(group_count_nogo) + np.cumsum(group_count_go[0:idx])[-1]+group_count_go[idx]/4), annotation_clip=False, fontsize = 25)
                else:
                    ax.annotate(text, xy=(max_xlim + max_xlim*0.05,np.sum(group_count_nogo) + np.cumsum(group_count_go[0:idx])[-1]),xytext=(max_xlim + max_xlim*0.05, np.sum(group_count_nogo) + np.cumsum(group_count_go[0:idx])[-1]+group_count_go[idx]/4), annotation_clip=False, fontsize = 25)
        else:
            if idx == 0:
                col = get_correct_color_category(go_categoris[idx])
                ax.annotate('', xy=(max_xlim + max_xlim*0.03, np.sum(group_count_nogo)),xytext=(max_xlim + max_xlim*0.03, np.sum(group_count_nogo) + group_count_go[0]), arrowprops=dict(arrowstyle='-',color=col, lw = 10), annotation_clip=False)
                text = go_categoris[0]
                ax.annotate(text, xy=(max_xlim + max_xlim*0.05, np.sum(group_count_nogo)),xytext=(max_xlim + max_xlim*0.05, np.sum(group_count_nogo) + group_count_go[0]/4), annotation_clip=False, fontsize = 25)
            elif idx == 1:
                col = get_correct_color_category(go_categoris[idx])
                ax.annotate('', xy=(max_xlim + max_xlim*0.03,np.sum(group_count_nogo) + np.cumsum(group_count_go[0:idx])[-1]),xytext=(max_xlim + max_xlim*0.03, np.sum(group_count_nogo) + np.cumsum(group_count_go[0:idx+1])[-1]), arrowprops=dict(arrowstyle='-',color=col, lw = 10), annotation_clip=False)
                text = go_categoris[idx]
                ax.annotate(text, xy=(max_xlim + max_xlim*0.05,np.sum(group_count_nogo) + np.cumsum(group_count_go[0:idx])[-1]),xytext=(max_xlim + max_xlim*0.05, np.sum(group_count_nogo) + np.sum(group_count_go) - group_count_go[idx]/4), annotation_clip=False, fontsize = 25)
    return lick_df


def plot_histogram_category(ax, lick_df, category_str, categories, group_count, xticks, step, norm):
    bins = np.arange(xticks[0], xticks[-1]+step, step)
    for i in range(len(categories)):
        x = lick_df[category_str][categories[i]]
        x = x[~np.isnan(x)]
        hist, edges = np.histogram(x, bins)
        # normalization
        if norm:
            hist = hist/group_count[i]
        col = get_correct_color_category(categories[i])
        ax.bar(edges[:-1], hist, width=np.diff(edges), edgecolor=col, fill = False, align="edge", linewidth = 3, label = categories[i])

def plot_helper_licks_per_combo(ax, count, inds, outcomes, licks_per_trial, trials, IMAGING_RIG = True):
    for idx in inds:
        licks = licks_per_trial[idx]
        if idx>0:
            try:
                iti_before = np.array([v for i,v in enumerate(licks) if (v>=trials[idx]['trial_setup']) and (v<=trials[idx]['pre_stim'])])
            except:
                iti_before = np.array([])
        else:
            iti_before = np.array([])
        if len(iti_before)>0:
            y = np.array([count for i in range(len(iti_before))])
            if IMAGING_RIG:
                ax.plot(iti_before - trials[idx]['photoindicator'], y, 'o', color = 'gray', markersize = 2)
            else:
                ax.plot(iti_before - trials[idx]['sending_stim'], y, 'o', color = 'gray', markersize = 2)
        trial = np.array([v for i,v in enumerate(licks) if (v>=trials[idx]['pre_stim']) and (v<=trials[idx]['trial_end'])])
        if len(trial) > 0:
            y = np.array([count for i in range(len(trial))])
            if IMAGING_RIG:
                try:
                    ax.plot(trial - trials[idx]['photoindicator'], y, 'o', color = 'blue', markersize = 2)
                except:
                    ax.plot(trial - trials[idx]['sending_stim'], y, 'o', color = 'blue', markersize = 2)
            else:
                ax.plot(trial - trials[idx]['sending_stim'], y, 'o', color = 'blue', markersize = 2)
            if 'reward' in trials[idx].keys():
                if IMAGING_RIG:
                    try:
                        ax.plot(trials[idx]['reward'] - trials[idx]['photoindicator'], count, 'o', color = 'green', markersize = 2)
                    except:
                        ax.plot(trials[idx]['reward'] - trials[idx]['sending_stim'], count, 'o', color = 'green', markersize = 2)
                else:
                    ax.plot(trials[idx]['reward'] - trials[idx]['sending_stim'], count, 'o', color = 'green', markersize = 2)
            if 'punishment' in trials[idx].keys():
                if IMAGING_RIG:
                    ax.plot(trials[idx]['punishment'] - trials[idx]['photoindicator'], count, 'o', color = 'red', markersize = 2)
                else:
                    ax.plot(trials[idx]['punishment'] - trials[idx]['sending_stim'], count, 'o', color = 'red', markersize = 2)
        # make sure this is not the last trial
        if idx < len(trials) - 1:
            licks_next = licks_per_trial[idx+1]
            try:
                iti_next = np.array([v for i,v in enumerate(licks_next) if (v>=trials[idx+1]['trial_setup']) and (v<=trials[idx+1]['pre_stim'])])
            except:
                iti_next = np.array([])
            if len(iti_next) > 0:
                y = np.array([count for i in range(len(iti_next))])
                if IMAGING_RIG:
                    ax.plot(iti_next - trials[idx]['photoindicator'], y, 'o', color = 'gray', markersize = 2)
                else:
                    ax.plot(iti_next - trials[idx]['sending_stim'], y, 'o', color = 'gray', markersize = 2)
        count = count + 1
    return count


def plot_helper_licks_per_combo_opto(ax, count, inds, outcomes, licks_per_trial, trials, IMAGING_RIG = True):
    for idx in inds:
        licks = licks_per_trial[idx]
        if idx>0:
            try:
                iti_before = np.array([v for i,v in enumerate(licks) if (v>=trials[idx]['trial_setup']) and (v<=trials[idx]['pre_stim'])])
            except:
                iti_before = np.array([])
        else:
            iti_before = np.array([])
        if len(iti_before)>0:
            y = np.array([count for i in range(len(iti_before))])
            if idx>=2 and 'opto' in trials[idx-1].keys():
                colordot = 'orange'
            else:
                colordot = 'gray'
            if IMAGING_RIG:
                ax.plot(iti_before - trials[idx]['photoindicator'], y, 'o', color = colordot, markersize = 2)
            else:
                ax.plot(iti_before - trials[idx]['sending_stim'], y, 'o', color = colordot, markersize = 2)
        trial = np.array([v for i,v in enumerate(licks) if (v>=trials[idx]['pre_stim']) and (v<=trials[idx]['trial_end'])])
        if len(trial) > 0:
            y = np.array([count for i in range(len(trial))])
            if IMAGING_RIG:
                ax.plot(trial - trials[idx]['photoindicator'], y, 'o', color = 'blue', markersize = 2)
            else:
                ax.plot(trial - trials[idx]['sending_stim'], y, 'o', color = 'blue', markersize = 2)
            if 'reward' in trials[idx].keys():
                if IMAGING_RIG:
                    ax.plot(trials[idx]['reward'] - trials[idx]['photoindicator'], count, 'o', color = 'green', markersize = 2)
                else:
                    ax.plot(trials[idx]['reward'] - trials[idx]['sending_stim'], count, 'o', color = 'green', markersize = 2)
            if 'punishment' in trials[idx].keys():
                if IMAGING_RIG:
                    ax.plot(trials[idx]['punishment'] - trials[idx]['photoindicator'], count, 'o', color = 'red', markersize = 2)
                else:
                    ax.plot(trials[idx]['punishment'] - trials[idx]['sending_stim'], count, 'o', color = 'red', markersize = 2)
        # make sure this is not the last trial
        if idx < len(trials) - 1:
            licks_next = licks_per_trial[idx+1]
            try:
                iti_next = np.array([v for i,v in enumerate(licks_next) if (v>=trials[idx+1]['trial_setup']) and (v<=trials[idx+1]['pre_stim'])])
            except:
                iti_next = np.array([])
            if len(iti_next) > 0:
                y = np.array([count for i in range(len(iti_next))])
                if IMAGING_RIG:
                    ax.plot(iti_next - trials[idx]['photoindicator'], y, 'o', color = 'gray', markersize = 2)
                else:
                    ax.plot(iti_next - trials[idx]['sending_stim'], y, 'o', color = 'gray', markersize = 2)
        count = count + 1
    return count

def plot_licks_per_outcome_opto(outcomes, trial_types, licks_per_trial, trials, plot_title, savefig_title, IMAGING_RIG = True):
    outcomes = np.array(outcomes)
    trial_types = np.array(trial_types)
    go_trial_modalities = np.unique(trial_types[outcomes == 'H'])
    modalities = np.unique(trial_types)
    nogo_trial_modalities = np.array([v for v in modalities if v not in go_trial_modalities])
    fig, ax = plt.subplots(2,2, figsize = [16,9])
    inds_opto = np.array([i for i in range(len(trials)) if 'opto' in trials[i].keys()])
    inds_noopto = np.sort(list(set(np.arange(len(trials))) - set(inds_opto)))
    # plotting go modalities no opto
    count = 0
    inds = np.where(np.logical_and(trial_types == go_trial_modalities[0], outcomes == 'M'))[0]
    inds = np.sort(list(set(inds).intersection(inds_noopto)))
    count = plot_helper_licks_per_combo_opto(ax[0][0], count, inds, outcomes, licks_per_trial, trials, IMAGING_RIG)
    inds = np.where(np.logical_and(trial_types == go_trial_modalities[1], outcomes == 'M'))[0]
    inds = np.sort(list(set(inds).intersection(inds_noopto)))
    count = plot_helper_licks_per_combo_opto(ax[0][0], count, inds, outcomes, licks_per_trial, trials, IMAGING_RIG)
    inds = np.where(np.logical_and(trial_types == go_trial_modalities[0], outcomes == 'H'))[0]
    inds = np.sort(list(set(inds).intersection(inds_noopto)))
    count = plot_helper_licks_per_combo_opto(ax[0][0], count, inds, outcomes, licks_per_trial, trials, IMAGING_RIG)
    inds = np.where(np.logical_and(trial_types == go_trial_modalities[1], outcomes == 'H'))[0]
    inds = np.sort(list(set(inds).intersection(inds_noopto)))
    count = plot_helper_licks_per_combo_opto(ax[0][0], count, inds, -1, licks_per_trial, trials, IMAGING_RIG)
    # plotting nogo modalities
    count = 0
    inds = np.where(np.logical_and(trial_types == nogo_trial_modalities[0], outcomes == 'CR'))[0]
    inds = np.sort(list(set(inds).intersection(inds_noopto)))
    count = plot_helper_licks_per_combo_opto(ax[1][0], count, inds, outcomes, licks_per_trial, trials, IMAGING_RIG)
    inds = np.where(np.logical_and(trial_types == nogo_trial_modalities[1], outcomes == 'CR'))[0]
    inds = np.sort(list(set(inds).intersection(inds_noopto)))
    count = plot_helper_licks_per_combo_opto(ax[1][0], count, inds, outcomes, licks_per_trial, trials, IMAGING_RIG)
    inds = np.where(np.logical_and(trial_types == nogo_trial_modalities[0], outcomes == 'FA'))[0]
    inds = np.sort(list(set(inds).intersection(inds_noopto)))
    count = plot_helper_licks_per_combo_opto(ax[1][0], count, inds, outcomes, licks_per_trial, trials, IMAGING_RIG)
    inds = np.where(np.logical_and(trial_types == nogo_trial_modalities[1], outcomes == 'FA'))[0]
    inds = np.sort(list(set(inds).intersection(inds_noopto)))
    count = plot_helper_licks_per_combo_opto(ax[1][0], count, inds, outcomes, licks_per_trial, trials, IMAGING_RIG)
    ax[0][0].set_xlim(ax[1][0].get_xlim())
    ticks = np.arange(-6,np.floor(ax[0][0].get_xlim()[1])+2, 2)
    ax[0][0].set_xticks(ticks)
    ax[1][0].set_xticks(ticks)
    minor_locator = AutoMinorLocator(8)
    ax[0][0].xaxis.set_minor_locator(minor_locator)
    # ax[0][0].grid(which = 'minor', linewidth = 0.01)
    ax[1][0].xaxis.set_minor_locator(minor_locator)
    # ax[1][0].grid(which = 'minor', linewidth = 0.01)

    ax[0][0].tick_params(width = 3, length = 10, axis = 'both', which = 'major')
    ax[0][0].tick_params(width = 1, length = 5, axis = 'both', which = 'minor')
    ax[1][0].tick_params(width = 3, length = 10, axis = 'both', which = 'major')
    ax[1][0].tick_params(width = 1, length = 5, axis = 'both', which = 'minor')

    text_units = np.sum(np.abs(np.array(ax[0][0].get_xlim())))*0.15
    arrow_units = np.sum(np.abs(np.array(ax[0][0].get_xlim())))*0.11
    total = 0
    minor_ticks_ax00 = list()
    for id in range(len(go_trial_modalities)):
        inds = np.where(np.logical_and(trial_types == go_trial_modalities[id], outcomes == 'M'))[0]
        inds = np.sort(list(set(inds).intersection(inds_noopto)))
        middle = len(inds)/2
        if (total+middle)>0:
            if go_trial_modalities[id] == 'visual_and_somatosensory':
                ax[0][0].annotate('V+S', xy=(ax[0][0].get_xlim()[0] - text_units, total+middle),xytext=(ax[0][0].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
            elif go_trial_modalities[id] == 'visual':
                ax[0][0].annotate('V', xy=(ax[0][0].get_xlim()[0] - text_units, total+middle),xytext=(ax[0][0].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
            elif go_trial_modalities[id] == 'somatosensory':
                ax[0][0].annotate('S', xy=(ax[0][0].get_xlim()[0] - text_units, total+middle),xytext=(ax[0][0].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
        ax[0][0].annotate('', xy=(ax[0][0].get_xlim()[0] - arrow_units, total),xytext=(ax[0][0].get_xlim()[0] - arrow_units, total + len(inds)), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 2), annotation_clip=False)
        total = total + len(inds)
        minor_ticks_ax00.append(total)
    
    if total>0:
        col = get_correct_color_category('M')
        text = 'M'
        ax[0][0].annotate('', xy=(ax[0][0].get_xlim()[1] + ax[0][0].get_xlim()[1]*0.01, 0),xytext=(ax[0][0].get_xlim()[1] + ax[0][0].get_xlim()[1]*0.01, total), arrowprops=dict(arrowstyle='-',color=col, lw = 10), annotation_clip=False)
        ax[0][0].annotate(text, xy=(ax[0][0].get_xlim()[1] + ax[0][0].get_xlim()[1]*0.03, total/2),xytext=(ax[0][0].get_xlim()[1] + ax[0][0].get_xlim()[1]*0.03, total/2), annotation_clip=False, fontsize = 18)
   
    start_category = total
    for id in range(len(go_trial_modalities)):
        inds = np.where(np.logical_and(trial_types == go_trial_modalities[id], outcomes == 'H'))[0]
        inds = np.sort(list(set(inds).intersection(inds_noopto)))
        middle = len(inds)/2
        if total+middle>0:
            if go_trial_modalities[id] == 'visual_and_somatosensory':
                ax[0][0].annotate('V+S', xy=(ax[0][0].get_xlim()[0] - text_units, total+middle),xytext=(ax[0][0].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
            elif go_trial_modalities[id] == 'visual':
                ax[0][0].annotate('V', xy=(ax[0][0].get_xlim()[0] - text_units, total+middle),xytext=(ax[0][0].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
            elif go_trial_modalities[id] == 'somatosensory':
                ax[0][0].annotate('S', xy=(ax[0][0].get_xlim()[0] - text_units, total+middle),xytext=(ax[0][0].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
        ax[0][0].annotate('', xy=(ax[0][0].get_xlim()[0] - arrow_units, total),xytext=(ax[0][0].get_xlim()[0] - arrow_units, total + len(inds)), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 2), annotation_clip=False)
        total = total + len(inds)
        minor_ticks_ax00.append(total)
    
    if total > 0:
        col = get_correct_color_category('H')
        text = 'H'
        ax[0][0].annotate('', xy=(ax[0][0].get_xlim()[1] + ax[0][0].get_xlim()[1]*0.01, start_category),xytext=(ax[0][0].get_xlim()[1] + ax[0][0].get_xlim()[1]*0.01, total), arrowprops=dict(arrowstyle='-',color=col, lw = 10), annotation_clip=False)
        ax[0][0].annotate(text, xy=(ax[0][0].get_xlim()[1] + ax[0][0].get_xlim()[1]*0.03, start_category + (total - start_category)/2),xytext=(ax[0][0].get_xlim()[1] + ax[0][0].get_xlim()[1]*0.03, start_category + (total - start_category)/2), annotation_clip=False, fontsize = 18)

    # no-go annotation
    total = 0
    minor_ticks_ax10 = list()
    for id in range(len(nogo_trial_modalities)):
        inds = np.where(np.logical_and(trial_types == nogo_trial_modalities[id], outcomes == 'CR'))[0]
        inds = np.sort(list(set(inds).intersection(inds_noopto)))
        middle = len(inds)/2
        if total+middle>0:
            if nogo_trial_modalities[id] == 'none':
                ax[1][0].annotate('N', xy=(ax[1][0].get_xlim()[0] - text_units, total+middle),xytext=(ax[1][0].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
            elif nogo_trial_modalities[id] == 'visual':
                ax[1][0].annotate('V', xy=(ax[1][0].get_xlim()[0] - text_units, total+middle),xytext=(ax[1][0].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
            elif nogo_trial_modalities[id] == 'somatosensory':
                ax[1][0].annotate('S', xy=(ax[1][0].get_xlim()[0] - text_units, total+middle),xytext=(ax[1][0].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
        ax[1][0].annotate('', xy=(ax[1][0].get_xlim()[0] - arrow_units, total),xytext=(ax[1][0].get_xlim()[0] - arrow_units, total + len(inds)), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 2), annotation_clip=False)
        total = total + len(inds)
        minor_ticks_ax10.append(total)
    
    if total>0:
        col = get_correct_color_category('CR')
        text = 'CR'
        ax[1][0].annotate('', xy=(ax[1][0].get_xlim()[1] + ax[1][0].get_xlim()[1]*0.01, 0),xytext=(ax[1][0].get_xlim()[1] + ax[1][0].get_xlim()[1]*0.01, total), arrowprops=dict(arrowstyle='-',color=col, lw = 10), annotation_clip=False)
        ax[1][0].annotate(text, xy=(ax[1][0].get_xlim()[1] + ax[1][0].get_xlim()[1]*0.03, total/2),xytext=(ax[1][0].get_xlim()[1] + ax[1][0].get_xlim()[1]*0.03, total/2), annotation_clip=False, fontsize = 18)
   
    start_category = total
    for id in range(len(nogo_trial_modalities)):
        inds = np.where(np.logical_and(trial_types == nogo_trial_modalities[id], outcomes == 'FA'))[0]
        inds = np.sort(list(set(inds).intersection(inds_noopto)))
        middle = len(inds)/2
        if total+middle>0:
            if nogo_trial_modalities[id] == 'none':
                ax[1][0].annotate('N', xy=(ax[1][0].get_xlim()[0] - text_units, total+middle),xytext=(ax[1][0].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
            elif nogo_trial_modalities[id] == 'visual':
                ax[1][0].annotate('V', xy=(ax[1][0].get_xlim()[0] - text_units, total+middle),xytext=(ax[1][0].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
            elif nogo_trial_modalities[id] == 'somatosensory':
                ax[1][0].annotate('S', xy=(ax[1][0].get_xlim()[0] - text_units, total+middle),xytext=(ax[1][0].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
        ax[1][0].annotate('', xy=(ax[1][0].get_xlim()[0] - arrow_units, total),xytext=(ax[1][0].get_xlim()[0] - arrow_units, total + len(inds)), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 2), annotation_clip=False)
        total = total + len(inds)
        minor_ticks_ax10.append(total)
    
    if total>0:
        col = get_correct_color_category('FA')
        text = 'FA'
        ax[1][0].annotate('', xy=(ax[1][0].get_xlim()[1] + ax[1][0].get_xlim()[1]*0.01, start_category),xytext=(ax[1][0].get_xlim()[1] + ax[1][0].get_xlim()[1]*0.01, total), arrowprops=dict(arrowstyle='-',color=col, lw = 10), annotation_clip=False)
        ax[1][0].annotate(text, xy=(ax[1][0].get_xlim()[1] + ax[1][0].get_xlim()[1]*0.03, start_category + (total - start_category)/2),xytext=(ax[1][0].get_xlim()[1] + ax[1][0].get_xlim()[1]*0.03, start_category + (total - start_category)/2), annotation_clip=False, fontsize = 18)
   
    ax[0][0].xaxis.set_tick_params(labelsize = 0)
    ax[0][0].yaxis.set_tick_params(labelsize = 16)
    ax[0][0].yaxis.set_minor_locator(matplotlib.ticker.FixedLocator(minor_ticks_ax00))
    ax[0][0].yaxis.grid(True, which = 'minor', linewidth = 1)
    ax[1][0].xaxis.set_tick_params(labelsize = 16)
    ax[1][0].yaxis.set_tick_params(labelsize = 16)
    ax[1][0].yaxis.set_minor_locator(matplotlib.ticker.FixedLocator(minor_ticks_ax10))
    ax[1][0].yaxis.grid(True, which = 'minor', linewidth = 1)
    ax[1][0].set_xlabel('Time (s)', fontsize = 16)

    ax[0][0].set_title('Go stimuli - no opto', fontsize = 20)
    ax[1][0].set_title('NoGo stimuli - no opto', fontsize = 20)

    ############################################################
     # plotting go modalities no opto
    count = 0
    inds = np.where(np.logical_and(trial_types == go_trial_modalities[0], outcomes == 'M'))[0]
    inds = np.sort(list(set(inds).intersection(inds_opto)))
    count = plot_helper_licks_per_combo_opto(ax[0][1], count, inds, outcomes, licks_per_trial, trials, IMAGING_RIG)
    inds = np.where(np.logical_and(trial_types == go_trial_modalities[1], outcomes == 'M'))[0]
    inds = np.sort(list(set(inds).intersection(inds_opto)))
    count = plot_helper_licks_per_combo_opto(ax[0][1], count, inds, outcomes, licks_per_trial, trials, IMAGING_RIG)
    inds = np.where(np.logical_and(trial_types == go_trial_modalities[0], outcomes == 'H'))[0]
    inds = np.sort(list(set(inds).intersection(inds_opto)))
    count = plot_helper_licks_per_combo_opto(ax[0][1], count, inds, outcomes, licks_per_trial, trials, IMAGING_RIG)
    inds = np.where(np.logical_and(trial_types == go_trial_modalities[1], outcomes == 'H'))[0]
    inds = np.sort(list(set(inds).intersection(inds_opto)))
    count = plot_helper_licks_per_combo_opto(ax[0][1], count, inds, outcomes, licks_per_trial, trials, IMAGING_RIG)
    # plotting nogo modalities
    count = 0
    inds = np.where(np.logical_and(trial_types == nogo_trial_modalities[0], outcomes == 'CR'))[0]
    inds = np.sort(list(set(inds).intersection(inds_opto)))
    count = plot_helper_licks_per_combo_opto(ax[1][1], count, inds, outcomes, licks_per_trial, trials, IMAGING_RIG)
    inds = np.where(np.logical_and(trial_types == nogo_trial_modalities[1], outcomes == 'CR'))[0]
    inds = np.sort(list(set(inds).intersection(inds_opto)))
    count = plot_helper_licks_per_combo_opto(ax[1][1], count, inds, outcomes, licks_per_trial, trials, IMAGING_RIG)
    inds = np.where(np.logical_and(trial_types == nogo_trial_modalities[0], outcomes == 'FA'))[0]
    inds = np.sort(list(set(inds).intersection(inds_opto)))
    count = plot_helper_licks_per_combo_opto(ax[1][1], count, inds, outcomes, licks_per_trial, trials, IMAGING_RIG)
    inds = np.where(np.logical_and(trial_types == nogo_trial_modalities[1], outcomes == 'FA'))[0]
    inds = np.sort(list(set(inds).intersection(inds_opto)))
    count = plot_helper_licks_per_combo_opto(ax[1][1], count, inds, outcomes, licks_per_trial, trials, IMAGING_RIG)
    ax[0][1].set_xlim(ax[1][1].get_xlim())
    ticks = np.arange(-6,np.floor(ax[0][1].get_xlim()[1])+2, 2)
    ax[0][1].set_xticks(ticks)
    ax[1][1].set_xticks(ticks)
    minor_locator = AutoMinorLocator(8)
    ax[0][1].xaxis.set_minor_locator(minor_locator)
    # ax[0][1].grid(which = 'minor', linewidth = 0.01)
    ax[1][1].xaxis.set_minor_locator(minor_locator)
    # ax[1][1].grid(which = 'minor', linewidth = 0.01)

    ax[0][1].tick_params(width = 3, length = 10, axis = 'both', which = 'major')
    ax[0][1].tick_params(width = 1, length = 5, axis = 'both', which = 'minor')
    ax[1][1].tick_params(width = 3, length = 10, axis = 'both', which = 'major')
    ax[1][1].tick_params(width = 1, length = 5, axis = 'both', which = 'minor')

    text_units = np.sum(np.abs(np.array(ax[0][1].get_xlim())))*0.15
    arrow_units = np.sum(np.abs(np.array(ax[0][1].get_xlim())))*0.11
    total = 0
    minor_ticks_ax01 = list()
    for id in range(len(go_trial_modalities)):
        inds = np.where(np.logical_and(trial_types == go_trial_modalities[id], outcomes == 'M'))[0]
        inds = np.sort(list(set(inds).intersection(inds_opto)))
        middle = len(inds)/2
        if (total+middle)>0:
            if go_trial_modalities[id] == 'visual_and_somatosensory':
                ax[0][1].annotate('V+S', xy=(ax[0][1].get_xlim()[0] - text_units, total+middle),xytext=(ax[0][1].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
            elif go_trial_modalities[id] == 'visual':
                ax[0][1].annotate('V', xy=(ax[0][1].get_xlim()[0] - text_units, total+middle),xytext=(ax[0][1].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
            elif go_trial_modalities[id] == 'somatosensory':
                ax[0][1].annotate('S', xy=(ax[0][1].get_xlim()[0] - text_units, total+middle),xytext=(ax[0][1].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
        ax[0][1].annotate('', xy=(ax[0][1].get_xlim()[0] - arrow_units, total),xytext=(ax[0][1].get_xlim()[0] - arrow_units, total + len(inds)), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 2), annotation_clip=False)
        total = total + len(inds)
        minor_ticks_ax01.append(total)
    
    if total>0:
        col = get_correct_color_category('M')
        text = 'M'
        ax[0][1].annotate('', xy=(ax[0][1].get_xlim()[1] + ax[0][1].get_xlim()[1]*0.01, 0),xytext=(ax[0][1].get_xlim()[1] + ax[0][1].get_xlim()[1]*0.01, total), arrowprops=dict(arrowstyle='-',color=col, lw = 10), annotation_clip=False)
        ax[0][1].annotate(text, xy=(ax[0][1].get_xlim()[1] + ax[0][1].get_xlim()[1]*0.03, total/2),xytext=(ax[0][1].get_xlim()[1] + ax[0][1].get_xlim()[1]*0.03, total/2), annotation_clip=False, fontsize = 18)
   
    start_category = total
    for id in range(len(go_trial_modalities)):
        inds = np.where(np.logical_and(trial_types == go_trial_modalities[id], outcomes == 'H'))[0]
        inds = np.sort(list(set(inds).intersection(inds_opto)))
        middle = len(inds)/2
        if total+middle>0:
            if go_trial_modalities[id] == 'visual_and_somatosensory':
                ax[0][1].annotate('V+S', xy=(ax[0][1].get_xlim()[0] - text_units, total+middle),xytext=(ax[0][1].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
            elif go_trial_modalities[id] == 'visual':
                ax[0][1].annotate('V', xy=(ax[0][1].get_xlim()[0] - text_units, total+middle),xytext=(ax[0][1].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
            elif go_trial_modalities[id] == 'somatosensory':
                ax[0][1].annotate('S', xy=(ax[0][1].get_xlim()[0] - text_units, total+middle),xytext=(ax[0][1].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
        ax[0][1].annotate('', xy=(ax[0][1].get_xlim()[0] - arrow_units, total),xytext=(ax[0][1].get_xlim()[0] - arrow_units, total + len(inds)), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 2), annotation_clip=False)
        total = total + len(inds)
        minor_ticks_ax01.append(total)
    
    if total > 0:
        col = get_correct_color_category('H')
        text = 'H'
        ax[0][1].annotate('', xy=(ax[0][1].get_xlim()[1] + ax[0][1].get_xlim()[1]*0.01, start_category),xytext=(ax[0][1].get_xlim()[1] + ax[0][1].get_xlim()[1]*0.01, total), arrowprops=dict(arrowstyle='-',color=col, lw = 10), annotation_clip=False)
        ax[0][1].annotate(text, xy=(ax[0][1].get_xlim()[1] + ax[0][1].get_xlim()[1]*0.03, start_category + (total - start_category)/2),xytext=(ax[0][1].get_xlim()[1] + ax[0][1].get_xlim()[1]*0.03, start_category + (total - start_category)/2), annotation_clip=False, fontsize = 18)

    # no-go annotation
    total = 0
    minor_ticks_ax11 = list()
    for id in range(len(nogo_trial_modalities)):
        inds = np.where(np.logical_and(trial_types == nogo_trial_modalities[id], outcomes == 'CR'))[0]
        inds = np.sort(list(set(inds).intersection(inds_opto)))
        middle = len(inds)/2
        if total+middle>0:
            if nogo_trial_modalities[id] == 'none':
                ax[1][1].annotate('N', xy=(ax[1][1].get_xlim()[0] - text_units, total+middle),xytext=(ax[1][1].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
            elif nogo_trial_modalities[id] == 'visual':
                ax[1][1].annotate('V', xy=(ax[1][1].get_xlim()[0] - text_units, total+middle),xytext=(ax[1][1].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
            elif nogo_trial_modalities[id] == 'somatosensory':
                ax[1][1].annotate('S', xy=(ax[1][1].get_xlim()[0] - text_units, total+middle),xytext=(ax[1][1].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
        ax[1][1].annotate('', xy=(ax[1][1].get_xlim()[0] - arrow_units, total),xytext=(ax[1][1].get_xlim()[0] - arrow_units, total + len(inds)), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 2), annotation_clip=False)
        total = total + len(inds)
        minor_ticks_ax11.append(total)
    
    if total>0:
        col = get_correct_color_category('CR')
        text = 'CR'
        ax[1][1].annotate('', xy=(ax[1][1].get_xlim()[1] + ax[1][1].get_xlim()[1]*0.01, 0),xytext=(ax[1][1].get_xlim()[1] + ax[1][1].get_xlim()[1]*0.01, total), arrowprops=dict(arrowstyle='-',color=col, lw = 10), annotation_clip=False)
        ax[1][1].annotate(text, xy=(ax[1][1].get_xlim()[1] + ax[1][1].get_xlim()[1]*0.03, total/2),xytext=(ax[1][1].get_xlim()[1] + ax[1][1].get_xlim()[1]*0.03, total/2), annotation_clip=False, fontsize = 18)
   
    start_category = total
    for id in range(len(nogo_trial_modalities)):
        inds = np.where(np.logical_and(trial_types == nogo_trial_modalities[id], outcomes == 'FA'))[0]
        inds = np.sort(list(set(inds).intersection(inds_opto)))
        middle = len(inds)/2
        if total+middle>0:
            if nogo_trial_modalities[id] == 'none':
                ax[1][1].annotate('N', xy=(ax[1][1].get_xlim()[0] - text_units, total+middle),xytext=(ax[1][1].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
            elif nogo_trial_modalities[id] == 'visual':
                ax[1][1].annotate('V', xy=(ax[1][1].get_xlim()[0] - text_units, total+middle),xytext=(ax[1][1].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
            elif nogo_trial_modalities[id] == 'somatosensory':
                ax[1][1].annotate('S', xy=(ax[1][1].get_xlim()[0] - text_units, total+middle),xytext=(ax[1][1].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
        ax[1][1].annotate('', xy=(ax[1][1].get_xlim()[0] - arrow_units, total),xytext=(ax[1][1].get_xlim()[0] - arrow_units, total + len(inds)), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 2), annotation_clip=False)
        total = total + len(inds)
        minor_ticks_ax11.append(total)
    
    if total>0:
        col = get_correct_color_category('FA')
        text = 'FA'
        ax[1][1].annotate('', xy=(ax[1][1].get_xlim()[1] + ax[1][1].get_xlim()[1]*0.01, start_category),xytext=(ax[1][1].get_xlim()[1] + ax[1][1].get_xlim()[1]*0.01, total), arrowprops=dict(arrowstyle='-',color=col, lw = 10), annotation_clip=False)
        ax[1][1].annotate(text, xy=(ax[1][1].get_xlim()[1] + ax[1][1].get_xlim()[1]*0.03, start_category + (total - start_category)/2),xytext=(ax[1][1].get_xlim()[1] + ax[1][1].get_xlim()[1]*0.03, start_category + (total - start_category)/2), annotation_clip=False, fontsize = 18)
   
    ax[0][1].xaxis.set_tick_params(labelsize = 0)
    ax[0][1].yaxis.set_tick_params(labelsize = 16)
    ax[0][1].yaxis.set_minor_locator(matplotlib.ticker.FixedLocator(minor_ticks_ax01))
    ax[0][1].yaxis.grid(True, which = 'minor', linewidth = 1)
    ax[1][1].xaxis.set_tick_params(labelsize = 16)
    ax[1][1].yaxis.set_tick_params(labelsize = 16)
    ax[1][1].set_xlabel('Time (s)', fontsize = 16)
    ax[1][1].yaxis.set_minor_locator(matplotlib.ticker.FixedLocator(minor_ticks_ax11))
    ax[1][1].yaxis.grid(True, which = 'minor', linewidth = 1)
    ax[0][1].set_title('Go stimuli - opto', fontsize = 20)
    ax[1][1].set_title('NoGo stimuli - opto', fontsize = 20)
    fig.suptitle(plot_title, fontsize = 30)
    plt.tight_layout()
    plt.savefig(savefig_title, format = 'png')


def plot_licks_per_outcome(outcomes, trial_types, licks_per_trial, trials, plot_title, savefig_title, IMAGING_RIG = True):
    outcomes = np.array(outcomes)
    trial_types = np.array(trial_types)
    go_trial_modalities = np.unique(trial_types[outcomes == 'H'])
    modalities = np.unique(trial_types)
    nogo_trial_modalities = np.array([v for v in modalities if v not in go_trial_modalities])
    n_go = np.sum(np.logical_or(trial_types == go_trial_modalities[0], trial_types == go_trial_modalities[1]))
    n_nogo = np.sum(np.logical_or(trial_types == nogo_trial_modalities[0], trial_types == nogo_trial_modalities[1]))
    ratio = np.round(n_go/n_nogo,2)
    if math.isclose(ratio, 1/3, abs_tol = 10**-1):
        fig, ax = plt.subplots(2, figsize = [16,9], gridspec_kw={'height_ratios': [1,2]})
    else:
        fig, ax = plt.subplots(2, figsize = [16,9], gridspec_kw={'height_ratios': [1,1]})
    # plotting go modalities
    count = 0
    inds = np.where(np.logical_and(trial_types == go_trial_modalities[0], outcomes == 'M'))[0]
    count = plot_helper_licks_per_combo(ax[0], count, inds, outcomes, licks_per_trial, trials, IMAGING_RIG)
    inds = np.where(np.logical_and(trial_types == go_trial_modalities[1], outcomes == 'M'))[0]
    count = plot_helper_licks_per_combo(ax[0], count, inds, outcomes, licks_per_trial, trials, IMAGING_RIG)
    inds = np.where(np.logical_and(trial_types == go_trial_modalities[0], outcomes == 'H'))[0]
    count = plot_helper_licks_per_combo(ax[0], count, inds, outcomes, licks_per_trial, trials, IMAGING_RIG)
    inds = np.where(np.logical_and(trial_types == go_trial_modalities[1], outcomes == 'H'))[0]
    count = plot_helper_licks_per_combo(ax[0], count, inds, outcomes, licks_per_trial, trials, IMAGING_RIG)
    # plotting nogo modalities
    count = 0
    inds = np.where(np.logical_and(trial_types == nogo_trial_modalities[0], outcomes == 'CR'))[0]
    count = plot_helper_licks_per_combo(ax[1], count, inds, outcomes, licks_per_trial, trials, IMAGING_RIG)
    inds = np.where(np.logical_and(trial_types == nogo_trial_modalities[1], outcomes == 'CR'))[0]
    count = plot_helper_licks_per_combo(ax[1], count, inds, outcomes, licks_per_trial, trials, IMAGING_RIG)
    inds = np.where(np.logical_and(trial_types == nogo_trial_modalities[0], outcomes == 'FA'))[0]
    count = plot_helper_licks_per_combo(ax[1], count, inds, outcomes, licks_per_trial, trials, IMAGING_RIG)
    inds = np.where(np.logical_and(trial_types == nogo_trial_modalities[1], outcomes == 'FA'))[0]
    count = plot_helper_licks_per_combo(ax[1], count, inds, outcomes, licks_per_trial, trials, IMAGING_RIG)
    ax[0].set_xlim(ax[1].get_xlim())
    ticks = np.arange(-6,np.floor(ax[0].get_xlim()[1])+2, 2)
    ax[0].set_xticks(ticks)
    ax[1].set_xticks(ticks)
    minor_locator = AutoMinorLocator(8)
    ax[0].xaxis.set_minor_locator(minor_locator)
    # ax[0].grid(which = 'minor', linewidth = 0.01)
    ax[1].xaxis.set_minor_locator(minor_locator)
    # ax[1].grid(which = 'minor', linewidth = 0.01)

    ax[0].tick_params(width = 3, length = 10, axis = 'both', which = 'major')
    ax[0].tick_params(width = 1, length = 5, axis = 'both', which = 'minor')
    ax[1].tick_params(width = 3, length = 10, axis = 'both', which = 'major')
    ax[1].tick_params(width = 1, length = 5, axis = 'both', which = 'minor')

    text_units = np.sum(np.abs(np.array(ax[0].get_xlim())))*0.10
    arrow_units = np.sum(np.abs(np.array(ax[0].get_xlim())))*0.08
    total = 0
    minor_ticks_ax1 = list()
    for id in range(len(go_trial_modalities)):
        middle = len(np.where(np.logical_and(trial_types == go_trial_modalities[id], outcomes == 'M'))[0])/2
        if (total+middle)>0:
            if go_trial_modalities[id] == 'visual_and_somatosensory':
                ax[0].annotate('V+S', xy=(ax[0].get_xlim()[0] - text_units, total+middle),xytext=(ax[0].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
            elif go_trial_modalities[id] == 'visual':
                ax[0].annotate('V', xy=(ax[0].get_xlim()[0] - text_units, total+middle),xytext=(ax[0].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
            elif go_trial_modalities[id] == 'somatosensory':
                ax[0].annotate('S', xy=(ax[0].get_xlim()[0] - text_units, total+middle),xytext=(ax[0].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
        ax[0].annotate('', xy=(ax[0].get_xlim()[0] - arrow_units, total),xytext=(ax[0].get_xlim()[0] - arrow_units, total + len(np.where(np.logical_and(trial_types == go_trial_modalities[id], outcomes == 'M'))[0])), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 2), annotation_clip=False)
        total = total + len(np.where(np.logical_and(trial_types == go_trial_modalities[id], outcomes == 'M'))[0])
        minor_ticks_ax1.append(total)
    
    if total>0:
        col = get_correct_color_category('M')
        text = 'M'
        ax[0].annotate('', xy=(ax[0].get_xlim()[1] + ax[0].get_xlim()[1]*0.01, 0),xytext=(ax[0].get_xlim()[1] + ax[0].get_xlim()[1]*0.01, total), arrowprops=dict(arrowstyle='-',color=col, lw = 10), annotation_clip=False)
        ax[0].annotate(text, xy=(ax[0].get_xlim()[1] + ax[0].get_xlim()[1]*0.03, total/2),xytext=(ax[0].get_xlim()[1] + ax[0].get_xlim()[1]*0.03, total/2), annotation_clip=False, fontsize = 18)
   
    start_category = total
    for id in range(len(go_trial_modalities)):
        middle = len(np.where(np.logical_and(trial_types == go_trial_modalities[id], outcomes == 'H'))[0])/2
        if total+middle>0:
            if go_trial_modalities[id] == 'visual_and_somatosensory':
                ax[0].annotate('V+S', xy=(ax[0].get_xlim()[0] - text_units, total+middle),xytext=(ax[0].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
            elif go_trial_modalities[id] == 'visual':
                ax[0].annotate('V', xy=(ax[0].get_xlim()[0] - text_units, total+middle),xytext=(ax[0].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
            elif go_trial_modalities[id] == 'somatosensory':
                ax[0].annotate('S', xy=(ax[0].get_xlim()[0] - text_units, total+middle),xytext=(ax[0].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
        ax[0].annotate('', xy=(ax[0].get_xlim()[0] - arrow_units, total),xytext=(ax[0].get_xlim()[0] - arrow_units, total + len(np.where(np.logical_and(trial_types == go_trial_modalities[id], outcomes == 'H'))[0])), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 2), annotation_clip=False)
        total = total + len(np.where(np.logical_and(trial_types == go_trial_modalities[id], outcomes == 'H'))[0])
        minor_ticks_ax1.append(total)
    
    if total > 0:
        col = get_correct_color_category('H')
        text = 'H'
        ax[0].annotate('', xy=(ax[0].get_xlim()[1] + ax[0].get_xlim()[1]*0.01, start_category),xytext=(ax[0].get_xlim()[1] + ax[0].get_xlim()[1]*0.01, total), arrowprops=dict(arrowstyle='-',color=col, lw = 10), annotation_clip=False)
        ax[0].annotate(text, xy=(ax[0].get_xlim()[1] + ax[0].get_xlim()[1]*0.03, start_category + (total - start_category)/2),xytext=(ax[0].get_xlim()[1] + ax[0].get_xlim()[1]*0.03, start_category + (total - start_category)/2), annotation_clip=False, fontsize = 18)

    # no-go annotation
    total = 0
    minor_ticks_ax2 = list()
    for id in range(len(nogo_trial_modalities)):
        middle = len(np.where(np.logical_and(trial_types == nogo_trial_modalities[id], outcomes == 'CR'))[0])/2
        if total+middle>0:
            if nogo_trial_modalities[id] == 'none':
                ax[1].annotate('N', xy=(ax[1].get_xlim()[0] - text_units, total+middle),xytext=(ax[1].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
            elif nogo_trial_modalities[id] == 'visual':
                ax[1].annotate('V', xy=(ax[1].get_xlim()[0] - text_units, total+middle),xytext=(ax[1].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
            elif nogo_trial_modalities[id] == 'somatosensory':
                ax[1].annotate('S', xy=(ax[1].get_xlim()[0] - text_units, total+middle),xytext=(ax[1].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
        ax[1].annotate('', xy=(ax[1].get_xlim()[0] - arrow_units, total),xytext=(ax[1].get_xlim()[0] - arrow_units, total + len(np.where(np.logical_and(trial_types == nogo_trial_modalities[id], outcomes == 'CR'))[0])), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 2), annotation_clip=False)
        total = total + len(np.where(np.logical_and(trial_types == nogo_trial_modalities[id], outcomes == 'CR'))[0])
        minor_ticks_ax2.append(total)
    
    if total>0:
        col = get_correct_color_category('CR')
        text = 'CR'
        ax[1].annotate('', xy=(ax[1].get_xlim()[1] + ax[1].get_xlim()[1]*0.01, 0),xytext=(ax[1].get_xlim()[1] + ax[1].get_xlim()[1]*0.01, total), arrowprops=dict(arrowstyle='-',color=col, lw = 10), annotation_clip=False)
        ax[1].annotate(text, xy=(ax[1].get_xlim()[1] + ax[1].get_xlim()[1]*0.03, total/2),xytext=(ax[1].get_xlim()[1] + ax[1].get_xlim()[1]*0.03, total/2), annotation_clip=False, fontsize = 18)
   
    start_category = total
    for id in range(len(nogo_trial_modalities)):
        middle = len(np.where(np.logical_and(trial_types == nogo_trial_modalities[id], outcomes == 'FA'))[0])/2
        if total+middle>0:
            if nogo_trial_modalities[id] == 'none':
                ax[1].annotate('N', xy=(ax[1].get_xlim()[0] - text_units, total+middle),xytext=(ax[1].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
            elif nogo_trial_modalities[id] == 'visual':
                ax[1].annotate('V', xy=(ax[1].get_xlim()[0] - text_units, total+middle),xytext=(ax[1].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
            elif nogo_trial_modalities[id] == 'somatosensory':
                ax[1].annotate('S', xy=(ax[1].get_xlim()[0] - text_units, total+middle),xytext=(ax[1].get_xlim()[0] - text_units, total+middle), annotation_clip=False, fontsize = 18, rotation = 90)
        ax[1].annotate('', xy=(ax[1].get_xlim()[0] - arrow_units, total),xytext=(ax[1].get_xlim()[0] - arrow_units, total + len(np.where(np.logical_and(trial_types == nogo_trial_modalities[id], outcomes == 'FA'))[0])), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 2), annotation_clip=False)
        total = total + len(np.where(np.logical_and(trial_types == nogo_trial_modalities[id], outcomes == 'FA'))[0])
        minor_ticks_ax2.append(total)
    
    if total>0:
        col = get_correct_color_category('FA')
        text = 'FA'
        ax[1].annotate('', xy=(ax[1].get_xlim()[1] + ax[1].get_xlim()[1]*0.01, start_category),xytext=(ax[1].get_xlim()[1] + ax[1].get_xlim()[1]*0.01, total), arrowprops=dict(arrowstyle='-',color=col, lw = 10), annotation_clip=False)
        ax[1].annotate(text, xy=(ax[1].get_xlim()[1] + ax[1].get_xlim()[1]*0.03, start_category + (total - start_category)/2),xytext=(ax[1].get_xlim()[1] + ax[1].get_xlim()[1]*0.03, start_category + (total - start_category)/2), annotation_clip=False, fontsize = 18)
   
    ax[0].xaxis.set_tick_params(labelsize = 0)
    ax[0].yaxis.set_tick_params(labelsize = 16)
    ax[0].yaxis.set_minor_locator(matplotlib.ticker.FixedLocator(minor_ticks_ax1))

    ax[1].xaxis.set_tick_params(labelsize = 16)
    ax[1].yaxis.set_tick_params(labelsize = 16)
    ax[1].yaxis.set_minor_locator(matplotlib.ticker.FixedLocator(minor_ticks_ax2))
    ax[0].yaxis.grid(True, which = 'minor', linewidth = 1)
    ax[1].yaxis.grid(True, which = 'minor', linewidth = 1)
    ax[1].set_xlabel('Time (s)', fontsize = 16)

    ax[0].set_title('Go stimuli', fontsize = 20)
    ax[1].set_title('NoGo stimuli', fontsize = 20)
    fig.suptitle(plot_title, fontsize = 30)
    plt.savefig(savefig_title, format = 'png')

def plot_licks_per_trial_unsorted(outcomes, trials, trial_types, licks_per_trial):
    fig, ax = plt.subplots(1, figsize = [16,9])
    count = 0
    trial_types = np.array(trial_types)
    outcomes = np.array(outcomes)
    go_modalities = np.unique(trial_types[outcomes == 'H'])
    modalities = np.unique(trial_types)
    nogo_modalities = np.array([v for v in modalities if v not in go_modalities])
    task = 'visual' if 'visual' in go_modalities else 'tactile'
    for idx in range(len(trials)):
        x = np.array(licks_per_trial[idx] - trials[idx]['photoindicator'])
        y = np.array([count for i in range(len(x))])
        if trial_types[idx] == 'visual':
            ax.plot(x,y, 'o', color = 'blue')
        elif trial_types[idx] == 'none':
            ax.plot(x,y, 'o', color = 'gray')
        elif trial_types[idx] == 'somatosensory':
            ax.plot(x,y, 'o', color = 'green')
        else:
            ax.plot(x,y, 'o', color = 'purple')
        count = count + 1
    plt.show()

def plot_licks_sorted_and_hist_figure(outcomes, trial_types, licks_per_trial, trials, plot_title, savefig_title, IMAGING_RIG = True):
    # TODO: introduce color for each cathegory. Add legends (if possible two)
    # TODO: add annotations, make sure early lick is same color for both stim types
    if 'none' in trial_types:
        fig, ax = plt.subplots(3, figsize = [16,9], gridspec_kw={'height_ratios': [3, 1, 1]})
    else:
        fig, ax = plt.subplots(2, figsize = [16, 9], gridspec_kw={'height_ratios': [4, 1]})
    # plot licks raster plot per trial sorted by stim type and outcome
    
    lick_df = plot_licks_sorted(ax[0], outcomes, trial_types, licks_per_trial, trials, IMAGING_RIG)
    none_ind_by_cat, visual_ind_by_cat, non_categories, visual_categoris = get_inds_per_trial_type(trial_types, outcomes)
    group_count_none = [len(none_ind_by_cat[i]) for i in range(len(non_categories))]
    group_count_vis = [len(visual_ind_by_cat[i]) for i in range(len(visual_categoris))]
    ax[0].tick_params(labelbottom = False)
    ax[0].set_xlabel('')
    xticks = ax[0].get_xticks()
    step = 0.25
    x_lim = ax[0].get_xlim()
    # plot lick histogram grouped by trial outcome within stim type
    plot_histogram_category(ax[1], lick_df, 'go', visual_categoris, group_count_vis, xticks, step, True)
    # legend and visuals
    ax[1].legend(bbox_to_anchor=(1, 1.01),prop = {'size': 18})
    ax[1].set_xlim(x_lim)
    ax[1].set_xticks(xticks)
    ax[1].xaxis.set_tick_params(labelsize = 20)
    ax[1].yaxis.set_tick_params(labelsize = 20)
    ax[1].set_ylabel('')
    ax[1].set_xlabel('')
    ax[1].tick_params(width = 5, axis = 'both')
    if 'none' in trial_types:
        ax[1].tick_params(labelbottom = False) # no tick labels for first plot
    ax[1].set_title('Go trials', fontsize = 20)

    if 'none' in trial_types:
        plot_histogram_category(ax[2], lick_df, 'nogo', non_categories, group_count_none, xticks, step, True)
        ax[2].legend(bbox_to_anchor=(1, 1.01),prop = {'size': 18})
        ax[2].set_xlim(x_lim)
        ax[2].set_xticks(xticks)
        ax[2].xaxis.set_tick_params(labelsize = 20)
        ax[2].yaxis.set_tick_params(labelsize = 20)
        ax[2].set_ylabel('')
        ax[2].set_xlabel('')
        ax[2].tick_params(width = 5, axis = 'both')
        ax[2].set_title('Nogo trials', fontsize = 20)
        ax[2].set_xlabel('Time (s)', fontsize = 24)
        ax[2].xaxis.set_label_coords(.85, -.05)
        ylim = [np.min([ax[1].get_ylim()[0], ax[2].get_ylim()[0]]), np.max([ax[1].get_ylim()[1], ax[2].get_ylim()[1]])]
        # assuming histograms are normalized (counts divided by number of trials within category)
        ax[1].set_ylim(ylim)
        ax[2].set_ylim(ylim)
        # final annotations
       
        ax[2].text(xticks[0] - abs(x_lim[0]), ylim[1]+ylim[1]/3, 'Normalized \n counts', va='center', rotation='vertical', fontsize = 24)
        ax[2].annotate('', xy=(xticks[0],-ylim[1]*0.35),xytext=(xticks[1],- ylim[1]*0.35), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 5), annotation_clip=False)
        ax[2].annotate('Pre-stim', xy=(xticks[0], -ylim[1]*0.7),xytext=(xticks[0] + 0.5,-ylim[1]*0.7), annotation_clip=False, fontsize = 24)
        # ax.annotate('', xy=(0 -pre_stim, -50),xytext=(0,-50.09), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 5), annotation_clip=False)
        # ax.annotate('', xy=(0, -50),xytext=(0+no_resp,-50.09), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 5), annotation_clip=False)
        ax[2].annotate('', xy=(xticks[2], -ylim[1]*0.35),xytext=(xticks[3],-ylim[1]*0.35), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 5), annotation_clip=False)
        ax[2].annotate('Response', xy=(xticks[2], -ylim[1]*0.7),xytext=(xticks[2] + 0.1,-ylim[1]*0.7), annotation_clip=False, fontsize = 24)
    else:
        ax[1].set_xlabel('Time (s)', fontsize = 24)
        ax[1].xaxis.set_label_coords(.85, -.1)
        ylim = ax[1].get_ylim()
        ax[1].text(xticks[0] - abs(x_lim[0])*0.6, ylim[1]/2, 'Normalized \n counts', va='center', rotation='vertical', fontsize = 24)
        ax[1].annotate('', xy=(xticks[0],-ylim[1]*0.35),xytext=(xticks[1],- ylim[1]*0.35), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 5), annotation_clip=False)
        ax[1].annotate('Pre-stim', xy=(xticks[0], -ylim[1]*0.7),xytext=(xticks[0] + 0.5,-ylim[1]*0.7), annotation_clip=False, fontsize = 24)
        ax[1].annotate('', xy=(xticks[2], -ylim[1]*0.35),xytext=(xticks[3],-ylim[1]*0.35), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 5), annotation_clip=False)
        ax[1].annotate('Response', xy=(xticks[2], -ylim[1]*0.7),xytext=(xticks[2] + 0.1,-ylim[1]*0.7), annotation_clip=False, fontsize = 24)
    # adding the no lick window to the histogram
    # if ('non_visual' in lick_df.columns and 'EL' in lick_df['non_visual']) or 'EL' in lick_df['visual']:
    #     rect1 = plt.Rectangle((0, 0), xticks[3] - xticks[2], ylim[1], color = 'khaki', alpha = 0.5, label = 'early lick window')
    #     ax[1].add_artist(rect1)
    #     rect2 = plt.Rectangle((0, 0), xticks[3] - xticks[2], ylim[1], color = 'khaki', alpha = 0.5, label = 'early lick window')
    #     ax[2].add_artist(rect2)
    
    
    fig.suptitle(plot_title, fontsize = 30)
    plt.savefig(savefig_title, format = 'png')






def plot_licks_bystim_hist_figure(outcomes, trial_types, licks_per_trial, trials, plot_title, savefig_title):
    # TODO: introduce color for each cathegory. Add legends (if possible two)
    # TODO: add annotations, make sure early lick is same color for both stim types
    
    fig, ax = plt.subplots(2, figsize = [16,9], gridspec_kw={'height_ratios': [1, 1]})
    # plot licks raster plot per trial sorted by stim type and outcome
    lick_df = get_licks_df(outcomes, trial_types, licks_per_trial, trials)
    none_ind_by_cat, visual_ind_by_cat, non_categories, visual_categoris = get_inds_per_trial_type(trial_types, outcomes)
    group_count_none = [len(none_ind_by_cat[i]) for i in range(len(non_categories))]
    group_count_vis = [len(visual_ind_by_cat[i]) for i in range(len(visual_categoris))]
    
    iti, pre_stim, no_resp, resp_win = get_trial_time_diffs(trials, outcomes)
    xticks = [0-iti-pre_stim, 0-pre_stim, 0, 0+no_resp, 0+no_resp+resp_win, round(lick_df.max(numeric_only=True).max())]
    step = 0.25
    # plot lick histogram grouped by trial outcome within stim type
    plot_histogram_category(ax[0], lick_df, 'visual', visual_categoris, group_count_vis, xticks, step, True)
    # legend and visuals
    # ax[0].legend(bbox_to_anchor=(1, 1.01),prop = {'size': 20})
    ax[0].legend(loc = 'best', prop = {'size':28})
    ax[0].set_xticks(xticks)
    ax[0].xaxis.set_tick_params(labelsize = 20)
    ax[0].yaxis.set_tick_params(labelsize = 20)
    ax[0].set_ylabel('')
    ax[0].set_xlabel('')
    ax[0].tick_params(width = 5, axis = 'both')
    ax[0].tick_params(labelbottom = False) # no tick labels for first plot
    ax[0].set_title('Visual trials = ' + str(np.sum(group_count_vis)), fontsize = 24)

    plot_histogram_category(ax[1], lick_df, 'non_visual', non_categories, group_count_none, xticks, step, True)
    # ax[1].legend(bbox_to_anchor=(1, 1.01),prop = {'size': 20})
    ax[1].legend(loc = 'best', prop = {'size':20})
    ax[1].set_xticks(xticks)
    ax[1].xaxis.set_tick_params(labelsize = 20)
    ax[1].yaxis.set_tick_params(labelsize = 20)
    ax[1].set_ylabel('')
    ax[1].set_xlabel('')
    ax[1].tick_params(width = 5, axis = 'both')
    ax[1].set_title('Non-visual trials = ' + str(np.sum(group_count_none)), fontsize = 24)
    ax[1].set_xlabel('Time (s)', fontsize = 24)
    ax[1].xaxis.set_label_coords(.85, -.05)
    ylim = [np.min([ax[0].get_ylim()[0], ax[1].get_ylim()[0]]), np.max([ax[0].get_ylim()[1], ax[1].get_ylim()[1]])]
    # assuming histograms are normalized (counts divided by number of trials within category)
    ax[0].set_ylim(ylim)
    ax[1].set_ylim(ylim)
    # adding the no lick window to the histogram
    if 'EL' in lick_df['non_visual'] or 'EL' in lick_df['visual']:
        rect1 = plt.Rectangle((0, 0), xticks[3] - xticks[2], ylim[1], color = 'khaki', alpha = 0.5, label = 'early lick window')
        ax[0].add_artist(rect1)
        ax[0].legend(loc = 'best',prop = {'size': 18})
        rect2 = plt.Rectangle((0, 0), xticks[3] - xticks[2], ylim[1], color = 'khaki', alpha = 0.5, label = 'early lick window')
        ax[1].add_artist(rect2)
        ax[1].legend(loc = 'best',prop = {'size': 18})
    # final annotations
    x_lim = ax[0].get_xlim()
    ax[1].set_xlim(x_lim)
    ax[1].text(xticks[0] - abs(x_lim[0])*0.55, ylim[1]+ylim[1]/3, 'Normalized \n counts', va='center', rotation='vertical', fontsize = 24)
    ax[1].annotate('', xy=(xticks[0],-ylim[1]*0.15),xytext=(xticks[1],- ylim[1]*0.15), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 5), annotation_clip=False)
    ax[1].annotate('ITI', xy=(xticks[0], -ylim[1]*0.3),xytext=(xticks[0] + 0.5,-ylim[1]*0.3), annotation_clip=False, fontsize = 24)
    # ax.annotate('', xy=(0 -pre_stim, -50),xytext=(0,-50.09), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 5), annotation_clip=False)
    # ax.annotate('', xy=(0, -50),xytext=(0+no_resp,-50.09), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 5), annotation_clip=False)
    ax[1].annotate('', xy=(xticks[3], -ylim[1]*0.15),xytext=(xticks[4],-ylim[1]*0.15), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 5), annotation_clip=False)
    ax[1].annotate('Response', xy=(xticks[3], -ylim[1]*0.3),xytext=(xticks[3] + 0.1,-ylim[1]*0.3), annotation_clip=False, fontsize = 24)
    fig.suptitle(plot_title, fontsize = 30)
    plt.savefig(savefig_title, format = 'png')


def plot_behavior_and_hist_figure(outcomes, window_size, visual_count, non_count, licks, trials, protocol_variables, plot_title, savefig_title):
    N_TRIALS = len(trials)
    plt.figure(figsize=(16, 12))   
    ax1 = plt.subplot2grid((4,3), (0, 0), colspan=3, rowspan=2)
    ax1.yaxis.set_tick_params(labelsize = 18)
    N_TRIALS_active = plot_local_performance(ax1, outcomes, window_size, N_TRIALS)
    ax2 = plt.subplot2grid((4,3), (2, 0), colspan=3, rowspan=1)
    hist_iti, hist_prestim, hist_el, hist_rest = get_lick_hist_per_trial(licks, trials)
    hist = hist_iti + hist_prestim + hist_el + hist_rest
    session_info(ax2, outcomes, hist, visual_count, non_count, protocol_variables)
    ax3 = plt.subplot2grid((4,3), (3,0), colspan=3)
    plot_lick_histogram_over_trials(ax3, licks, trials, TRUE)
    ax3.legend(prop = {'size':18}, bbox_to_anchor = (0.85, 1))
    ax1.set_xlim([ax3.get_xlim()[0]/2, ax3.get_xlim()[1]/2]) #same x-lim for both plots
    ticks = ax1.get_xticks()
    ticks = ticks.astype(int)
    ax3.set_xticklabels(ticks)
    ax3.xaxis.set_tick_params(labelsize = 18)
    ax3.set_xlabel('Trial number', fontsize = 20)
    ax3.yaxis.set_tick_params(labelsize = 18)
    plt.suptitle(plot_title, fontsize = 30)
    plt.savefig(savefig_title, format = 'png')


def plot_behavior_yyplot_and_hist_figure(outcomes, trial_types, window_size, visual_count, non_count, licks, trials, protocol_variables,plot_title, savefig_title, IMAGING_RIG = True):
    N_TRIALS = len(trials)
    plt.figure(figsize=(16, 9))   
    ax1 = plt.subplot2grid((4,3), (0, 0), colspan=3, rowspan=2)
    ax1.yaxis.set_tick_params(labelsize = 20)
    ax11 =yyplot_hit_d(ax1, outcomes, window_size)
    ax2 = plt.subplot2grid((4,3), (2, 0), colspan=3, rowspan=1)
    hist_iti, hist_prestim, hist_el, hist_rest = get_lick_hist_per_trial(licks, trials, IMAGING_RIG)
    hist = hist_iti + hist_prestim + hist_el + hist_rest
    session_info(ax2, outcomes, hist, visual_count, non_count, protocol_variables)
    ax3 = plt.subplot2grid((4,3), (3,0), colspan=3)
    # hist = plot_lick_histogram_over_trials(ax3, licks, trials, TRUE)
    plot_lick_histogram_over_trials_annotated(ax3, licks, trials, outcomes, trial_types, 20, IMAGING_RIG)
    plt.subplots_adjust(hspace = 0.3)
    ax3.legend(loc = 'best',prop = {'size': 18} )
    # if N_TRIALS >=200:
    #     ax3.legend(prop = {'size':18}, bbox_to_anchor = (0.75, 0.9), ncol = 2, frameon = False)
    # else:
    #     ax3.legend(prop = {'size':18}, bbox_to_anchor = (0.75, 1), ncol = 2, frameon = False)
    ax1.set_xlim([ax3.get_xlim()[0]/2, ax3.get_xlim()[1]/2]) #same x-lim for both plots
    ax11.hlines(y = 1.5, xmin = ax1.get_xlim()[0], xmax = ax1.get_xlim()[1], color = 'k', linewidth = 3)
    ticks = ax1.get_xticks()
    ticks = ticks.astype(int)
    ax3.set_xticklabels(ticks)
    ax3.xaxis.set_tick_params(labelsize = 20)
    ax3.set_xlabel('Trial number', fontsize = 24)
    ax3.yaxis.set_tick_params(labelsize = 20)
    plt.suptitle(plot_title, fontsize = 30)
    plt.savefig(savefig_title, format = 'png')

def plot_behavior_yyplot_and_info_v2(outcomes, window_size, visual_count, non_count,trials, protocol_variables, licks_per_trial, plot_title, savefig_title):
    N_TRIALS = len(trials)
    plt.figure(figsize=(16, 12))   
    ax1 = plt.subplot2grid((3,3), (0, 0), colspan=3, rowspan=2)
    ax1.yaxis.set_tick_params(labelsize = 20)
    ax11 =yyplot_hit_d(ax1, outcomes, window_size)
    ax11.hlines(y = 1.5, xmin = ax1.get_xlim()[0], xmax = ax11.get_xlim()[1], color = 'k', linewidth = 3)
    hist = np.array([len(licks_per_trial[idx]) for idx in range(len(licks_per_trial))])
    inds_active, ind_inactive = get_active_inactive_inds(outcomes, hist, 20)
    ymax = ax1.get_ylim()[1]
    if len(ind_inactive) !=0:
        if np.sum(np.array(np.hstack((1, np.diff(ind_inactive))))) == len(ind_inactive):
            rect = plt.Rectangle((ind_inactive[0], 0), len(ind_inactive), ymax, edgecolor = 'k', facecolor = 'none', label = 'disengaged', lw = 2)
            ax1.add_artist(rect)
        else:
            td = np.array(np.hstack((1, np.diff(ind_inactive))))
            break_ind = [i for i in range(len(td)) if td[i]!=1]
            rect = plt.Rectangle((ind_inactive[0], 0), len(ind_inactive[0:break_ind[0]]), ymax, edgecolor = 'k', facecolor = 'none', label = 'disengaged', lw = 2)
            ax1.add_artist(rect)
            if len(break_ind) == 1:
                patch = ind_inactive[break_ind[0]:]
                rect = plt.Rectangle((patch[0], 0), len(patch), ymax, edgecolor = 'k', facecolor = 'none', lw = 2)
                ax1.add_artist(rect)
            else:
                for i in range(1, len(break_ind)):
                    patch = ind_inactive[break_ind[i-1]:break_ind[i]]
                    rect = plt.Rectangle((patch[0], 0), len(patch), ymax, edgecolor = 'k', facecolor = 'none', lw=2)
                    ax1.add_artist(rect)
                patch = ind_inactive[break_ind[-1]:]
                rect = plt.Rectangle((patch[0], 0), len(patch), ymax, edgecolor = 'k', facecolor = 'none', lw = 2)
                ax1.add_artist(rect)
    ax2 = plt.subplot2grid((3,3), (2, 0), colspan=3, rowspan=1)
    # hist = np.array([])
    session_info(ax2, outcomes, hist, visual_count, non_count, protocol_variables)
    plt.tight_layout()
    plt.suptitle(plot_title, fontsize = 30)
    plt.savefig(savefig_title, format = 'png')

def plot_behavior_yyplot_and_info(outcomes, window_size, visual_count, non_count,trials, protocol_variables,plot_title, savefig_title):
    N_TRIALS = len(trials)
    plt.figure(figsize=(16, 12))   
    ax1 = plt.subplot2grid((3,3), (0, 0), colspan=3, rowspan=2)
    ax1.yaxis.set_tick_params(labelsize = 20)
    ax11 =yyplot_hit_d(ax1, outcomes, window_size)
    ax2 = plt.subplot2grid((3,3), (2, 0), colspan=3, rowspan=1)
    hist = np.array([])
    session_info(ax2, outcomes, hist, visual_count, non_count, protocol_variables)
    plt.suptitle(plot_title, fontsize = 30)
    plt.savefig(savefig_title, format = 'png')

def plot_behavior_yyplot_and_hist_figure_poster(outcomes, window_size,licks, trials, plot_title, savefig_title):
    N_TRIALS = len(trials)
    fig, ax = plt.subplots(2, figsize= (16,9))
    ax11=yyplot_hit_d(ax[0], outcomes, window_size)
    # ax[0].yaxis.set_tick_params(labelsize = 18)
    ax[0].set_xlabel('')
    plot_lick_histogram_over_trials(ax[1], licks, trials, False)
    ax[0].set_xlim([ax[1].get_xlim()[0]/2, ax[1].get_xlim()[1]/2]) #same x-lim for both plots
    ax11.hlines(y = 1.5, xmin = ax[0].get_xlim()[0], xmax = ax[0].get_xlim()[1], color = 'k', linewidth = 3)
    labs = ax[0].get_xticklabels()
    ticks = np.array([labs[i].get_text() for i in range(len(labs))])
    ticks = ticks[1:-1].astype(int)
    ax[1].set_xticks(ticks*2)
    ax[1].set_xticklabels(ticks)
    ax[1].xaxis.set_tick_params(labelsize = 18)
    ax[1].set_xlabel('Trial number', fontsize = 20)
    ax[1].yaxis.set_tick_params(labelsize = 18)
    plt.subplots_adjust(hspace = 0.3)
    plt.suptitle(plot_title, fontsize = 30)
    plt.savefig(savefig_title, format = 'png')


def plot_behavior_figure(outcomes, window_size, plot_title, savefig_title):
    N_TRIALS = len(outcomes)
    plt.figure(figsize=(16, 12))   
    ax1 = plt.subplot2grid((3,3), (0, 0), colspan=3, rowspan=2)
    N_TRIALS_active = plot_local_performance(ax1, outcomes, window_size, N_TRIALS)
    ax1.set_title(plot_title, fontsize = 45)

    # TODO: fix axis tick labels size + add xlabel
    plt.savefig(savefig_title, format = 'png')

#Repricated fuctions, keeping them to have remind myself how those libraries are working 

# def plot_histogram(lick_df, colors, xlim):
#     # for now this assumes that the data is multi-level, and that we want to plot per level
#     # np histogram has different behavior than plt histogram, which results in sometimes the wrong plotting order... 
#     # TODO: add lines and annotations. 
#     categories = lick_df.columns.levels[0].values
#     fig, ax = plt.subplots((len(categories)), figsize = [16,9])
#     for idx in range(len(categories)):
#         local_data = lick_df[categories[idx]]
#         columns = local_data.columns.values
#         bins_loc = np.ones(len(local_data.columns.values))
#         max_count = np.ones(len(local_data.columns.values))
#         something = list()
#         for cati in range(len(local_data.columns.values)):
#             col_vals = np.array(local_data[columns[cati]])
#             col_vals = col_vals[~np.isnan(col_vals)]
#             counts, bins = np.histogram(col_vals, bins = round(len(col_vals)/3))
#             bins_loc[cati] = len(bins)
#             max_count[cati] = np.max(counts)
#             something.append(bins)
#         bins_loc = bins_loc.astype(int)
#         max_count = max_count.astype(int)
#         inds = max_count.argsort()
#         colors_loc = np.array(colors[idx])
#         columns = columns[inds[::-1]]
#         bins_loc = bins_loc[inds[::-1]]
#         colors_loc = colors_loc[inds[::-1]]
#         inds = inds[::-1]
#         something = [something[i] for i in inds]
#         for cati in range(len(local_data.columns.values)):
#             # ax[idx].hist(local_data[columns[cati]], bins = bins_loc[cati], color = colors_loc[cati], label = columns[cati], alpha = 0.5)
#             ax[idx].hist(local_data[columns[cati]], bins = something[cati], color = colors_loc[cati], label = columns[cati], alpha = 0.5)
#         ax[idx].legend()
#         ax[idx].set_xlim(xlim)

# def plot_kde_sns(lick_df, colors, xlim, xticks):
#     # TO DO: add annotations, lines, number of trials per category, fix axis, grand title
#     categories = lick_df.columns.levels[0].values
#     fig, ax = plt.subplots((len(categories)), figsize = [16, 9])
#     for idx in range(len(categories)):
#         local_data = lick_df[categories[idx]]
#         columns = local_data.columns.values
#         for col in range(len(columns)):
#             sns.kdeplot(local_data[columns[col]], ax = ax[idx], bw = 0.05, color = colors[idx][col], label = columns[col], lw = 3)
#         ax[idx].legend(prop = {'size': 20})
#         ax[idx].set_xlim(xlim)
#         ax[idx].set_xticks(xticks)
#         ax[idx].xaxis.set_tick_params(labelsize = 20)
#         ax[idx].yaxis.set_tick_params(labelsize = 20)
#         ax[idx].set_ylabel('Density', fontsize = 28)
#         ax[idx].set_xlabel('')
#         ax[idx].tick_params(length = 10, width = 5, axis = 'x')
#     ax[0].tick_params(labelbottom = False) # no tick labels for first plot
#     ax[1].set_xlabel('Time (s)', fontsize = 28)
#     ax[1].xaxis.set_label_coords(.85, -.05)
#     ylim = [np.min([ax[0].get_ylim()[0], ax[1].get_ylim()[0]]), np.max([ax[0].get_ylim()[1], ax[1].get_ylim()[1]])]
#     ax[0].set_ylim(ylim)
#     ax[1].set_ylim(ylim)
#     if 'EL' in lick_df['non_visual'] or 'EL' in lick_df['visual']:
#         rect1 = plt.Rectangle((0, 0), xticks[3] - xticks[2], ylim[1], color = 'khaki', alpha = 0.5, label = 'early lick window')
#         ax[0].add_artist(rect1)
#         ax[0].legend(prop = {'size':20})
#         rect2 = plt.Rectangle((0, 0), xticks[3] - xticks[2], ylim[1], color = 'khaki', alpha = 0.5, label = 'early lick window')
#         ax[1].add_artist(rect2)
#         ax[1].legend(prop = {'size':20})
    
#     ax[1].annotate('', xy=(xticks[0],-ylim[1]*0.16),xytext=(xticks[1],- ylim[1]*0.16), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 5), annotation_clip=False)
#     ax[1].annotate('ITI', xy=(xticks[0], -ylim[1]*0.28),xytext=(xticks[0] + 0.5,-ylim[1]*0.28), annotation_clip=False, fontsize = 30)
#     # ax.annotate('', xy=(0 -pre_stim, -50),xytext=(0,-50.09), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 5), annotation_clip=False)
#     # ax.annotate('', xy=(0, -50),xytext=(0+no_resp,-50.09), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 5), annotation_clip=False)
#     ax[1].annotate('', xy=(xticks[3], -ylim[1]*0.16),xytext=(xticks[4],-ylim[1]*0.16), arrowprops=dict(arrowstyle='<->',facecolor='black', lw = 5), annotation_clip=False)
#     ax[1].annotate('Response', xy=(xticks[3], -ylim[1]*0.28),xytext=(xticks[3] + 0.1,-ylim[1]*0.28), annotation_clip=False, fontsize = 30)
#     plt.show()


# def plot_histogram_sns(lick_df, colors, xlim):
#     # TODO: check if removing nans has any effect
#     categories = lick_df.columns.levels[0].values
#     fig, ax = plt.subplots((len(categories)), figsize = [16, 9])
#     for idx in range(len(categories)):
#         local_data = lick_df[categories[idx]]
#         columns = local_data.columns.values
#         for col in range(len(columns)):
#             sns.distplot(local_data[columns[col]], ax = ax[idx], hist = True, kde = True, bins = 50, color = colors[idx][col], label = columns[col])
#         ax[idx].legend()
#         ax[idx].set_xlim(xlim)
#     plt.show()

# # this one is horrible
# def plot_histogram_df_native(lick_df, colors, xlim):
#     # for now this assumes that the data is multi-level, and that we want to plot per level
#     # TODO: add lines and annotations
#     # seaborn way: (need to loop through columns for this)
#     # sns.distplot(local_data[columns[0]], ax = axt, hist = True, kde = True, bins = 50, color = colors[0][0], label = columns[0])
#     categories = lick_df.columns.levels[0].values
#     fig, ax = plt.subplots((len(categories)), figsize = [16,9])
#     for idx in range(len(categories)):
#         local_data = lick_df[categories[idx]]
#         lick_df[categories[idx]].plot(kind = 'hist', ax = ax[idx], stacked = True, legend = True, color = colors[idx], bins = 150)
#         ax[idx].set_xlim(xlim)
#     plt.show()
