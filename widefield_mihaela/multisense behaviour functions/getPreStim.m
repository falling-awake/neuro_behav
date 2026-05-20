function opts = getPreStim(opts)
    preStim = zeros(1, opts.N_TRIALS);
    for k = 1:opts.N_TRIALS
        try
            preStim(k) = opts.trial_timing{k}.photoindicator - opts.trial_timing{k}.pre_stim;
        catch
            preStim(k) = opts.trial_timing{k}.sending_stim - opts.trial_timing{k}.pre_stim;
        end
    end
    opts.preStim = round(mean(preStim),1);
end
