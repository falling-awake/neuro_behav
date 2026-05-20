function saveTrials(stack, analysis_session)
    cd(analysis_session)
    opts = load('behaviour_imaging_synched.mat');
    N_TRIALS = length(opts.stimulus);
    for trial_i = 1:N_TRIALS
        idx = opts.stack_idx{trial_i}+1;
        trial = stack.Data.frames(:,:,idx);
        trial = permute(trial, [3,1,2]); 
        filename = ['Trial_' int2str(trial_i) '.mat'];
        varname = ['Trial_' int2str(trial_i)];
        eval([varname ' = trial;']);
        save(filename, varname);
    end
end