function opts = loadOpts(analysis_folder, session_name)
    opts = load('behaviour_imaging_synched.mat');
    opts.analysis_folder = analysis_folder;
    opts.session = session_name;
    opts.N_TRIALS = length(opts.stimulus);
    opts.trials = cell(1, opts.N_TRIALS);
    opts.imgSize = [512,512];
    opts = getPreStim(opts);
    opts = getStimDuration(opts);
    opts.fps = double(opts.fps);
    opts.stimStartFrame = round(opts.preStim*opts.fps);
    for k = 1:opts.N_TRIALS
        opts.trials{k} = ['Trial_' int2str(k) '.mat'];
    end
    if isfile('registered_map_bothHS.mat')
        a = load('registered_map_bothHS.mat');
    else
        a = load('registered_map.mat');
    end
    opts.registered = a.registered;
    opts.region_acronyms = a.region_acronyms;
    clear a
    outline = opts.registered;
    outline(find(opts.registered)) = 1;
    opts.outline = outline;
    clear outline
    outline_map = round(diff(opts.registered),1);
    outline_map2 = outline_map;
    inds = find(outline_map);
    inds_zero = find(outline_map == 0);
    outline_map2(inds) = 0;
    outline_map2(inds_zero) = 1;
    outline_map2(512,512) = 1;
    opts.outline_map = outline_map2;
    clear inds inds_zero outline_map outline_map2
end