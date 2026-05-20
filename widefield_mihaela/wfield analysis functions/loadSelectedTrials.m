function trialMat = loadSelectedTrials(opts, inds)
    % outcome can be true/false in case it is a passive opto experiment
    % outcome can be string: H, M, CR, FA in case of behaviour experiment
    trials = opts.trials(inds);
    n = length(trials);
    min_n_frames = min(cellfun(@(c) size(c,2), opts.stack_idx(inds)));
    trialMat = zeros(n, min_n_frames, opts.imgSize(1), opts.imgSize(2), 'uint16');
    for k = 1:n
        a = load([opts.analysis_folder opts.session '\' trials{k}]);
        a = a.(extractBefore(trials{k},'.'));
        a = a(1:min_n_frames, :,:);
        trialMat(k, :, :, :) = a;
    end
end