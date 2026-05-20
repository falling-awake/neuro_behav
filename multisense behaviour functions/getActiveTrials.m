function opts = getActiveTrials(opts, window_size)
    % based on number of licks per trial, label trials as active/engaged or
    % not. Criteria: less than 1 lick per trial in a segment equal to
    % window_size. Check: sliding window with step 1.
    opts.activeTrials = ones(1, opts.N_TRIALS);
    if isfield(opts, 'licks')
        hist = cellfun(@(c) size(c,2), opts.licks);
        for k = 1:opts.N_TRIALS-window_size
            a = hist(k:k+window_size-1);
            if sum(a)<window_size
                opts.activeTrials(k:k+window_size-1) = zeros(1,window_size);
            end
        end
        if opts.activeTrials(end-1) == 0
            opts.activeTrials(end) = 0;
        end
    end
end
