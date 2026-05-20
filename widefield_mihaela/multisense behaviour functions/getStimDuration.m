function opts = getStimDuration(opts)
    stimDur = zeros(1, opts.N_TRIALS);
    for k = 1:opts.N_TRIALS
        try
            stimDur(k) = opts.trial_timing{k}.sense_resp - opts.trial_timing{k}.photoindicator;
        catch
            stimDur(k) = opts.trial_timing{k}.sense_resp - opts.trial_timing{k}.sending_stim;
        end
    end
    opts.stimDur = round(mean(stimDur),1);
end