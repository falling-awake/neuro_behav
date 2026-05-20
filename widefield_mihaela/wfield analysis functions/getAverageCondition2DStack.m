function averageCondition = getAverageCondition2DStack(stack, opts, baseline_range, stimulus, varargin)
%     baseline_inds = round(double((opts.preStim+baseline_range)).*double(opts.fps));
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
        inds = intersect(find(strcmp(opts.stimulus,stimulus)), find(opts.opto == outcome));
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
            licks_stim = arrayfun(@(x) sum((opts.licks{x} >= opts.trial_timing{x}.photoindicator-timeBeforeStimOnset) & (opts.licks{x} <=opts.trial_timing{x}.photoindicator + stim_period_no_licks)), 1:length(opts.licks));
        catch
            licks_stim = arrayfun(@(x) sum((opts.licks{x} >= opts.trial_timing{x}.sending_stim-timeBeforeStimOnset) & (opts.licks{x} <=opts.trial_timing{x}.sending_stim + stim_period_no_licks)), 1:length(opts.licks));
        end
        active = intersect(active, find(licks_stim==0));
    end
    
    
    min_trial_duration = min(cellfun(@length, opts.stack_idx(active)));
%     try
%         conditionMatrix = zeros([size(stack.Data.frames, 1), min_trial_duration, length(active)], 'single');
%     catch
%         conditionMatrix = zeros([size(stack.dFF, 1), min_trial_duration, length(active)], 'single');
%     end
    tic
    try
        running_sum = zeros([size(stack.Data.frames, 1), min_trial_duration], 'single');
        valid_counts = zeros([size(stack.Data.frames, 1), min_trial_duration], 'single');
    catch
        running_sum = zeros([size(stack.dFF, 1), min_trial_duration], 'single');
        valid_counts = zeros([size(stack.dFF, 1), min_trial_duration], 'single');
    end
    try
        shapes = size(stack.Data.frames);
    catch
        shapes = size(stack.dFF);
    end
    n_frames = shapes(end);
    for trial_i = active
        idx = opts.stack_idx{trial_i}+1;
        cond = sum(idx < n_frames) == length(idx);
        if ~cond
            continue
        end
        try
            trial = stack.Data.frames(:,idx);
        catch
            trial = stack.dFF(:,idx);
        end
        try
            trial = trial(:, 1:min_trial_duration);
        catch
            keyboard
        end
%         baseline = mean(trial(:, baseline_inds(1)+1:baseline_inds(2)), 2, 'omitnan');
%         trial = bsxfun(@minus, trial, baseline);
        running_sum = running_sum + trial;
        valid_counts = valid_counts + ~isnan(trial);
%         conditionMatrix(:,:, trial_i) = trial;
    end
    % because for whatever reason, matrix filling is slow ...
    averageCondition = running_sum./valid_counts;
    toc

%     averageCondition = squeeze(mean(conditionMatrix, 3, 'omitnan'));
end