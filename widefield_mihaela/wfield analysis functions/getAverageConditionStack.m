function averageCondition = getAverageConditionStack(stack, opts, baseline_range, stimulus, varargin)
    baseline_inds = round(double((opts.preStim+baseline_range)).*double(opts.fps));
    p = inputParser;
    addOptional(p, 'outcome', @ischar);
    addOptional(p, 'stim_period_no_licks', 0, @isnumeric); % in seconds
    addOptional(p, 'timeBeforeStimOnset', 0, @isnumeric);
    parse(p, varargin{:});
    outcome = p.Results.outcome;
    stim_period_no_licks = p.Results.stim_period_no_licks;
    timeBeforeStimOnset = p.Results.timeBeforeStimOnset;

    if isfield(opts, 'opto')
        opto_experiment = true;
    else
        opto_experiment = false;
    end
    
    if ~isfield(opts, 'licks')
        stim_period_no_licks = 0;
        timeBeforeStimOnset = 0;
    end
    % trial inds with the stimulus type and outcome
    if opto_experiment
        inds = intersect(find(contains(opts.stimulus,stimulus)), find(opts.opto == outcome));
    else
        a = strcmp(opts.stimulus, stimulus);
        if ischar(outcome)
            b = strcmp(opts.outcome, outcome);
            inds = intersect(find(a), find(b));
        else
            inds = find(a);
        end
    end
    active_imaged = intersect(find(opts.imaged), find(opts.activeTrials));
    active = intersect(inds, active_imaged);
    if stim_period_no_licks == 0
        licks_stim = 1:opts.N_TRIALS;
        active = intersect(active, licks_stim);
    else
        try
        licks_stim = arrayfun(@(x) sum((opts.licks{x} >= opts.trial_timing{x}.photoindicator-round(timeBeforeStimOnset*opts.fps)) & (opts.licks{x} <=opts.trial_timing{x}.photoindicator + stim_period_no_licks)), 1:length(opts.licks));
        catch
            licks_stim = arrayfun(@(x) sum((opts.licks{x} >= opts.trial_timing{x}.sending_stim-round(timeBeforeStimOnset*opts.fps)) & (opts.licks{x} <=opts.trial_timing{x}.sending_stim + stim_period_no_licks)), 1:length(opts.licks));
        end
        active = intersect(active, find(licks_stim==0));
    end
    
    min_trial_duration = min(cellfun(@length, opts.stack_idx(active)));
    try
        conditionMatrix = zeros([size(stack.Data.frames, 1), size(stack.Data.frames, 2), min_trial_duration, length(active)], 'single');
    catch
        conditionMatrix = zeros([size(stack.dFF, 1), size(stack.dFF, 2), min_trial_duration, length(active)], 'single');
    end
    for trial_i = active
        idx = opts.stack_idx{trial_i}+1;
        try
            trial = stack.Data.frames(:,:,idx);
        catch
            trial = stack.dFF(:,:,idx);
        end
        trial = trial(:,:, 1:min_trial_duration);
        baseline = mean(trial(:,:, baseline_inds(1)+1:baseline_inds(2)), 3, 'omitnan');
        trial = bsxfun(@minus, trial, baseline);
        conditionMatrix(:,:,:, trial_i) = trial;
    end
    averageCondition = mean(conditionMatrix, 4, 'omitnan');
end