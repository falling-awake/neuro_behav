function predictor = getStimPredictorWithoutConvolution(opts, num_frames,stimulus, varargin)
    
    p = inputParser;
    addOptional(p, 'normalize', true, @islogical);

    parse(p, varargin{:});
    normalize = p.Results.normalize;
  
    if isfield(opts, 'opto')
        opto_predictor = true;
    else
        opto_predictor = false;
    end

    try
        photoindicator_time = arrayfun(@(x) opts.trial_timing{x}.photoindicator, 1:length(opts.trial_timing));
    catch
        photoindicator_time = arrayfun(@(x) opts.sending_stim{x}.photoindicator, 1:length(opts.trial_timing));
    end
        
    stimulus_end = zeros(1, length(photoindicator_time));
    for i = 1:length(photoindicator_time)
        if isfield(opts.trial_timing{i}, 'punishment')
            stimulus_end(i) = opts.trial_timing{i}.punishment;
        elseif isfield(opts.trial_timing{i}, 'reward')
            stimulus_end(i) = opts.trial_timing{i}.reward;
        else
            stimulus_end(i) = opts.trial_timing{i}.trial_end;
        end
    end
    
    if opto_predictor
        stim_trials_control = intersect(find(strcmp(opts.stimulus, stimulus)), find(opts.opto == 0));
        stim_trials_opto = intersect(find(strcmp(opts.stimulus, stimulus)), find(opts.opto == 1));

        photoindicator_time_stim_control = photoindicator_time(stim_trials_control);
        stimulus_end_stim_control = stimulus_end(stim_trials_control);
        stim_predictor_control = zeros(num_frames,1);
        for i = 1:length(photoindicator_time_stim_control)
            fstart = round(photoindicator_time_stim_control(i)*opts.fps);
            fend = round(stimulus_end_stim_control(i)*opts.fps);
            stim_predictor_control(fstart:fend) = 1;
        end
        
        if normalize
            stim_predictor_control = zscore(stim_predictor_control);
        end

        photoindicator_time_stim_opto = photoindicator_time(stim_trials_opto);
        stimulus_end_stim_opto = stimulus_end(stim_trials_opto);
        stim_predictor_opto = zeros(num_frames, 1);
        for i = 1:length(photoindicator_time_stim_opto)
            fstart = round(photoindicator_time_stim_opto(i)*opts.fps);
            fend = round(stimulus_end_stim_opto(i)*opts.fps);
            stim_predictor_opto(fstart:fend) = 1;
        end
        if normalize
            stim_predictor_opto = zscore(stim_predictor_opto);
        end

        predictor = [stim_predictor_control, stim_predictor_opto];
    else
        stim_trials = find(strcmp(opts.stimulus, stimulus));
        photoindicator_time_stim = photoindicator_time(stim_trials);
        stimulus_end_stim = stimulus_end(stim_trials);
        stim_predictor = zeros(num_frames, 1);
        for i = 1:length(photoindicator_time_stim)
            fstart = round(photoindicator_time_stim(i)*opts.fps);
            fend = round(stimulus_end_stim(i)*opts.fps);
            stim_predictor(fstart:fend) = 1;
        end
    
        if normalize
            stim_predictor = zscore(stim_predictor);
        end
        predictor = stim_predictor; 
    end
end
