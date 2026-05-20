function [mean_image, std_image] = getMeanSTD(opts, baseline)
    rectout = cropByBrainMask(opts.outline);
    im_shape = [round(rectout(4))+1, round(rectout(3))+1];
    n_trials = length(opts.trials);
%     baseline = [-opts.preStim 0];
    baseline_inds = round(double((opts.preStim+baseline)).*double(opts.fps));
%     baseline_dFF = [-1.8 -0.8];
    if baseline_inds(1) == 0
        baseline_inds(1) = 1;
    end
    n_baseline = length(baseline_inds(1):baseline_inds(2));
    n_timepoints = n_baseline*n_trials; % around 5 GB
    session_cropped = zeros(n_timepoints, im_shape(1), im_shape(2));
    for trial_i = 1:n_trials
        trial = load([opts.analysis_folder opts.session '\' opts.trials{trial_i}]);
        trial = trial.(extractBefore(opts.trials{trial_i},'.'));
        trial = calculateDFF_trial(opts, opts.baseline_dFF, trial, 0);
        trial = trial(baseline_inds(1):baseline_inds(2), round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)));
        start = ((trial_i -1)*n_baseline)+1;
        session_cropped(start:n_baseline*trial_i, :, :) = trial;
    end
    mean_image = squeeze(mean(session_cropped));
    std_image = squeeze(std(session_cropped));
end