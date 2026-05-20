current_folder = mfilename('fullpath');
if contains(current_folder,'LiveEditorEvaluationHelper')
    current_folder = matlab.desktop.editor.getActiveFilename;
end
disp(current_folder);
current_folder = fileparts(current_folder);
cd(current_folder)
disp(current_folder);
root_folder = fileparts(current_folder);
addpath(genpath(root_folder));
%
% select recording session folder to be mapped (runs in about 15 min)
session_dir = uigetdir('E:\data\1photon\raw\'); % session + run, merging multiple runs is not yet supported
analysis_folder = 'E:\data\analysis';
session_parts = split(session_dir, '\');
session_name = session_parts{end-1};
both_hemispheres = false;
rotate = false;
% checks if there is behaviour and/or alignment data ready
if isfile(fullfile(analysis_folder, session_name, 'behaviour_imaging_synched.mat'))
    disp('Loading behavioral components from the rigs sensors');
    opts = load(fullfile(analysis_folder, session_name, 'behaviour_imaging_synched.mat'));
    if isfile(fullfile(analysis_folder, session_name, '\registered_map_bothHS.mat'))
        atlas = load(fullfile(analysis_folder, session_name, '\registered_map_bothHS.mat'));
        opts.registered = atlas.registered;
        opts.region_acronyms = atlas.region_acronyms;
        outline = opts.registered;
        outline(find(opts.registered)) = 1;
        opts.outline = outline;
        opts.rectout = cropByBrainMask(opts.outline);
        both_hemispheres = true;
    elseif isfile(fullfile(analysis_folder, session_name, '\registered_map.mat'))
        disp('Single hemisphere registration present, continuing to work on one hemishephere');
        keyboard;
        atlas = load(fullfile(analysis_folder, session_name, '\registered_map.mat'));
        opts.registered = atlas.registered;
        opts.region_acronyms = atlas.region_acronyms;
    else
        disp('No atlas aligned for this session yet, you will be prompted to manually select cortex ROI via imcrop');
    end
else
    disp('No behavioral variables have been extracted!');
end
try
    opts.N_TRIALS = sum((~cellfun(@isempty, opts.stack_idx))&logical(opts.imaged));
catch
    opts.N_TRIALS = min(sum(~cellfun(@isempty, opts.stack_idx)), sum(opts.imaged));
end
opts = getPreStim(opts);
opts = getStimDuration(opts);
opts = getActiveTrials(opts, 20); % window_size = 20
if ~isfield(opts, 'fps')
    timing = opts.trial_timing{1}.trial_end-opts.trial_timing{1}.pre_stim;
    n_frames = opts.n_frames(1);
    opts.fps = floor(n_frames/timing);
end
opts.fps = double(opts.fps);
opts.stimStartFrame = round(opts.preStim*opts.fps);
baseline_range = [-1.8 -0.8];
opts.stack_idx = opts.stack_idx(1:opts.N_TRIALS);
if isfield(opts, 'licks')
    opts.licks = opts.licks(1:opts.N_TRIALS);
end
opts.stimulus = opts.stimulus(1:opts.N_TRIALS);
opts.outcome = opts.outcome(1:opts.N_TRIALS);
opts.n_frames = opts.n_frames(1:opts.N_TRIALS);
opts.photo_frame_idx = opts.photo_frame_idx(1:opts.N_TRIALS);
opts.trial_timing = opts.trial_timing(1:opts.N_TRIALS);
if any(strcmp(opts.stimulus, 'visual') & strcmp(opts.outcome, 'H'))  opts.context = 'visual'; else opts.context = 'tactile'; end

% memory map session to 2D takes same amount of time as 3D (15 min): if dFF
% mat file exists, load it
if isfile(fullfile(analysis_folder, session_name, 'NNMF_components.mat'))
    disp('Loading NNMF components');
    nnmf_components = load(fullfile(analysis_folder, session_name, 'NNMF_components.mat'));
    if isfield(opts, 'registered')
        if both_hemispheres
            disp('Loading atlas both hemispheres');
            atlas = load(fullfile(root_folder, 'utils', 'dorsal_cortex_wfield_2x_resmatch.mat'));
        else
            disp('Loading atlas left hemisphere');
            atlas = load(fullfile(root_folder, 'utils', 'dorsal_cortex_wfield_lh_resmatch.mat'));
        end
        reference = atlas.maskall;
        % registration warning turned into an error
        s = warning('error', 'images:imregcorr:weakPeakCorrelation');
        if isfield(nnmf_components, 'image_height')
            try
                rot_90_right = false;
                t_form = imregcorr(opts.registered, reference); % opts.registered is to be registered back to the atlas (reference)
                atlasRegistered = imwarp(opts.registered,t_form, 'OutputView', imref2d(size(reference))); 
            catch
                reference(reference==1) = 0;
                reference(reference<2) = 0;
                tmp = opts.registered;
                tmp(tmp==1) = 0;
                tmp(tmp<2) = 0;
                tmp = rot90(tmp, -1);
                t_form = imregcorr(tmp, reference);
                atlasRegistered = imwarp(tmp,t_form, 'OutputView', imref2d(size(reference)));
                opts.registered = tmp;
                rot_90_right = true;
            end
            opts.atlasRegistered = atlasRegistered;
            outline = atlasRegistered;
            outline(find(atlasRegistered)) = 1;
            opts.outline = outline;
            opts.rectout = cropByBrainMask(opts.outline);
            outline_map = round(diff(opts.atlasRegistered),1);
            outline_map2 = outline_map;
            inds = find(outline_map);
            inds_zero = find(outline_map == 0);
            outline_map2(inds) = 0;
            outline_map2(inds_zero) = 1;
            outline_map2(:,end) = 1;
            opts.outline_map = outline_map2;
        else
            rotate = true;
            outline = opts.registered;
            outline(find(opts.registered)) = 1;
            opts.outline = outline;
            opts.rectout = cropByBrainMask(opts.outline);
            outline_map = round(diff(opts.registered),1);
            outline_map2 = outline_map;
            inds = find(outline_map);
            inds_zero = find(outline_map == 0);
            outline_map2(inds) = 0;
            outline_map2(inds_zero) = 1;
            outline_map2(:,end) = 1;
            opts.outline_map = outline_map2;
            outline_map = imcrop(opts.outline_map, opts.rectout);
            nnmf_components.image_height = size(outline_map, 1);
            nnmf_components.image_width = size(outline_map, 2);
        end
    end
else
    error('No NMF computed for this session. Compute the NNMF components and come back');
end 
%% prep design matrix
% simple linear regression (TO DO: implement opto condition)
% calcium parameters
if ~isfield(nnmf_components, 'num_frames')
    nnmf_components.num_frames = size(nnmf_components.H,2);
end
if isfield(opts, 'licks')
    lick_inds = cell2mat(opts.licks);
    lick_inds = unique(round(lick_inds*opts.fps));
    licks = zeros(nnmf_components.num_frames, 1);
    licks(lick_inds) = 1;
%     licks = zscore(licks);
end

% BEHAVIOUR PREDICTORS EXTRACTED WITH FACEMAP
% for MG042 from 24/08/06, correlation between motion energy of whisker pad
% and nose is 0.92, therefore, only whiskers included in the model

facemap_predictors = true;
if facemap_predictors
    session_name_parts = split(session_name, '_');
    date = session_name_parts{1};
    a = dir(fullfile(analysis_folder, session_name, [date '*.mat']));
    try
        facemap = load(fullfile(a.folder, a.name));
    catch
        disp('ERROR: Facemap output does not seem to be in the analysis folder ...');
        disp('No behavioral predictors from face camera ...')
        facemap_predictors = false;
    end
end

if facemap_predictors
    Fs_video = 30; 
    Fs_imaging = opts.fps;   
    [p, q] = rat(Fs_imaging/Fs_video);
    
    pupil = double(facemap.pupil{1}.area);
    pupil = resample(pupil, p, q);
    pupil = pupil(1:nnmf_components.num_frames);
    
    whiskers_analog = double(facemap.motion_1);
    whiskers_analog = resample(whiskers_analog, p, q);
    whiskers_analog = whiskers_analog(1:nnmf_components.num_frames);
    whiskers = zeros(1, length(whiskers_analog));
    whiskers(find(whiskers_analog>2*std(whiskers_analog))) = 1;
    
    nose = double(facemap.motion_2);
    nose = resample(nose, p, q);
    nose = nose(1:nnmf_components.num_frames);
end
% reward is in only the hit trials, punishment only in FA trials
if isfield(opts, 'licks')
    trials_reward = find(cellfun(@(x) strcmp(x, 'H'), opts.outcome));
    trials_punishment = find(cellfun(@(x) strcmp(x, 'FA'), opts.outcome));
    reward = zeros(nnmf_components.num_frames, 1);
    punishment = zeros(nnmf_components.num_frames,1);
    reward_duration = 0.2;
    punishment_duration = 2;
    for i = trials_reward
        fstart = round(opts.trial_timing{i}.reward*opts.fps);
        fend = fstart + round(reward_duration*opts.fps);
        reward(fstart:fend) = 1;
    end
    for i = trials_punishment
        fstart = round(opts.trial_timing{i}.punishment*opts.fps);
        fend = fstart + round(punishment_duration*opts.fps);
        punishment(fstart:fend) = 1;
    end
end


vstim = getStimPredictorWithoutConvolution(opts, nnmf_components.num_frames,'visual', 'normalize', false);
vtstim = getStimPredictorWithoutConvolution(opts, nnmf_components.num_frames,'visual_and_somatosensory', 'normalize', false);
tstim = getStimPredictorWithoutConvolution(opts, nnmf_components.num_frames, 'somatosensory', 'normalize', false);
nstim = getStimPredictorWithoutConvolution(opts, nnmf_components.num_frames, 'none', 'normalize', false);
v_present = or(vstim, vtstim);
t_present = or(tstim, vtstim);
if isfield(opts, 'licks')
%     X = [vstim, vtstim, tstim, nstim, v_present, t_present, reward, punishment, licks];  
      X = [vstim, vtstim, tstim, nstim, reward, punishment, licks];  
else
%     X = [vstim, vtstim, tstim, nstim, v_present, t_present];  
      X = [vstim, vtstim, tstim, nstim];  
end
if facemap_predictors
    X = [X,whiskers'];
end
% create lagged X version
lags = cell(1, size(X,2));
for i = 1:4
    lags{i} = unique(round([-0.8:1/opts.fps:1]*opts.fps))/opts.fps;
end
if size(X,2)>4
    for i = 5:size(X,2)
        lags{i} = unique(round([-0.3:1/opts.fps:0.5]*opts.fps))/opts.fps;
    end
end
X_lagged = createLaggedDesignMatrix(X, lags, opts.fps);
if facemap_predictors
    X_lagged = [X_lagged pupil'];
end
X_lagged = zscore(X_lagged);
Xstd = std(X_lagged, 0, 1);
X_lagged = bsxfun(@rdivide, X_lagged, Xstd);
recenter = 1;
if recenter
  XMean = mean(X_lagged, 1);
  X_lagged = bsxfun(@minus, X_lagged, XMean);
  X_lagged(isnan(X_lagged)) = 0;
end
X_lagged = [ones(size(X_lagged,1),1), X_lagged]; % include intercept

% predictors = {'visual', 'visual and tactile', 'tactile', 'none', 'vis present', 'tact present'};
predictors = {'visual', 'visual and tactile', 'tactile', 'none'};
if isfield(opts, 'licks')
    predictors = [predictors 'reward', 'punishment', 'licks'];
end
if facemap_predictors
    predictors = [predictors 'whiskers'];
end
n_lags = cellfun(@length, lags);
helper = cumsum(n_lags);

%% behaviour 
% stable performance -> at least 20 consecutive trials with % correct
% performance >= 70%
window_size = 20; 
threshold = 70;
hit_rate = zeros(1, length(opts.outcome)-window_size);
cr_rate = zeros(1, length(opts.outcome)-window_size);
percent_correct = zeros(1, length(opts.outcome)-window_size);

for idx = 1:length(opts.outcome)-window_size
    local_outcomes = opts.outcome(idx:idx+window_size);
    local_hit = sum(strcmp(local_outcomes, 'H'))/(sum(strcmp(local_outcomes, 'M')) + sum(strcmp(local_outcomes, 'H')));
    local_cr = sum(strcmp(local_outcomes, 'CR'))/(sum(strcmp(local_outcomes, 'CR')) + sum(strcmp(local_outcomes, 'FA')));
    local_correct = (sum(strcmp(local_outcomes, 'H')) + sum(strcmp(local_outcomes, 'CR')))/length(local_outcomes);
    hit_rate(idx) = local_hit;
    cr_rate(idx) = local_cr;
    percent_correct(idx) = local_correct;
end

stable_performance = find(percent_correct > threshold/100)+window_size;
a = diff([stable_performance(1)-1 stable_performance]);
b = find(a == 1);
stable_performance = stable_performance(b);
change_start = find(diff(stable_performance)>1);
if ~isempty(change_start)
    if length(stable_performance(1:change_start(1)))<20
        stable_performance(1:change_start(1)) = -1;
    end
    for i = 2:length(change_start)
        if length(stable_performance(change_start(i-1)+1:change_start(i)))<20
            stable_performance(change_start(i-1)+1:change_start(i)) = -1;
        end
    end
    if length(stable_performance(change_start(i)+1:end)) < 20
        stable_performance(change_start(i)+1:end) = -1;
    end
end
stable_performance = stable_performance(find(stable_performance>0));
block_change = find(diff(stable_performance)>1); % assuming one break, TODO: more generalizable code

fig = figure('Name', sprintf('Behavioral performance for session %s', session_name));
tile = tiledlayout(2,1);
tile.Padding = "compact";
tile.TileSpacing = "tight";
fig.WindowState = 'maximized';
ax = nexttile;
if isempty(block_change)
    rectangle('Position', [stable_performance(1), 0, stable_performance(end) - stable_performance(1) + 1, 100], ...
                  'FaceColor', [0.5, 0.5, 0.5], 'EdgeColor', 'none');
    hold on
elseif length(block_change)>1
    rectangle('Position', [stable_performance(1), 0, stable_performance(block_change(1)) - stable_performance(1), 100], ...
                  'FaceColor', [0.5, 0.5, 0.5], 'EdgeColor', 'none');
    hold on
    for i = 1:length(block_change)-1
       rectangle('Position', [stable_performance(block_change(i)+1), 0, stable_performance(block_change(i+1)) - stable_performance(block_change(i)+1), 100], ...
                  'FaceColor', [0.5, 0.5, 0.5], 'EdgeColor', 'none');
    end
    rectangle('Position', [stable_performance(block_change(end)+1), 0, stable_performance(end) - stable_performance(block_change(end)+1) + 1, 100], ...
                  'FaceColor', [0.5, 0.5, 0.5], 'EdgeColor', 'none');
else
    rectangle('Position', [stable_performance(1), 0, stable_performance(block_change) - stable_performance(1) + 1, 100], ...
                  'FaceColor', [0.5, 0.5, 0.5], 'EdgeColor', 'none');
    hold on
    rectangle('Position', [stable_performance(block_change+1), 0, stable_performance(end) - stable_performance(block_change+1) + 1, 100], ...
                  'FaceColor', [0.5, 0.5, 0.5], 'EdgeColor', 'none');
end
plot(window_size:length(opts.outcome)-1, hit_rate*100, 'Color', 'b', 'LineWidth', 2, 'DisplayName', 'Hit Rate');
plot(window_size:length(opts.outcome)-1, cr_rate*100, 'Color', 'g', 'LineWidth', 2, 'DisplayName', 'Correct Rejection Rate');
yline(threshold, 'LineWidth', 2, 'Color', 'k', 'HandleVisibility', 'off');

legend('Location', 'best');
xlabel('Trial number');
ylabel('Performance');
ax.Box = 'off';
title(sprintf('Hit and False Alarm Rates for session %s; threshold = %d %%', session_name, threshold))

ax = nexttile;
if isempty(block_change)
    rectangle('Position', [stable_performance(1), 0, stable_performance(end) - stable_performance(1) + 1, 100], ...
                  'FaceColor', [0.5, 0.5, 0.5], 'EdgeColor', 'none');
    hold on
elseif length(block_change)>1
    rectangle('Position', [stable_performance(1), 0, stable_performance(block_change(1)) - stable_performance(1), 100], ...
                  'FaceColor', [0.5, 0.5, 0.5], 'EdgeColor', 'none');
    hold on
    for i = 1:length(block_change)-1
       rectangle('Position', [stable_performance(block_change(i)+1), 0, stable_performance(block_change(i+1)) - stable_performance(block_change(i)+1), 100], ...
                  'FaceColor', [0.5, 0.5, 0.5], 'EdgeColor', 'none');
    end
    rectangle('Position', [stable_performance(block_change(end)+1), 0, stable_performance(end) - stable_performance(block_change(end)+1) + 1, 100], ...
                  'FaceColor', [0.5, 0.5, 0.5], 'EdgeColor', 'none');
else
    rectangle('Position', [stable_performance(1), 0, stable_performance(block_change) - stable_performance(1) + 1, 100], ...
                  'FaceColor', [0.5, 0.5, 0.5], 'EdgeColor', 'none');
    hold on
    rectangle('Position', [stable_performance(block_change+1), 0, stable_performance(end) - stable_performance(block_change+1) + 1, 100], ...
                  'FaceColor', [0.5, 0.5, 0.5], 'EdgeColor', 'none');
end
plot(window_size:length(opts.outcome)-1, percent_correct*100, 'Color', 'b', 'LineWidth', 2, 'DisplayName', '% correct');
yline(threshold, 'LineWidth', 2, 'Color', 'k', 'HandleVisibility', 'off');
legend('Location', 'best');
xlabel('Trial number');
ylabel('Performance');
ax.Box = 'off';
title(sprintf('%% Correct responses for session %s; threshold = %d %%', session_name, threshold))

%% regression core (now try the same on stable behaviour trials trials)
total = tic;
results = cell(1, nnmf_components.n_components);
for component = 1:nnmf_components.n_components
    tic;
    y_full = nnmf_components.H(component,:);
%     block1 = y_full(round(opts.trial_timing{stable_performance(1)}.trial_setup*opts.fps):round(opts.trial_timing{stable_performance(block_change)}.trial_end*opts.fps));
%     block2 = y_full(round(opts.trial_timing{stable_performance(block_change+1)}.trial_setup*opts.fps):round(opts.trial_timing{stable_performance(end)}.trial_end*opts.fps));
%     y = [block1 block2];
%     x_block1 = X_lagged(round(opts.trial_timing{stable_performance(1)}.trial_setup*opts.fps):round(opts.trial_timing{stable_performance(block_change)}.trial_end*opts.fps), :);
%     x_block2 = X_lagged(round(opts.trial_timing{stable_performance(block_change+1)}.trial_setup*opts.fps):round(opts.trial_timing{stable_performance(end)}.trial_end*opts.fps), :);
%     x_stable = [x_block1; x_block2];
    if recenter
        yMean = mean(y_full);
        y = bsxfun(@minus, y_full, yMean);
    end
%     results{component} = fitglm(x_stable, y', 'Distribution','poisson');
    results{component} = fitrlinear(X_lagged, y_full, 'ObservationsIn', 'rows', 'KFold', 10,'Regularization', 'ridge');
    toc
end
toc(total)
 

%% plot NMF spatial components + regression kernels
fig = figure('Name', 'NMF Components and regressors with INTERCEPT without combo stim');
tile = tiledlayout(7,9);
tile.Padding = "compact";
tile.TileSpacing = "tight";
fig.WindowState = 'maximized';

outline_map = imcrop(opts.outline_map, opts.rectout);
% nnmf_components.image_height = size(outline_map,1);
% nnmf_components.image_width = size(outline_map,2);

Wc = reshape(nnmf_components.W, nnmf_components.image_height, nnmf_components.image_width, nnmf_components.n_components);
num_components = nnmf_components.n_components;
cmap = brewermap(length(predictors), 'Accent'); % for the line plots
for cc = 1:num_components
    % Spatial component plot
    nexttile % This will occupy a single tile
%     img_data = squeeze(Wc(:,:,cc)) .* outline_map;
    if rotate
        img_data = rot90(squeeze(Wc(:,:,cc)), -1);
    else
        img_data = squeeze(Wc(:,:,cc));
    end

    h = imagesc(img_data);
    set(h, 'AlphaData', ~isnan(img_data));
    colormap(brewermap(128, '*Spectral'))
    daspect([1, 1, 1]);
    colorbar;
    xticks([]); 
    yticks([]);
    title(sprintf('C:%d', cc));
    
    % Line plot spanning two tiles horizontally
    nexttile([1, 2]) % Span this tile across two columns
    coeffs = cell2mat(arrayfun(@(i) results{cc}.Trained{i}.Beta, 1:10, 'UniformOutput', false));
%     coeffs = results{cc}.Beta;
    if facemap_predictors
%         coeffs_lagged = coeffs(1:end-1, :); 
        coeffs_lagged = coeffs(2:end-1, :); % assuming intercept
    else
        coeffs_lagged = coeffs(2:end, :); % assuming intercept
%         coeffs_lagged = coeffs; % assuming intercept
    end
    for i = 1:length(predictors)
        if i == 1
            data = coeffs_lagged(1:helper(i), :); 
        else
            data = coeffs_lagged(helper(i-1)+1:helper(i), :);
        end
        data = mean(data,2);
        plot(lags{i}, data, 'Color', cmap(i,:),'LineWidth', 1.5, 'DisplayName', predictors{i});
        hold on;
    end
    xline(0, 'HandleVisibility', 'off');
end
nexttile([1, 2])
for i = 1:length(predictors)
    plot(NaN, NaN,'LineWidth',2,'Color', cmap(i,:), 'DisplayName', predictors{i});
    hold on;
end
axis('off');
leg = legend(predictors, 'Location', 'layout');
leg.Box = 'off';
leg.NumColumns = 2;
leg.FontSize = 12;
title('Predictors', 'FontSize', 14);

%% plot only NNMF spatial components

fig = figure('Name', sprintf('NMF Components for session %s', session_name));
tile = tiledlayout('flow');
tile.Padding = "compact";
tile.TileSpacing = "tight";
fig.WindowState = 'maximized';

outline_map = imcrop(opts.outline_map, opts.rectout);
outline_map(outline_map == 0) = nan;
Wc = reshape(nnmf_components.W, nnmf_components.image_height, nnmf_components.image_width, nnmf_components.n_components);

num_components = nnmf_components.n_components;
for cc = 1:num_components
    nexttile 
    if rotate
        img_data = rot90(squeeze(Wc(:,:,cc)) .* outline_map, -1);
    else
        img_data = squeeze(Wc(:,:,cc)) .* outline_map;
    end

    h = imagesc(img_data);
    set(h, 'AlphaData', ~isnan(img_data));
    colormap(brewermap(128, '*Spectral'))
    daspect([1, 1, 1]);
    colorbar;
    xticks([]); 
    yticks([]);
    title(sprintf('C:%d', cc));
end
%% plot component time course and stimulus (whole time-series, shaded areas are stim on, zoom to investigate)
stim = 'somatosensory';
component = 12;
if strcmp(stim, 'visual')
    stim_start = find(diff([0 vstim'])==1);
    stim_end = find(diff([0 vstim']) == -1)-1;
elseif strcmp(stim, 'somatosensory')
    stim_start = find(diff([0 tstim'])==1);
    stim_end = find(diff([0 tstim']) == -1)-1;
elseif strcmp(stim, 'visual_and_somatosensory')
    stim_start = find(diff([0 vtstim'])==1);
    stim_end = find(diff([0 vtstim']) == -1)-1;
elseif strcmp(stim, 'none')
    stim_start = find(diff([0 nstim'])==1);
    stim_end = find(diff([0 nstim']) == -1)-1;
elseif strcmp(stim, 'visual_present')
    stim_start = find(diff([0 v_present'])==1);
    stim_end = find(diff([0 v_present']) == -1)-1;
elseif strcmp(stim, 'tactile_present')
    stim_start = find(diff([0 t_present'])==1);
    stim_end = find(diff([0 t_present']) == -1)-1;
end
fig = figure('Name', sprintf('Component: %d, stimulus: %s', component, stim));
hold on
for i = 1:length(stim_start)
    % Draw rectangle from time_points(i) to time_points(i+1)
    rectangle('Position', [stim_start(i), min(comp), stim_end(i)-stim_start(i), max(comp)-min(comp)], ...
              'FaceColor', [0.7 0.7 0.7], 'EdgeColor', 'none');
end
comp = nnmf_components.H(component, :);
plot(comp);

%% plot component trial during stimulation
stim = 'visual';
component = 5;
if strcmp(stim, 'visual')
    stim_start = find(diff([0 vstim'])==1);
    stim_end = find(diff([0 vstim']) == -1)-1;
elseif strcmp(stim, 'somatosensory')
    stim_start = find(diff([0 tstim'])==1);
    stim_end = find(diff([0 tstim']) == -1)-1;
elseif strcmp(stim, 'visual_and_somatosensory')
    stim_start = find(diff([0 vtstim'])==1);
    stim_end = find(diff([0 vtstim']) == -1)-1;
elseif strcmp(stim, 'none')
    stim_start = find(diff([0 nstim'])==1);
    stim_end = find(diff([0 nstim']) == -1)-1;
elseif strcmp(stim, 'visual_present')
    stim_start = find(diff([0 v_present'])==1);
    stim_end = find(diff([0 v_present']) == -1)-1;
elseif strcmp(stim, 'tactile_present')
    stim_start = find(diff([0 t_present'])==1);
    stim_end = find(diff([0 t_present']) == -1)-1;
end

stim_duration = min(stim_end-stim_start); % frames
pre_stim = (1*opts.fps); % pre-stim duration in frames
fig = figure('Name', sprintf('Component:%d %s-dependent time course, session: %s', component, stim, session_name));
tile = tiledlayout('flow');
tile.Padding = "compact";
tile.TileSpacing = "tight";
fig.WindowState = 'maximized';

if strcmp(stim, 'visual_present')
    stim_trials = find(contains(opts.stimulus, 'visual'));
elseif strcmp(stim, 'tactile_present')
    stim_trials = find(contains(opts.stimulus, 'somatosensory'));
else
    stim_trials = find(strcmp(opts.stimulus, stim));
end

% good_chunk = 100:300;
[intersection, idx_orig, ~] = intersect(stim_trials, stable_performance);
% stim_trials = intersection;

time = -pre_stim/opts.fps:1/opts.fps:stim_duration/opts.fps;
stim_mat = zeros(length(stim_trials), length(time));
for i = 1:length(stim_trials)
    nexttile
    trial_i = stim_trials(i);
%     pre_idx = round(opts.trial_timing{trial_i}.photoindicator*opts.fps)-pre_stim;
%     stim_mat(i, :) = vstim(pre_idx:stim_start(i)+(stim_duration));
    pre_idx = stim_start(i)-pre_stim;
    stim_mat(i, :) = nnmf_components.H(component, pre_idx:stim_start(i)+(stim_duration));
    plot(time, stim_mat(i,:), 'Color', [0.7 0.7 0.7]);
    hold on
    xline(0, 'Color', 'k');
    if ismember(trial_i, stable_performance)
        title(sprintf('Trial %d', trial_i), 'Color', 'green');
    else
        title(sprintf('Trial %d', trial_i));
    end
end
axesHandles = findobj(fig, 'Type', 'axes');
limits = cell2mat(get(axesHandles, 'YLim'));
y_lim = [min(limits(:)), max(limits(:))];
set(axesHandles, 'YLim', y_lim);
set(axesHandles(1:end-1), 'YTick', []);
set(axesHandles, 'Box', 'off');

fig = figure('Name', sprintf('Average component %d response for stimulus %s session %s', component, stim, session_name));
tile = tiledlayout('flow');
tile.Padding = "compact";
tile.TileSpacing = "tight";
fig.WindowState = 'maximized';

nexttile;
plot(time, stim_mat(idx_orig, :), 'Color', [0.7 0.7 0.7]);
hold on
plot(time, mean(stim_mat(idx_orig, :)), 'Color', 'k');
xline(0, 'Color', 'k');
title('Trials with stable behavioural performance');
xlabel('Time (s)');

nexttile

[~,idx_diff] = setdiff(stim_trials, intersection);
plot(time, stim_mat(idx_diff, :), 'Color', [0.7 0.7, 0.7]);
hold on
plot(time, mean(stim_mat(idx_diff, :)), 'Color', 'k');
xline(0, 'Color', 'k');
title('Trials with unstable behavioiral performance');
xlabel('Time (s)');
sgtitle(sprintf('NNMF component %d stimulus %s session %s', component, stim, session_name));

%% get ROI time courses and compare
if isfile(fullfile(analysis_folder, session_name, 'ROI_mat_globalDFF_bothHS.mat'))
    ROI = load(fullfile(analysis_folder, session_name, 'ROI_mat_globalDFF_bothHS.mat'));
elseif isfile(fullfile(analysis_folder, session_name, 'ROI_mat_globalDFF.mat'))
    ROI = load(isfile(fullfile(analysis_folder, session_name, 'ROI_mat_globalDFF.mat')));
elseif isfile(fullfile(analysis_folder, session_name, 'ROI_mat.mat'))
    disp('WARNING: dFF calculated on trial by trial basis');
    ROI = load(isfile(fullfile(analysis_folder, session_name, 'ROI_mat.mat')));
else
    error('No region timecourses calculated yet');
end
ROI_mat = ROI.ROI_mat;
region_acronyms = atlas.region_acronyms; 
region_interest = 'VISp';
roi_idx = find(strcmp(region_acronyms, region_interest));

fig = figure('Name', sprintf('ROI =  %s ,stimulus = %, session: %s', region_interest, stim, session_name));
tile = tiledlayout('flow');
tile.Padding = "compact";
tile.TileSpacing = "tight";
fig.WindowState = 'maximized';

ROI_signal = zeros(length(stim_trials), length(time)-1);
pre_idx = round(opts.stimStartFrame - pre_stim);

for i = 1:length(stim_trials)
    nexttile
    trial_i = stim_trials(i);
    signal = squeeze(ROI_mat(trial_i, roi_idx, pre_idx:end));
    ROI_signal(i, :) = signal;
    plot(time(2:end), signal, 'Color', [0.7 0.7 0.7]);
    hold on
    xline(0, 'Color', 'k');
    if ismember(trial_i, stable_performance)
        title(sprintf('Trial %d', trial_i), 'Color', 'green');
    else
        title(sprintf('Trial %d', trial_i));
    end
end

axesHandles = findobj(fig, 'Type', 'axes');
limits = cell2mat(get(axesHandles, 'YLim'));
y_lim = [min(limits(:)), max(limits(:))];
set(axesHandles, 'YLim', y_lim);
set(axesHandles(1:end-1), 'YTick', []);
set(axesHandles, 'Box', 'off');

fig = figure('Name', sprintf('Average response of ROI = %s stimulus %s session %s', region_interest, stim, session_name));
tile = tiledlayout('flow');
tile.Padding = "compact";
tile.TileSpacing = "tight";
fig.WindowState = 'maximized';

nexttile;
plot(time(2:end), ROI_signal(idx_orig, :), 'Color', [0.7 0.7 0.7]);
hold on
plot(time(2:end), mean(ROI_signal(idx_orig, :)), 'Color', 'k');
xline(0, 'Color', 'k');
title('Trials with stable behavioural performance');
xlabel('Time (s)');

nexttile

[~,idx_diff] = setdiff(stim_trials, intersection);
plot(time(2:end), ROI_signal(idx_diff, :), 'Color', [0.7 0.7, 0.7]);
hold on
plot(time(2:end), mean(ROI_signal(idx_diff, :)), 'Color', 'k');
xline(0, 'Color', 'k');
title('Trials with unstable behavioiral performance');
xlabel('Time (s)');
sgtitle(sprintf('ROI = %s stimulus %s session %s', region_interest, stim, session_name));

axesHandles = findobj(fig, 'Type', 'axes');
ylims = get(axesHandles, 'YLim');
ylims = cell2mat(ylims);
lims = [min(ylims(:)), max(ylims(:))];
set(axesHandles, 'YLim', lims);    

%% recreate from dFF (this is in 3D) -> just for validation
if isfile(fullfile(analysis_folder, [session_name '.mat']))
    stack = load(fullfile(analysis_folder, [session_name '.mat']));
end
%%
stim = 'visual';
region_acronyms = atlas.region_acronyms; 
region_interest = 'VISp';
roi_idx = find(strcmp(opts.region_acronyms, region_interest));
if strcmp(stim, 'visual')
    stim_start = find(diff([0 vstim'])==1);
    stim_end = find(diff([0 vstim']) == -1)-1;
elseif strcmp(stim, 'somatosensory')
    stim_start = find(diff([0 tstim'])==1);
    stim_end = find(diff([0 tstim']) == -1)-1;
elseif strcmp(stim, 'visual_and_somatosensory')
    stim_start = find(diff([0 vtstim'])==1);
    stim_end = find(diff([0 vtstim']) == -1)-1;
elseif strcmp(stim, 'none')
    stim_start = find(diff([0 nstim'])==1);
    stim_end = find(diff([0 nstim']) == -1)-1;
elseif strcmp(stim, 'visual_present')
    stim_start = find(diff([0 v_present'])==1);
    stim_end = find(diff([0 v_present']) == -1)-1;
elseif strcmp(stim, 'tactile_present')
    stim_start = find(diff([0 t_present'])==1);
    stim_end = find(diff([0 t_present']) == -1)-1;
end
stim_duration = min(stim_end-stim_start); % frames
pre_stim = (1*opts.fps); % pre-stim duration in frames

registered = imcrop(opts.registered, opts.rectout);
tolerance = 1e-6;
mask = abs(registered - roi_idx)<tolerance;

fig = figure('Name', sprintf('ROI = %s, stimulus = %s, session =  %s FROM DFF', region_interest, stim, session_name));
tile = tiledlayout('flow');
tile.Padding = "compact";
tile.TileSpacing = "tight";
fig.WindowState = 'maximized';

if strcmp(stim, 'visual_present')
    stim_trials = find(contains(opts.stimulus, 'visual'));
elseif strcmp(stim, 'tactile_present')
    stim_trials = find(contains(opts.stimulus, 'somatosensory'));
else
    stim_trials = find(strcmp(opts.stimulus, stim));
end

time = -pre_stim/opts.fps:1/opts.fps:stim_duration/opts.fps;
for i = 1:length(stim_trials)
    nexttile
    trial_i = stim_trials(i);
    pre_idx = stim_start(i)-pre_stim;
    try
        trial_data = stack.dFF(:,:, pre_idx:stim_start(i)+(stim_duration));
        trial_data = reshape(trial_data, [], length(time));
    catch
        trial_data = stack.dFF(:, pre_idx:stim_start(i)+(stim_duration));
    end
    roi_data = mean(trial_data(mask, :));
    plot(time, roi_data, 'Color', [0.7 0.7 0.7]);
    hold on
    xline(0, 'HandleVisibility', 'off');
    if ismember(trial_i, stable_performance)
        title(sprintf('Trial %d', trial_i), 'Color', 'green');
    else
        title(sprintf('Trial %d', trial_i));
    end
end
axesHandles = findobj(fig, 'Type', 'axes');
limits = cell2mat(get(axesHandles, 'YLim'));
y_lim = [min(limits(:)), max(limits(:))];
set(axesHandles, 'YLim', y_lim);
set(axesHandles(1:end-1), 'YTick', []);
set(axesHandles, 'Box', 'off');



%% plot component development per predictor
component = 13;
predictor = 'visual';
idx_predictor = find(strcmp(predictors, predictor));
spatial_component = nnmf_components.W(:, component);
mask = reshape(outline_map, nnmf_components.image_height*nnmf_components.image_width, []);
try
    beta_predictor = coeffs_lagged(helper(idx_predictor-1)+1:helper(idx_predictor),:);
catch
    beta_predictor = coeffs_lagged(1:helper(idx_predictor),:);
end
cBeta = spatial_component*beta_predictor';
cBeta = cBeta.*mask;
beta_montage = reshape(cBeta, nnmf_components.image_height, nnmf_components.image_width, []);
idx_zero = find(lags{idx_predictor}==0);
figure;
montage(beta_montage, 'Size', [ceil(length(lags{idx_predictor})/idx_zero) idx_zero]);
colormap(brewermap(128, '-RdBu'))
colorbar


