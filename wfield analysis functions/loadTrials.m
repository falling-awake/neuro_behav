function trialMat = loadTrials(opts, stimulus, outcome)
    % outcome can be true/false in case it is a passive opto experiment
    % outcome can be string: H, M, CR, FA in case of behaviour experiment
    if isfield(opts, 'opto')
        opto_experiment = true;
    else
        opto_experiment = false;
    end
    
    % trial inds with the stimulus type and outcome
    if opto_experiment
        inds = intersect(find(contains(opts.stimulus,stimulus)), find(opts.opto == outcome));
    else
        a = strcmp(opts.stimulus, stimulus);
        b = strcmp(opts.outcome, outcome);
        inds = intersect(find(a), find(b));
    end
    active_imaged = intersect(find(opts.imaged), find(opts.activeTrials));
    active = intersect(inds, active_imaged);
    trials = opts.trials(active);
    n = length(trials);
    min_n_frames = min(cellfun(@(c) size(c,2), opts.stack_idx(active)));
    trialMat = zeros(n, min_n_frames, opts.imgSize(1), opts.imgSize(2), 'uint16');
    for k = 1:n
        a = load([opts.analysis_folder opts.session '\' trials{k}]);
        a = a.(extractBefore(trials{k},'.'));
        a = a(1:min_n_frames, :,:);
        trialMat(k, :, :, :) = a;
    end
end