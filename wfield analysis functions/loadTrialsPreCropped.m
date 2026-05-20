function trialMat = loadTrialsPreCropped(opts, stimulus, varargin)
    % outcome can be true/false in case it is a passive opto experiment
    % outcome can be string: H, M, CR, FA in case of behaviour experiment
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
    try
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
    
        inds = active;
        n = length(inds);
        min_n_frames = min(cellfun(@(c) size(c,2), opts.stack_idx(active)));
        trials = opts.trials;

    catch
        n = length(inds);
        min_n_frames = min(cellfun(@(c) size(c,2), opts.stack_idx));
        trials = opts.trials;
    end
    mask = opts.outline;
    rectout = cropByBrainMask(mask);
    sizeX = length(round(rectout(2)):round(rectout(2)+rectout(4)));
    sizeY = length(round(rectout(1)):round(rectout(1)+rectout(3)));
    trialMat = zeros(n, min_n_frames, sizeX, sizeY, 'double');
    for k = 1:n
        a = load(fullfile(opts.analysis_folder, opts.session, trials{inds(k)}));
        a = a.(extractBefore(trials{inds(k)},'.'));
        a = a(1:min_n_frames, round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)));
        trialMat(k, :, :, :) = double(a);
    end
end