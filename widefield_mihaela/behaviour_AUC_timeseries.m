visual_sessions = {'231211_MG022_smooth_monocular__no_cam_MG', '231212_MG022_smooth_monocular__no_cam_MG', '231213_MG022_smooth_monocular__no_cam_MG', '231219_MG024_smooth_monocular__no_cam_MG', '240111_MG024__no_cam_MG', '240112_MG024__no_cam_MG'};
tactile_sessions = {'231220_MG022_smooth_monocular_tactileCR__no_cam_MG', '240111_MG022_tactile__no_cam_MG', '240117_MG022_tactile__no_cam_MG', '240123_MG024_tactile__no_cam_MG','240124_MG024_tactile__no_cam_MG','240125_MG024_tactile__no_cam_MG', '240129_MG024_tactile__no_cam_MG', '240131_MG024_tactile__no_cam_MG', '240201_MG024_tactile__no_cam_MG'};
% tactile_sessions = {'231220_MG022_smooth_monocular_tactileCR__no_cam_MG', '240111_MG022_tactile__no_cam_MG', '240117_MG022_tactile__no_cam_MG', '240123_MG024_tactile__no_cam_MG','240124_MG024_tactile__no_cam_MG','240125_MG024_tactile__no_cam_MG', '240129_MG024_tactile__no_cam_MG'};
passive_sessions = {'231114_MG022_2x_Passive__no_cam_MG', '231114_MG024_2x_Passive__no_cam_MG'};

analysis_folder = 'E:\data\analysis';
region_acronyms = load(fullfile(analysis_folder, '240201_MG024_tactile__no_cam_MG', 'registered_map.mat')).region_acronyms;
ROIs_interest = {'VISp', 'VISam', 'VISpm', 'VISa', 'VISrl', 'VISal', 'VISl', 'SSp-bfd', 'SSp-ll', 'SSp-ul', 'SSp-n', 'SSp-m', 'MOp', 'RSPv', 'RSPd'};
% ROIs_interest = region_acronyms;
ROI_inds = find(cellfun(@(c) any(strcmp(c, ROIs_interest)), region_acronyms, 'UniformOutput', true));

opts_visual = cell(1, length(visual_sessions));
opts_tactile = cell(1, length(tactile_sessions));

AUC_vs_hit_s_fa = nan(length(visual_sessions), length(region_acronyms));
AUC_vs_hit_v_hit = nan(length(visual_sessions), length(region_acronyms));
AUC_v_hit_none_fa = nan(length(visual_sessions), length(region_acronyms));
AUC_vs_hit_vs_none_fa_visual = nan(length(visual_sessions), length(region_acronyms));
%%
figure('Name', 'Counts per category')
for vis_session_i = 1:length(visual_sessions)
    opts_visual{vis_session_i} = load(fullfile(analysis_folder, visual_sessions{vis_session_i}, '\behaviour_imaging_synched.mat'));
    opts_visual{vis_session_i}.N_TRIALS = length(opts_visual{vis_session_i}.stimulus);
    opts_visual{vis_session_i}.trials = cell(1, opts_visual{vis_session_i}.N_TRIALS);
    opts_visual{vis_session_i}.imgSize = [512,512];
    opts_visual{vis_session_i} = getPreStim(opts_visual{vis_session_i});
    opts_visual{vis_session_i} = getStimDuration(opts_visual{vis_session_i});
    opts_visual{vis_session_i} = getActiveTrials(opts_visual{vis_session_i}, 20); % window_size = 20
    opts_visual{vis_session_i}.region_acronyms = region_acronyms;
    try
        opts_visual{vis_session_i}.fps = double(opts_visual{vis_session_i}.fps);
    catch
        opts_visual{vis_session_i}.fps = double(25);
    end
    opts_visual{vis_session_i}.stimStartFrame = round(opts_visual{vis_session_i}.preStim*opts_visual{vis_session_i}.fps);
    timeFromStimOnset = 0.5;
    try
        licks_stim = arrayfun(@(x) sum((opts_visual{vis_session_i}.licks{x} >= opts_visual{vis_session_i}.trial_timing{x}.photoindicator-round(0.2*opts_visual{vis_session_i}.fps)) & (opts_visual{vis_session_i}.licks{x} <=opts_visual{vis_session_i}.trial_timing{x}.photoindicator + timeFromStimOnset)), 1:length(opts_visual{vis_session_i}.licks));
    catch
        licks_stim = arrayfun(@(x) sum((opts_visual{vis_session_i}.licks{x} >= opts_visual{vis_session_i}.trial_timing{x}.sending_stim-round(0.2*opts_visual{vis_session_i}.fps)) & (opts_visual{vis_session_i}.licks{x} <=opts_visual{vis_session_i}.trial_timing{x}.sending_stim + timeFromStimOnset)), 1:length(opts_visual{vis_session_i}.licks));
    end
    n_vis_hit = sum(strcmp(opts_visual{vis_session_i}.outcome, 'H') & strcmp(opts_visual{vis_session_i}.stimulus, 'visual') & opts_visual{vis_session_i}.activeTrials);
    n_vs_hit = sum(strcmp(opts_visual{vis_session_i}.outcome, 'H') & strcmp(opts_visual{vis_session_i}.stimulus, 'visual_and_somatosensory')& opts_visual{vis_session_i}.activeTrials);
    n_vis_miss = sum(strcmp(opts_visual{vis_session_i}.outcome, 'M') & strcmp(opts_visual{vis_session_i}.stimulus, 'visual')& opts_visual{vis_session_i}.activeTrials);
    n_vs_miss = sum(strcmp(opts_visual{vis_session_i}.outcome, 'M') & strcmp(opts_visual{vis_session_i}.stimulus, 'visual_and_somatosensory')& opts_visual{vis_session_i}.activeTrials);
    n_none_cr = sum(strcmp(opts_visual{vis_session_i}.outcome, 'CR') & strcmp(opts_visual{vis_session_i}.stimulus, 'none')& opts_visual{vis_session_i}.activeTrials);
    n_none_fa = sum(strcmp(opts_visual{vis_session_i}.outcome, 'FA') & strcmp(opts_visual{vis_session_i}.stimulus, 'none')& opts_visual{vis_session_i}.activeTrials);
    n_s_cr = sum(strcmp(opts_visual{vis_session_i}.outcome, 'CR') & strcmp(opts_visual{vis_session_i}.stimulus, 'somatosensory')& opts_visual{vis_session_i}.activeTrials);
    n_s_fa = sum(strcmp(opts_visual{vis_session_i}.outcome, 'FA') & strcmp(opts_visual{vis_session_i}.stimulus, 'somatosensory')& opts_visual{vis_session_i}.activeTrials);
   
    x_labels = categorical({'V Hit', 'V Miss', 'VS Hit', 'VS Miss', 'None FA', 'None CR', 'S FA', 'S CR'});
    x_labels = reordercats(x_labels,{'V Hit', 'V Miss', 'VS Hit', 'VS Miss', 'None FA', 'None CR', 'S FA', 'S CR'});
    y = [n_vis_hit, n_vis_miss, n_vs_hit, n_vs_miss, n_none_fa, n_none_cr, n_s_fa, n_s_cr];
    colors = [50, 50, 168; 50, 50, 168; 230, 211, 5; 230, 211, 5; 181, 35, 22; 181, 35, 22;7, 242, 227;7, 242, 227]/255;
    a = split(visual_sessions{vis_session_i}, '_');
    title_name = [a{1} ' ' a{2}];
    subplot(2,length(visual_sessions), vis_session_i)
    b = bar(x_labels, y, 'Facecolor', 'Flat');
    xtips1 = b.XEndPoints;
    ytips1 = b.YEndPoints;
    labels1 = string(b.YData);
    text(xtips1,ytips1,labels1,'HorizontalAlignment','center',...
        'VerticalAlignment','bottom');
    ylim([0 max(b.YData)+20]);
    b.CData = colors;
    title(title_name);

    subplot(2,length(visual_sessions), vis_session_i+length(visual_sessions))
    nolick_trials = licks_stim==0;
    n_vis_hit = sum(strcmp(opts_visual{vis_session_i}.outcome, 'H') & strcmp(opts_visual{vis_session_i}.stimulus, 'visual') & opts_visual{vis_session_i}.activeTrials & nolick_trials);
    n_vs_hit = sum(strcmp(opts_visual{vis_session_i}.outcome, 'H') & strcmp(opts_visual{vis_session_i}.stimulus, 'visual_and_somatosensory') & opts_visual{vis_session_i}.activeTrials & nolick_trials);
    n_vis_miss = sum(strcmp(opts_visual{vis_session_i}.outcome, 'M') & strcmp(opts_visual{vis_session_i}.stimulus, 'visual') & opts_visual{vis_session_i}.activeTrials & nolick_trials);
    n_vs_miss = sum(strcmp(opts_visual{vis_session_i}.outcome, 'M') & strcmp(opts_visual{vis_session_i}.stimulus, 'visual_and_somatosensory') & opts_visual{vis_session_i}.activeTrials & nolick_trials);
    n_none_cr = sum(strcmp(opts_visual{vis_session_i}.outcome, 'CR') & strcmp(opts_visual{vis_session_i}.stimulus, 'none') & opts_visual{vis_session_i}.activeTrials & nolick_trials);
    n_none_fa = sum(strcmp(opts_visual{vis_session_i}.outcome, 'FA') & strcmp(opts_visual{vis_session_i}.stimulus, 'none') & opts_visual{vis_session_i}.activeTrials & nolick_trials);
    n_s_cr = sum(strcmp(opts_visual{vis_session_i}.outcome, 'CR') & strcmp(opts_visual{vis_session_i}.stimulus, 'somatosensory') & opts_visual{vis_session_i}.activeTrials & nolick_trials);
    n_s_fa = sum(strcmp(opts_visual{vis_session_i}.outcome, 'FA') & strcmp(opts_visual{vis_session_i}.stimulus, 'somatosensory') & opts_visual{vis_session_i}.activeTrials & nolick_trials);
    y = [n_vis_hit, n_vis_miss, n_vs_hit, n_vs_miss, n_none_fa, n_none_cr, n_s_fa, n_s_cr];
    b = bar(x_labels, y, 'Facecolor', 'Flat');
    xtips1 = b.XEndPoints;
    ytips1 = b.YEndPoints;
    labels1 = string(b.YData);
    text(xtips1,ytips1,labels1,'HorizontalAlignment','center',...
        'VerticalAlignment','bottom');
    ylim([0 max(b.YData)+20]);
    b.CData = colors;
    title('no licks -200ms to 500ms');

end

%% tactile
figure('Name', 'Counts per category tactile')
AUC_vs_hit_s_hit = nan(length(tactile_sessions), length(region_acronyms));
AUC_vs_hit_v_fa = nan(length(tactile_sessions), length(region_acronyms));
AUC_s_hit_none_fa = nan(length(tactile_sessions), length(region_acronyms));
AUC_vs_hit_vs_none_fa_tactile = nan(length(tactile_sessions), length(region_acronyms));
% load selected visual sessions and compute dFF
for tact_session_i = 1:length(tactile_sessions)
    opts_tactile{tact_session_i} = load(fullfile(analysis_folder, tactile_sessions{tact_session_i}, '\behaviour_imaging_synched.mat'));
    opts_tactile{tact_session_i}.N_TRIALS = length(opts_tactile{tact_session_i}.stimulus);
    opts_tactile{tact_session_i}.trials = cell(1, opts_tactile{tact_session_i}.N_TRIALS);
    opts_tactile{tact_session_i}.imgSize = [512,512];
    opts_tactile{tact_session_i} = getPreStim(opts_tactile{tact_session_i});
    opts_tactile{tact_session_i} = getStimDuration(opts_tactile{tact_session_i});
    opts_tactile{tact_session_i} = getActiveTrials(opts_tactile{tact_session_i}, 20); % window_size = 20
    opts_tactile{tact_session_i}.region_acronyms = region_acronyms;
    try
        opts_tactile{tact_session_i}.fps = double(opts_tactile{tact_session_i}.fps);
    catch
        opts_tactile{tact_session_i}.fps = double(25);
    end
    opts_tactile{tact_session_i}.stimStartFrame = round(opts_tactile{tact_session_i}.preStim*opts_tactile{tact_session_i}.fps);
    if strcmp(tactile_sessions{tact_session_i}, '240201_MG024_tactile__no_cam_MG') % special cases, make a function for this!
        opts_tactile{tact_session_i} = cutSession(opts_tactile{tact_session_i}, 450);
    end
    if strcmp(tactile_sessions{tact_session_i}, '240124_MG024_tactile__no_cam_MG')
        opts_tactile{tact_session_i} = cutSession(opts_tactile{tact_session_i}, 300);
    end
    if strcmp(tactile_sessions{tact_session_i}, '240125_MG024_tactile__no_cam_MG')
        opts_tactile{tact_session_i} = cutSession(opts_tactile{tact_session_i}, 350);
    end
    if strcmp(tactile_sessions{tact_session_i}, '240126_MG024_tactile__no_cam_MG')
        opts_tactile{tact_session_i} = cutSession(opts_tactile{tact_session_i}, 300);
    end
    timeFromStimOnset = 0.5;
    try
        licks_stim = arrayfun(@(x) sum((opts_tactile{tact_session_i}.licks{x} >= opts_tactile{tact_session_i}.trial_timing{x}.photoindicator-round(0*opts_vtactile{tact_session_i}.fps)) & (opts_tactile{tact_session_i}.licks{x} <=opts_tactile{tact_session_i}.trial_timing{x}.photoindicator + timeFromStimOnset)), 1:length(opts_tactile{tact_session_i}.licks));
    catch
        licks_stim = arrayfun(@(x) sum((opts_tactile{tact_session_i}.licks{x} >= opts_tactile{tact_session_i}.trial_timing{x}.sending_stim-round(0*opts_tactile{tact_session_i}.fps)) & (opts_tactile{tact_session_i}.licks{x} <=opts_tactile{tact_session_i}.trial_timing{x}.sending_stim + timeFromStimOnset)), 1:length(opts_tactile{tact_session_i}.licks));
    end
    n_vis_fa = sum(strcmp(opts_tactile{tact_session_i}.outcome, 'FA') & strcmp(opts_tactile{tact_session_i}.stimulus, 'visual') & opts_tactile{tact_session_i}.activeTrials);
    n_vs_hit = sum(strcmp(opts_tactile{tact_session_i}.outcome, 'H') & strcmp(opts_tactile{tact_session_i}.stimulus, 'visual_and_somatosensory')& opts_tactile{tact_session_i}.activeTrials);
    n_vis_cr = sum(strcmp(opts_tactile{tact_session_i}.outcome, 'CR') & strcmp(opts_tactile{tact_session_i}.stimulus, 'visual')& opts_tactile{tact_session_i}.activeTrials);
    n_vs_miss = sum(strcmp(opts_tactile{tact_session_i}.outcome, 'M') & strcmp(opts_tactile{tact_session_i}.stimulus, 'visual_and_somatosensory')& opts_tactile{tact_session_i}.activeTrials);
    n_none_cr = sum(strcmp(opts_tactile{tact_session_i}.outcome, 'CR') & strcmp(opts_tactile{tact_session_i}.stimulus, 'none')& opts_tactile{tact_session_i}.activeTrials);
    n_none_fa = sum(strcmp(opts_tactile{tact_session_i}.outcome, 'FA') & strcmp(opts_tactile{tact_session_i}.stimulus, 'none')& opts_tactile{tact_session_i}.activeTrials);
    n_s_miss = sum(strcmp(opts_tactile{tact_session_i}.outcome, 'M') & strcmp(opts_tactile{tact_session_i}.stimulus, 'somatosensory')& opts_tactile{tact_session_i}.activeTrials);
    n_s_hit = sum(strcmp(opts_tactile{tact_session_i}.outcome, 'H') & strcmp(opts_tactile{tact_session_i}.stimulus, 'somatosensory')& opts_tactile{tact_session_i}.activeTrials);
   
    x_labels = categorical({'V FA', 'V CR', 'VS Hit', 'VS Miss', 'None FA', 'None CR', 'S Hit', 'S Miss'});
    x_labels = reordercats(x_labels,{'V FA', 'V CR', 'VS Hit', 'VS Miss', 'None FA', 'None CR', 'S Hit', 'S Miss'});
    y = [n_vis_fa, n_vis_cr, n_vs_hit, n_vs_miss, n_none_fa, n_none_cr, n_s_hit, n_s_miss];
    colors = [50, 50, 168; 50, 50, 168; 230, 211, 5; 230, 211, 5; 181, 35, 22; 181, 35, 22;7, 242, 227;7, 242, 227]/255;
    a = split(tactile_sessions{tact_session_i}, '_');
    title_name = [a{1} ' ' a{2}];
    subplot(2,length(tactile_sessions), tact_session_i)
    b = bar(x_labels, y, 'Facecolor', 'Flat');
    xtips1 = b.XEndPoints;
    ytips1 = b.YEndPoints;
    labels1 = string(b.YData);
    text(xtips1,ytips1,labels1,'HorizontalAlignment','center',...
        'VerticalAlignment','bottom');
    ylim([0 max(b.YData)+20]);
    b.CData = colors;
    title(title_name);

    subplot(2,length(tactile_sessions), tact_session_i+length(tactile_sessions))
    nolick_trials = licks_stim==0;
    n_vis_fa = sum(strcmp(opts_tactile{tact_session_i}.outcome, 'FA') & strcmp(opts_tactile{tact_session_i}.stimulus, 'visual') & opts_tactile{tact_session_i}.activeTrials & nolick_trials);
    n_vs_hit = sum(strcmp(opts_tactile{tact_session_i}.outcome, 'H') & strcmp(opts_tactile{tact_session_i}.stimulus, 'visual_and_somatosensory')& opts_tactile{tact_session_i}.activeTrials & nolick_trials);
    n_vis_cr = sum(strcmp(opts_tactile{tact_session_i}.outcome, 'CR') & strcmp(opts_tactile{tact_session_i}.stimulus, 'visual')& opts_tactile{tact_session_i}.activeTrials & nolick_trials);
    n_vs_miss = sum(strcmp(opts_tactile{tact_session_i}.outcome, 'M') & strcmp(opts_tactile{tact_session_i}.stimulus, 'visual_and_somatosensory')& opts_tactile{tact_session_i}.activeTrials & nolick_trials);
    n_none_cr = sum(strcmp(opts_tactile{tact_session_i}.outcome, 'CR') & strcmp(opts_tactile{tact_session_i}.stimulus, 'none')& opts_tactile{tact_session_i}.activeTrials & nolick_trials);
    n_none_fa = sum(strcmp(opts_tactile{tact_session_i}.outcome, 'FA') & strcmp(opts_tactile{tact_session_i}.stimulus, 'none')& opts_tactile{tact_session_i}.activeTrials & nolick_trials);
    n_s_miss = sum(strcmp(opts_tactile{tact_session_i}.outcome, 'M') & strcmp(opts_tactile{tact_session_i}.stimulus, 'somatosensory')& opts_tactile{tact_session_i}.activeTrials & nolick_trials);
    n_s_hit = sum(strcmp(opts_tactile{tact_session_i}.outcome, 'H') & strcmp(opts_tactile{tact_session_i}.stimulus, 'somatosensory')& opts_tactile{tact_session_i}.activeTrials & nolick_trials);
    y = [n_vis_fa, n_vis_cr, n_vs_hit, n_vs_miss, n_none_fa, n_none_cr, n_s_hit, n_s_miss];
    b = bar(x_labels, y, 'Facecolor', 'Flat');
    xtips1 = b.XEndPoints;
    ytips1 = b.YEndPoints;
    labels1 = string(b.YData);
    text(xtips1,ytips1,labels1,'HorizontalAlignment','center',...
        'VerticalAlignment','bottom');
    ylim([0 max(b.YData)+20]);
    b.CData = colors;
    title('0 to 500ms');
end
%% load a session
path_to_dataframe = uigetdir('E:\data\analysis\');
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
opts = getActiveTrials(opts, 20); % window_size = 20
if contains(path_to_dataframe, '231114')
    opts.activeTrials = ones(1, opts.N_TRIALS);
    for i = 1:length(opts.stack_idx)
        temp = opts.stack_idx{i};
        temp = floor(temp/2);
        temp = unique(temp);
        opts.stack_idx{i} = temp;
    end
    opts.fps = double(25);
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
catch
    warning('Registered map is missing');
end

try
%     ROI_mat = load(fullfile(opts.analysis_folder, opts.session, 'ROI_mat.mat'));
    ROI_mat = load((fullfile(opts.analysis_folder, opts.session, 'ROI_mat_globalDFF.mat')));
    field = fieldnames(ROI_mat);
    ROI_mat = ROI_mat.(field{1});
    ROI_mat_dFF = zeros(size(ROI_mat));
    baseline_range = [-1.8 -0.8];
    baseline_inds = round(double((opts.preStim+baseline_range)).*double(opts.fps));
    for trial_i = 1:size(ROI_mat, 1)
        for roi_i = 1:size(ROI_mat, 2)
            trial_vector = squeeze(ROI_mat(trial_i, roi_i, :))';
            f0 = nanmean(trial_vector(baseline_inds(1)+1:baseline_inds(2)));
            ROI_mat_dFF(trial_i, roi_i, :) = (trial_vector-f0);
        end
    end
%     for trial_i = 1:size(ROI_mat, 1)
%         for roi_i = 1:size(ROI_mat, 2)
%             trial_vector = squeeze(ROI_mat(trial_i, roi_i, :))';
%             f0 = nanmean(trial_vector(baseline_inds(1)+1:baseline_inds(2)));
%             ROI_mat_dFF(trial_i, roi_i, :) = (trial_vector-f0)./f0;
%         end
%     end
catch
    error('No ROI mat found!');
end
if strcmp(opts.session, '240201_MG024_tactile__no_cam_MG') % special cases, make a function for this!
    opts = cutSession(opts, 450);
    ROI_mat_dFF = ROI_mat_dFF(1:450, :, :);
end
if strcmp(opts.session, '240124_MG024_tactile__no_cam_MG')
    opts = cutSession(opts, 300);
    ROI_mat_dFF = ROI_mat_dFF(1:300, :, :);
end
if strcmp(opts.session, '240125_MG024_tactile__no_cam_MG')
    opts = cutSession(opts, 350);
    ROI_mat_dFF = ROI_mat_dFF(1:350, :, :);
end
if strcmp(opts.session, '240126_MG024_tactile__no_cam_MG')
    opts = cutSession(opts, 300);
    ROI_mat_dFF = ROI_mat_dFF(1:300, :, :);
end
%%
timeFromStimOnset = 0.5;
timeBeforeStimOnset = 0.2;
if ~contains(path_to_dataframe, 'Passive')
    try
        licks_stim = arrayfun(@(x) sum((opts.licks{x} >= opts.trial_timing{x}.photoindicator-round(timeBeforeStimOnset*opts.fps)) & (opts.licks{x} <=opts.trial_timing{x}.photoindicator + timeFromStimOnset)), 1:length(opts.licks));
    catch
        licks_stim = arrayfun(@(x) sum((opts.licks{x} >= opts.trial_timing{x}.sending_stim-round(timeBeforeStimOnset*opts.fps)) & (opts.licks{x} <=opts.trial_timing{x}.sending_stim + timeFromStimOnset)), 1:length(opts.licks));
    end
    nolick_trials = licks_stim == 0;
else
    nolick_trials = ones(1, opts.N_TRIALS);
end
condition1_inds = strcmp(opts.stimulus, 'somatosensory') & opts.activeTrials & nolick_trials;
condition2_inds = strcmp(opts.stimulus, 'visual_and_somatosensory') & opts.activeTrials & nolick_trials;
ROI_selection = opts.region_acronyms;
timepoints = -0.2:0.1:0.5;
pre_stim = [-0.8, -0.6];
pre_stage = [-0.6, -0.4];
pre_stim_inds = (opts.stimStartFrame+round(pre_stim(1)*opts.fps)):(opts.stimStartFrame+round(pre_stim(2)*opts.fps));
pre_stage_inds = (opts.stimStartFrame+round(pre_stage(1)*opts.fps)):(opts.stimStartFrame+round(pre_stage(2)*opts.fps));
AUC_ROI = zeros(length(timepoints)-1+2, length(ROI_selection));
for roi = 1:length(ROI_selection)
    try
        condition1_dff = ROI_mat_dFF(condition1_inds, :, pre_stim_inds);
        condition2_dff = ROI_mat_dFF(condition2_inds, :, pre_stim_inds);
        AUC_ROI(1, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, condition1_dff, condition2_dff);
        condition1_dff = ROI_mat_dFF(condition1_inds, :, pre_stage_inds);
        condition2_dff = ROI_mat_dFF(condition2_inds, :, pre_stage_inds);
        AUC_ROI(2, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, condition1_dff, condition2_dff);
    catch
        continue
    end
end

for time_i = 1:length(timepoints)-1
    time_inds = (opts.stimStartFrame + round(timepoints(time_i)*opts.fps)):(opts.stimStartFrame + round(timepoints(time_i+1)*opts.fps));
    condition1_dff = ROI_mat_dFF(condition1_inds, :, time_inds);
    condition2_dff = ROI_mat_dFF(condition2_inds, :, time_inds);
    for roi = 1:length(ROI_selection)
        try
            AUC_ROI(time_i+2, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, condition1_dff, condition2_dff);
        catch
            continue
        end
    end
end
fig = figure('Name', 'VS vs V');
tt = tiledlayout(1, size(AUC_ROI,1), 'TileSpacing', 'none');
fig.WindowState = 'maximized';
titles_tiles = {'-0.8:-0.6s','-0.6:-0.4s','-150ms', '-50ms', '50ms', '150ms', '250ms', '350ms', '450ms'};
for i = 1:size(AUC_ROI,1)
    nexttile;
    [~] = plotAUC(opts, ROI_selection, AUC_ROI(i, :), '');
    axis off
    set(gca, 'clim', [0.5 0.8]);
    colorbar off
    title(titles_tiles{i});
end
% sgtitle('Visual vs Visual and Somatosensory')
colorbar
%%
baseline = [-1.8, -0.8]; % time in seconds relative to stimulus onset, used for dF/F calculation
condition1 = loadTrials(opts,'somatosensory', 'NOT');

% dF/F0 = (F - F0)/F0, where F is the raw signal and F0 is an average of a baseline
% (before the stimulus). dF/F is calculated per trial

dFF_condition1 = calculateDFF(condition1, baseline, opts, false, true, 'none', false);
condition2 = loadTrials(opts,'none', 'NOT');
dFF_condition2 = calculateDFF(condition2, baseline, opts, false, true, 'none', false);
%%
mask = opts.outline;
rectout = cropByBrainMask(mask);
% outline_map = imcrop(opts.outline_map, rectout);
outline_map = opts.outline_map;
timepoints = [0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9];
titles_montage = {'50ms', '150ms', '250ms', '350ms', '450ms', '550ms', '650ms', '750ms', '850ms'};
fig = figure('Name', 'dFF session 1');
tt = tiledlayout(2, length(timepoints)-1, 'TileSpacing', 'none');
fig.WindowState = 'maximized';

montage_condition1 = zeros(size(dFF_condition1,1), size(dFF_condition1, 2), length(timepoints)-1);
montage_condition2 = zeros(size(dFF_condition2, 1), size(dFF_condition2, 2), length(timepoints)-1);
for i = 1:length(timepoints)-1
    montage_condition1(:,:, i) = mean(dFF_condition1(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan');
    montage_condition2(:,:, i) = mean(dFF_condition2(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan');
end

cmap = colormap_BlueWhiteRed();
color_limit = [-0.003, 0.003]; % explore the effect of this on the plot
for i = 1:length(timepoints)-1
    subaxis(2,length(timepoints)-1,i, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(rot90(squeeze(montage_condition1(:,:,i)).*outline_map, -1));
    colormap(cmap);
    set(gca, 'clim', color_limit);
    axis off
%     title(titles_montage{i});
    title(num2str(i))
    daspect([1 1 1])

    subaxis(2,length(timepoints)-1,i+length(timepoints)-1, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(rot90(squeeze(montage_condition2(:,:,i)).*outline_map, -1));
    colormap(cmap);
    set(gca, 'clim', color_limit);
    axis off
%     title(titles_montage{i});
    title(num2str(i+length(timepoints)-1))
    daspect([1 1 1])
end
h = axes(fig,'visible','off'); 
c = colorbar(h,'Position',[0.93 0.168 0.022 0.7]);  % attach colorbar to h
colormap(c,cmap)
caxis(h, color_limit); 
sgtitle('TOP - somatosensory, bottom - none')
