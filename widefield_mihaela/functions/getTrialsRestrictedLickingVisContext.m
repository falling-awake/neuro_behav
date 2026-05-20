function [inds_none_fa, inds_none_cr, inds_vis_hit, inds_vis_miss, inds_vs_hit, inds_vs_miss, inds_s_fa, inds_s_cr] = getTrialsRestrictedLickingVisContext(opts, timeFromStimOnset, lickThreshold)
    if timeFromStimOnset == 0
        licks_stim = cellfun(@length, opts.licks);
    else
        try
            licks_stim = arrayfun(@(x) sum((opts.licks{x} >= opts.trial_timing{x}.photoindicator) & (opts.licks{x} <=opts.trial_timing{x}.photoindicator + timeFromStimOnset)), 1:length(opts.licks));
        catch
            licks_stim = arrayfun(@(x) sum((opts.licks{x} >= opts.trial_timing{x}.sending_stim) & (opts.licks{x} <=opts.trial_timing{x}.sending_stim + timeFromStimOnset)), 1:length(opts.licks));
        end
    end
    trial_inds = find(licks_stim <=lickThreshold);
    active_imaged = intersect(find(opts.imaged), find(opts.activeTrials));
    selected_few = intersect(trial_inds, active_imaged);
    
    inds_none_fa = intersect(find(strcmp(opts.stimulus, 'none')&strcmp(opts.outcome, 'FA')), selected_few);
    inds_none_cr = intersect(find(strcmp(opts.stimulus, 'none')&strcmp(opts.outcome, 'CR')), selected_few);
    inds_vis_hit = intersect(find(strcmp(opts.stimulus, 'visual')&strcmp(opts.outcome, 'H')), selected_few);
    inds_vis_miss = intersect(find(strcmp(opts.stimulus, 'visual')&strcmp(opts.outcome, 'M')), selected_few);
    inds_vs_hit = intersect(find(strcmp(opts.stimulus, 'visual_and_somatosensory')&strcmp(opts.outcome, 'H')), selected_few);
    inds_vs_miss = intersect(find(strcmp(opts.stimulus, 'visual_and_somatosensory')&strcmp(opts.outcome, 'M')), selected_few);
    inds_s_fa = intersect(find(strcmp(opts.stimulus, 'somatosensory')&strcmp(opts.outcome, 'FA')), selected_few);
    inds_s_cr = intersect(find(strcmp(opts.stimulus, 'somatosensory')&strcmp(opts.outcome, 'CR')), selected_few);
end