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
%%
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
    opts.fps = double(25);
    opts.activeTrials = ones(1, opts.N_TRIALS);
    for i = 1:length(opts.stack_idx)
        temp = opts.stack_idx{i};
        temp = floor(temp/2);
        temp = unique(temp);
        opts.stack_idx{i} = temp;
    end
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
%     ROI_mat = load(fullfile(opts.analysis_folder, opts.session, 'ROI_mat_globalDFF.mat'));
    ROI_mat = load(fullfile(opts.analysis_folder, opts.session, 'ROI_mat.mat'));
    field = fieldnames(ROI_mat);
    ROI_mat = ROI_mat.(field{1});
catch
    error('No ROI mat found!');
end
if strcmp(opts.session, '240201_MG024_tactile__no_cam_MG') % special cases, make a function for this!
    opts = cutSession(opts, 450);
end
if strcmp(opts.session, '240124_MG024_tactile__no_cam_MG')
    opts = cutSession(opts, 300);
end
if strcmp(opts.session, '240125_MG024_tactile__no_cam_MG')
    opts = cutSession(opts, 350);
end
if strcmp(opts.session, '240126_MG024_tactile__no_cam_MG')
    opts = cutSession(opts, 300);
end
    
% calculate dFF
baseline_range = [-1.8 -0.8];
baseline_inds = round(double((opts.preStim+baseline_range)).*double(opts.fps));
% ROI_mat_dFF = ROI_mat;
% ROI_mat_dFF = zeros(size(ROI_mat));
% 
% for trial_i = 1:size(ROI_mat, 1)
%     for roi_i = 1:size(ROI_mat, 2)
%         trial_vector = squeeze(ROI_mat(trial_i, roi_i, :))';
%         f0 = nanmean(trial_vector(baseline_inds(1)+1:baseline_inds(2)));
%         ROI_mat_dFF(trial_i, roi_i, :) = (trial_vector-f0);
%     end
% end

ROI_mat_dFF = zeros(size(ROI_mat));
for trial_i = 1:size(ROI_mat, 1)
    for roi_i = 1:size(ROI_mat, 2)
        trial_vector = squeeze(ROI_mat(trial_i, roi_i, :))';
        f0 = nanmean(trial_vector(baseline_inds(1)+1:baseline_inds(2)));
        ROI_mat_dFF(trial_i, roi_i, :) = (trial_vector-f0)./f0;
    end
end
%% AUC
disp('Calculating AUC for selected ROIs for vs hit vs v/s hit')
stimulus = 'visual_and_somatosensory';
if contains(path_to_dataframe, 'Passive')
    outcome = 'NOT';
else
    outcome = 'H';
end
stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
outcome_inds = logical(strcmp(opts.outcome, outcome));
condition1_inds = stimulus_inds & outcome_inds;

if strcmp(opts.context, 'visual')
    stimulus = 'visual';
else
    stimulus = 'somatosensory';
end
if contains(path_to_dataframe, 'Passive')
    outcome = 'NOT';
else
    outcome = 'H';
end
stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
outcome_inds = logical(strcmp(opts.outcome, outcome));
condition2_inds = stimulus_inds & outcome_inds;

ROI_selection = opts.region_acronyms;
AUC_ROI = zeros(1, length(ROI_selection));
condition1_dff = ROI_mat_dFF(condition1_inds, :, :);
condition2_dff = ROI_mat_dFF(condition2_inds, :, :);
for roi = 1:length(ROI_selection)
    try
        AUC_ROI(roi) = AUC_ROI_dFF_v2(opts, ROI_selection{roi}, condition1_dff, condition2_dff);
    catch
        continue
    end
end
figure('Name', 'VS hit vs V/S hit');
tiledlayout(1, 2, 'TileSpacing', 'tight');
nexttile;
if contains(path_to_dataframe, 'Passive')
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual and somatosensory vs somatosensory');
elseif strcmp(opts.context, 'visual')
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual and somatosensory Hit vs visual Hit');
else
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual and somatosensory Hit vs somatosensory Hit');
end
axis off
colorbar

nexttile;
if contains(path_to_dataframe, 'Passive')
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual and somatosensory vs somatosensory');
elseif strcmp(opts.context, 'visual')
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual and somatosensory Hit vs visual Hit');
else
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual and somatosensory Hit vs somatosensory Hit');
end
set(gca, 'clim', [0.5 0.8]);
axis off
colorbar
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'AUC_vs_hit_vs_v-s_hit_allROI');
% saveas(gcf, [savefigtitle '.png'])
% savefig([savefigtitle '.fig'])

%%
disp('Calculating AUC for selected ROIs vs hit vs s/v fa')
ROI_selection = opts.region_acronyms;
AUC_ROI = zeros(1, length(ROI_selection));
stimulus = 'visual_and_somatosensory';
if contains(path_to_dataframe, 'Passive')
    outcome = 'NOT';
else
    outcome = 'H';
end
stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
outcome_inds = logical(strcmp(opts.outcome, outcome));
condition1_inds = stimulus_inds & outcome_inds;

if strcmp(opts.context, 'visual')
    stimulus = 'somatosensory';
else
    stimulus = 'visual';
end
if contains(path_to_dataframe, 'Passive')
    outcome = 'NOT';
else
    outcome = 'FA';
end
stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
outcome_inds = logical(strcmp(opts.outcome, outcome));
condition2_inds = stimulus_inds & outcome_inds;

ROI_selection = opts.region_acronyms;
AUC_ROI = zeros(1, length(ROI_selection));
condition1_dff = ROI_mat_dFF(condition1_inds, :, :);
condition2_dff = ROI_mat_dFF(condition2_inds, :, :);
for roi = 1:length(ROI_selection)
    try
        AUC_ROI(roi) = AUC_ROI_dFF_v2(opts, ROI_selection{roi}, condition1_dff, condition2_dff);
    catch
        continue
    end
end
figure('Name', 'VS hit vs V/S fa');
tiledlayout(1, 2, 'TileSpacing', 'tight');
nexttile;
if contains(path_to_dataframe, 'Passive')
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual and somatosensory vs visual');
elseif strcmp(opts.context, 'visual') 
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual and somatosensory Hit vs somatosenosory FA');
else
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual and somatosensory Hit vs visual FA');
end
axis off
colorbar

nexttile;
if contains(path_to_dataframe, 'Passive')
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual and somatosensory vs visual');
elseif strcmp(opts.context, 'visual') 
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual and somatosensory Hit vs somatosenosory FA');
else
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual and somatosensory Hit vs visual FA');
end
set(gca, 'clim', [0.5 0.8]);
axis off
colorbar
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'AUC_vs_hit_vs_v-s_fa_allROI');
% saveas(gcf, [savefigtitle '.png'])
% savefig([savefigtitle '.fig'])
%%
disp('Calculating AUC for selected ROIs vs hit vs none fa')
ROI_selection = opts.region_acronyms;
AUC_ROI = zeros(1, length(ROI_selection));
stimulus = 'visual_and_somatosensory';
if contains(path_to_dataframe, 'Passive')
    outcome = 'NOT';
else
    outcome = 'H';
end
stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
outcome_inds = logical(strcmp(opts.outcome, outcome));
condition1_inds = stimulus_inds & outcome_inds;


stimulus = 'none';
if contains(path_to_dataframe, 'Passive')
    outcome = 'NOT';
else
    outcome = 'FA';
end
stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
outcome_inds = logical(strcmp(opts.outcome, outcome));
condition2_inds = stimulus_inds & outcome_inds;

ROI_selection = opts.region_acronyms;
AUC_ROI = zeros(1, length(ROI_selection));
condition1_dff = ROI_mat_dFF(condition1_inds, :, :);
condition2_dff = ROI_mat_dFF(condition2_inds, :, :);
for roi = 1:length(ROI_selection)
    try
        AUC_ROI(roi) = AUC_ROI_dFF_v2(opts, ROI_selection{roi}, condition1_dff, condition2_dff);
    catch
        continue
    end
end
figure('Name', 'VS hit vs V/S fa');
tiledlayout(1, 2, 'TileSpacing', 'tight');
nexttile;
if contains(path_to_dataframe, 'Passive')
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual and somatosensory vs none');
elseif strcmp(opts.context, 'visual')
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual and somatosensory Hit vs none FA');
else
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual and somatosensory Hit vs none FA');
end
axis off
colorbar

nexttile;
if contains(path_to_dataframe, 'Passive')
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual and somatosensory vs none');
elseif strcmp(opts.context, 'visual')
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual and somatosensory Hit vs none FA');
else
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual and somatosensory Hit vs none FA');
end
set(gca, 'clim', [0.5 0.8]);
axis off
colorbar
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'AUC_vs_hit_vs_none_fa_allROI');
% saveas(gcf, [savefigtitle '.png'])
% savefig([savefigtitle '.fig'])
%%
disp('Calculating AUC for selected ROIs v hit vs none fa')
if strcmp(opts.context, 'visual')
    stimulus = 'visual';
else
    stimulus = 'somatosensory';
end
if contains(path_to_dataframe, 'Passive')
    outcome = 'NOT';
else
    outcome = 'H';
end
stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
outcome_inds = logical(strcmp(opts.outcome, outcome));
condition1_inds = stimulus_inds & outcome_inds;

stimulus = 'none';
if contains(path_to_dataframe, 'Passive')
    outcome = 'NOT';
else
    outcome = 'FA';
end
stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
outcome_inds = logical(strcmp(opts.outcome, outcome));
condition2_inds = stimulus_inds & outcome_inds;

ROI_selection = opts.region_acronyms;
AUC_ROI = zeros(1, length(ROI_selection));
condition1_dff = ROI_mat_dFF(condition1_inds, :, :);
condition2_dff = ROI_mat_dFF(condition2_inds, :, :);
for roi = 1:length(ROI_selection)
    try
        AUC_ROI(roi) = AUC_ROI_dFF_v2(opts, ROI_selection{roi}, condition1_dff, condition2_dff);
    catch
        continue
    end
end
figure('Name', 'V/S hit vs none fa');
tiledlayout(1, 2, 'TileSpacing', 'tight');
nexttile;
if contains(path_to_dataframe, 'Passive')
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Somatosensory vs none');
elseif strcmp(opts.context, 'visual')
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual Hit vs none FA');
else
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Somatosensory Hit vs none FA');
end

axis off
colorbar

nexttile;
if contains(path_to_dataframe, 'Passive')
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Somatosensory vs none');
elseif strcmp(opts.context, 'visual')
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual Hit vs none FA');
else
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Somatosensory Hit vs none FA');
end
set(gca, 'clim', [0.5 0.8]);
axis off
colorbar
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'AUC_v-s_hit_vs_none_fa_allROI');
% saveas(gcf, [savefigtitle '.png'])
% savefig([savefigtitle '.fig'])

%%
disp('Calculating AUC for selected ROIs v fa vs none fa')
if strcmp(opts.context, 'visual')
    stimulus = 'somatosensory';
else
    stimulus = 'visual';
end
if contains(path_to_dataframe, 'Passive')
    outcome = 'NOT';
else
    outcome = 'FA';
end
stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
outcome_inds = logical(strcmp(opts.outcome, outcome));
condition1_inds = stimulus_inds & outcome_inds;

stimulus = 'none';
if contains(path_to_dataframe, 'Passive')
    outcome = 'NOT';
else
    outcome = 'FA';
end
stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
outcome_inds = logical(strcmp(opts.outcome, outcome));
condition2_inds = stimulus_inds & outcome_inds;

ROI_selection = opts.region_acronyms;
AUC_ROI = zeros(1, length(ROI_selection));
condition1_dff = ROI_mat_dFF(condition1_inds, :, :);
condition2_dff = ROI_mat_dFF(condition2_inds, :, :);
for roi = 1:length(ROI_selection)
    try
        AUC_ROI(roi) = AUC_ROI_dFF_v2(opts, ROI_selection{roi}, condition1_dff, condition2_dff);
    catch
        continue
    end
end
figure('Name', 'V/S hit vs none fa');
tiledlayout(1, 2, 'TileSpacing', 'tight');
nexttile;
if contains(path_to_dataframe, 'Passive')
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual vs none');
elseif strcmp(opts.context, 'visual')
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Somatosensory FA vs none FA');
else
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual FA vs none FA');
end
axis off
colorbar

nexttile;
if contains(path_to_dataframe, 'Passive')
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual vs none');
elseif strcmp(opts.context, 'visual')
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Somatosensory FA vs none FA');
else
    [~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual FA vs none FA');
end
set(gca, 'clim', [0.5 0.8]);
axis off
colorbar
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'AUC_v-s_fa_vs_none_fa_allROI');
% saveas(gcf, [savefigtitle '.png'])
% savefig([savefigtitle '.fig'])