function dFF = calculateDFF_trial(opts, baseline_range, trial, subtract)
    % trialMat - 4D matrix: trials x time x images
    % baseline_range - [start end] in minutes relative to stimulus onset
    % (0)
    % subtract - if 1 - do baseline subtraction before dFF calculation
    % average - if true, averages across trials and returns z-scored trial
    % progression (autocropped to brain mask)
    
    baseline_inds = round(double((opts.preStim+baseline_range)).*double(opts.fps));
    if baseline_inds(1) == 0
        baseline_inds(1) = 1;
    end
    trial = double(trial);
    if subtract == true
        try
            trial = bsxfun(@minus, trial, mean(opts.p1));
        catch
            opts.p1 = calculatePercentile(opts, 1);
            trial = bsxfun(@minus, trial, mean(opts.p1));
        end
    end
    baseline = nanmean(trial(baseline_inds(1)+1:baseline_inds(2), :,:));
    dFF = bsxfun(@minus, trial, baseline);
    dFF = bsxfun(@rdivide, dFF, baseline);
end