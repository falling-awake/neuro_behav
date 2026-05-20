root_folder = mfilename('fullpath');
if contains(root_folder,'LiveEditorEvaluationHelper')
    root_folder = matlab.desktop.editor.getActiveFilename;
end
disp(root_folder);
addpath(genpath(fileparts(root_folder)))
%
computer = 'bkrunch2';
%
if strcmp(computer, 'bkrunch2')
    path_to_dataframe = uigetdir('E:\data\analysis\');
else
    path_to_dataframe = uigetdir('J:\data\analysis\');
end
% dataframe prepared with a python script
opts = load(fullfile(path_to_dataframe, '\behaviour_imaging_synched.mat'));
temp = split(path_to_dataframe, '\');
opts.analysis_folder = join([temp{1} '\' temp{2} '\' temp{3} '\']);
opts.session = [temp{end}];
clear temp
opts.N_TRIALS = length(opts.stimulus);
opts.trials = cell(1, opts.N_TRIALS);
opts.imgSize = [512,512];
opts = getPreStim(opts);
opts = getStimDuration(opts);
try
    opts = getActiveTrials(opts, 20); % window_size = 20
catch
    opts.activeTrials = ones(1, opts.N_TRIALS);
end
try
    opts.fps = double(opts.fps);
catch 
    opts.fps = double(25);
end
opts.stimStartFrame = round(opts.preStim*opts.fps);
if any(strcmp(opts.stimulus, 'visual') & strcmp(opts.outcome, 'H'))  opts.context = 'visual'; else opts.context = 'tactile'; end
for k = 1:opts.N_TRIALS
    opts.trials{k} = ['Trial_' int2str(k) '.mat'];
end
try
    a = load(fullfile(path_to_dataframe, '\registered_map.mat'));
%     a = load(fullfile(path_to_dataframe, 'registered_map_bothHS.mat')); % special case
    opts.registered = a.registered;
    opts.region_acronyms = a.region_acronyms;
%     opts.region_acronyms = opts.region_acronyms(1:33); % special case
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
catch
    warning('Registered map is missing');
end

disp('Calculating ROI mat')
start_time = tic;
trial_length = min(cellfun(@length, opts.stack_idx(logical(opts.imaged))));
opts.N_TRIALS = sum(opts.imaged);
ROI_mat_loc = zeros(opts.N_TRIALS, length(opts.region_acronyms), trial_length);
registered = round(opts.registered, 4);
for trial_i = 1:opts.N_TRIALS
    fprintf('calculating mat for trial = %d \n', trial_i)
    tic
    trial = load([opts.analysis_folder opts.session '\' opts.trials{trial_i}]);
    trial = trial.(extractBefore(opts.trials{trial_i},'.'));
    trial = trial(1:trial_length, :,:);
    temp = zeros(length(opts.region_acronyms), trial_length);
    for region_i = 1:length(opts.region_acronyms)
        ROI = opts.region_acronyms{region_i};
        mask = (registered == (find(strcmp(opts.region_acronyms, ROI))*10000)/10000);
        mask = logical(mask);
        tmp_trial = zeros(1, trial_length);
        for time_i = 1:trial_length
            frame = trial(time_i, :, :);
            masked_frame = frame(mask);
            tmp_trial(time_i) = mean(masked_frame, 'omitnan');
%             tmp_trial(time_i) = nanmean(nonzeros(double(frame).*mask));
        end
        temp(region_i, :) = tmp_trial;
    end
    ROI_mat_loc(trial_i, :, :) = temp;
    toc
end
end_time = toc(start_time);
fprintf('ROI extraction took %f minutes \n', end_time/60)
savefiletitle = fullfile(opts.analysis_folder, opts.session, 'ROI_mat.mat');
save(savefiletitle, 'ROI_mat_loc');
clear all