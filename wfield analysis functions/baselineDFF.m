function trialMat = baselineDFF(trialMat, baseline_range, opts)
    % trialMat - 4D matrix: trials x time x images
    % baseline_range - [start end] in minutes relative to stimulus onset
    % (0)
    % subtract - if 1 - do baseline subtraction before dFF calculation
    % average - if true, averages across trials and returns z-scored trial
    % progression (autocropped to brain mask)
    baseline_inds = round(double((opts.preStim+baseline_range)).*double(opts.fps));
    for k = 1:size(trialMat, 1)
        trial = squeeze(trialMat(k,:,:,:));
        baseline = nanmean(trial(baseline_inds(1)+1:baseline_inds(2), :,:));
        trial = bsxfun(@minus, trial, baseline);
        trialMat(k,:,:,:) = trial;
    end
end