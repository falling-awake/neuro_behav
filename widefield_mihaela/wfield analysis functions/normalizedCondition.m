function normalizedData = normalizedCondition(opts, trialMat)
    normalizedData = zeros(size(trialMat), 'double');
    n_trials = size(trialMat, 1);
    n_timepoints = size(trialMat, 2);
    mean_image = opts.mean_image;
    std_image = opts.std_image;
    for trial_i = n_trials
        for time_i = 1:n_timepoints
            current_slice = squeeze(trialMat(trial_i, time_i, :, :));
            normalized_slice = (current_slice - mean_image)./ std_image;
            normalizedData(trial_i, time_i, :, :) = normalized_slice;
        end
    end
end
