function f_zero = calculateFZero(opts, background, method)
    % function to calculate percentiles by loading all trials
    % pretty close to results obtained based on all recorded tif files
    if ~strcmp(method, 'minimum')
        display('Only minimum implemented at the moment');
    end
    f_zero = repmat(100000, opts.imgSize);
    for k = 1:opts.N_TRIALS
        trial = load(fullfile(opts.analysis_folder, opts.session, opts.trials{k}));
        field_name = fieldnames(trial);
        trial = trial.(field_name{1});
        trial = double(trial);
        trial = trial - background;
        min_frame = squeeze(min(trial));
        f_zero = min(f_zero, double(min_frame));
    end
end