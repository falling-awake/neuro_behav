function [mean_image, std_image] = getMeanSTDFullSession(opts)
    rectout = cropByBrainMask(opts.outline);
    im_shape = [round(rectout(4))+1, round(rectout(3))+1];
    n_trials = length(opts.trials);
    n_timepoints = sum(opts.n_frames);
    session_cropped = zeros(n_timepoints, im_shape(1), im_shape(2));
    for trial_i = 1:n_trials
        trial = load([opts.analysis_folder opts.session '\' opts.trials{trial_i}]);
        trial = trial.(extractBefore(opts.trials{trial_i},'.'));
        trial = trial(:, round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)));
        if trial_i == 1
            start = 1;
        else
            start = sum(opts.n_frames(1:trial_i-1))+1;
        end
        session_cropped(start:(start+opts.n_frames(trial_i)-1), :, :) = trial;
    end
    mean_image = squeeze(mean(session_cropped));
    mean_image2 = reshape(mean_image, [1 size(session_cropped, 2), size(session_cropped, 3)]);
    varSum = zeros(1, size(session_cropped, 2), size(session_cropped, 3), 'like', session_cropped);
    chunkSize = 1000; % CPU usage 50-60%
    for startIdx = 1:chunkSize:size(session_cropped, 1)
        endIdx = min(startIdx + chunkSize - 1, size(session_cropped, 1));
        chunk = session_cropped(startIdx:endIdx, :, :);
        % Accumulate the sum of squared differences from the mean
        varSum = varSum + sum((chunk - mean_image2).^2, 1);
    end
    std_image = squeeze(sqrt(varSum/(size(session_cropped, 1) - 1)));
%     std_image = squeeze(std(session_cropped));
end