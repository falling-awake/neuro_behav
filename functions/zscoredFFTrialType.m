function zscored_dFF = zscoredFFTrialType(dFF)
% assumption: average dFF dimensions are width x height x time
    [width, height, n_frames] = size(dFF);
    data2D = reshape(dFF, width*height, n_frames);
    normalized = zscore(data2D);
    zscored_dFF = reshape(normalized, width, height, n_frames);
end

