function trialMat = loadSelectedTrialsPreCropped(opts, inds)
    % outcome can be true/false in case it is a passive opto experiment
    % outcome can be string: H, M, CR, FA in case of behaviour experiment
    trials = opts.trials(inds);
    n = length(trials);
    min_n_frames = min(cellfun(@(c) size(c,2), opts.stack_idx(inds)));
    mask = opts.outline;
    rectout = cropByBrainMask(mask);
    sizeX = length(round(rectout(2)):round(rectout(2)+rectout(4)));
    sizeY = length(round(rectout(1)):round(rectout(1)+rectout(3)));
    trialMat = zeros(n, min_n_frames, sizeX, sizeY, 'uint16');
    for k = 1:n
        a = load([opts.analysis_folder opts.session '\' trials{k}]);
        a = a.(extractBefore(trials{k},'.'));
        a = a(1:min_n_frames, round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)));
        trialMat(k, :, :, :) = a;
    end
end