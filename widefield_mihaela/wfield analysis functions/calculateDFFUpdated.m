function dFF = calculateDFFUpdated(trialMat, background, f_zero)
    % trialMat - 4D matrix: trials x time x images
    % baseline_range - [start end] in minutes relative to stimulus onset
    % (0)
    % subtract - if 1 - do baseline subtraction before dFF calculation
    % average - if true, averages across trials and returns z-scored trial
    % progression (autocropped to brain mask)
    dFF = zeros(size(trialMat));
    n = size(dFF, 1);
    f_zero = permute(f_zero, [3, 1, 2]);
    for k = 1:n
        trial = squeeze(trialMat(k,:,:,:));
        trial = double(trial);
        trial = bsxfun(@minus, trial, background);
        trial = bsxfun(@minus, trial, f_zero);
        trial = bsxfun(@rdivide, trial, f_zero);
        dFF(k, :,:,:) = trial;
    end
end