function opts = cutSession(opts,N_TRIALS)
    opts.outcome = opts.outcome(1:N_TRIALS);
    opts.stimulus = opts.stimulus(1:N_TRIALS);
    opts.trials = opts.trials(1:N_TRIALS);
    opts.licks = opts.licks(1:N_TRIALS);
    opts.trial_timing = opts.trial_timing(1:N_TRIALS);
    opts.activeTrials = opts.activeTrials(1:N_TRIALS);
    opts.N_TRIALS = N_TRIALS;
    opts.imaged = opts.imaged(1:N_TRIALS);
end

