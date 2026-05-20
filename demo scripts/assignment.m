% to run a cell in MATLAB, press Ctrl + Enter
% to get description of what a function in matlab does, type help function.
% Example help strcmp

% You need to save every plot you get.
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Mouse dorsal cortex
% By running this cell, you will get the left hemisphere of mouse dorsal cortex with acronyms of some regions.
% In the terminal below you will get the name of each region, which acronym
% is displayed in the figure you got. 

% TAKS 1: Change something in the code so that you get a print in the
% command prompt all regions in the mouse dorsal cortex
% HINT: you need to remove something in the code. 

% TASK 2: Change something in the code so that you get both hemispheres
% plotted. HINT: explore the ccf_regions structure and see what you need to
% add to the code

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
fname_atlas = fullfile(root_folder, 'utils', 'dorsal_cortex_ccf_labels.json');
ccf_regions = readJson(fname_atlas);
%%
figure('Name', 'Atlas from json')
colors = parula(length(ccf_regions));
acronyms = {'VISp', 'VISam', 'VISa', 'VISrl', 'VISal', 'VISI', 'VISpm', 'VISpl', 'VISpor', 'VISli', 'AUDp', 'SSp-bfd', 'SSs', 'RSPd', 'MOp', 'MOs', 'VISI'};
ROIs_exclude = {'FRP', 'PL', 'VISC', 'MOB', 'ACAd', 'AUDv', 'AUDpo','AUDd', 'SSs', 'TEa', 'VISpl', 'SSp-m', 'SSp-n', 'SSp-tr', 'VISpor'};
inds_exclude = zeros(1, length(ROIs_exclude));
for i = 1:length(inds_exclude)
    inds_exclude(i) = find(strcmp(region_acronyms, ROIs_exclude{i}));
end
ROIs_inds = setxor(1:length(region_acronyms), inds_exclude);
rois_to_keep = region_acronyms(ROIs_inds);

for i = 1:length(ccf_regions)
    x = ccf_regions(i).left_x;
    y = ccf_regions(i).right_y;
    fill(x,-y, colors(i,:));
    hold on
end
for i = 1:length(ccf_regions)
    if any(strcmp(rois_to_keep, ccf_regions(i).acronym))
         text(ccf_regions(i).left_center(1), -ccf_regions(i).left_center(2), sprintf('%s', ccf_regions(i).acronym), 'HorizontalAlignment','center', 'VerticalAlignment','middle');
    end 
end
daspect([1 1 1]);
axis off

for i = 1:length(ccf_regions)
     fprintf('%s -> %s \n', ccf_regions(i).acronym,ccf_regions(i).name)
end
region_acronyms = cell(1, length(ccf_regions));
for i = 1:length(region_acronyms)
    region_acronyms{i} = ccf_regions(i).acronym;
end

%% Plotting atlas alignment on actual data. Session 1
% TASK 3: How many trials are in this session 1? How many trials are in
% session 2? There are 8 conditions in the data (you will see later). Do
% you think the number of trials can significantly affect results (e.g.,
% comparison between conditions) and why?
session1 = fullfile('E:\data\analysis', '230417_YA016__no_cam_MG');
reference1_folder = fullfile('E:\data\1photon\raw\230417_YA016__no_cam_MG_opto_2x', 'run00_104742_multisensory_passive');
atlas_session1 = load(fullfile(session1, 'registered_map.mat'));
cd(reference1_folder)
tif_files = dir(fullfile(reference1_folder, '*.tif'));
reference1 = tiffreadVolume(fullfile(tif_files(1).folder, tif_files(1).name));
reference1 = nanmean(reference1, 3);
figure('Name', 'Atlas aligned session 1')
plotAtlasAligned(rot90(reference1, -1), rot90(atlas_session1.registered, -1));
cd(session1)
%% Plotting atlas alignment on actual data. Session 2
session2 = fullfile('E:\data\analysis', '240301_YA024_passive_opto__no_cam_MG');
atlas_session2 = load(fullfile(session2, 'registered_map.mat'));
reference2_folder = fullfile('E:\data\1photon\raw\240301_YA024_passive_opto__no_cam_MG', 'run00_092024_00_allStim_passive_monocular');
cd(reference2_folder)
tif_files = dir('*.tif');
reference2 = tiffreadVolume(fullfile(tif_files(1).folder, tif_files(1).name));
reference2 = nanmean(reference2, 3);
figure('Name', 'Atlas aligned session 2')
plotAtlasAligned(rot90(reference2, -1), rot90(atlas_session2.registered, -1));
cd(session2)
%% Load and plot data (per condition) from session 1
cd(session1)
analysis_folder = 'E:\data\analysis\';
session_name = '230417_YA016__no_cam_MG';
opts = loadOpts(analysis_folder, session_name);

% QUESTION: this prints the stimuli. What are the stimuli?
fprintf('List of stimuli: \n');
stimuli = unique(opts.stimulus);
for i =1:length(stimuli)
    fprintf('%s \n', stimuli{i});
end

% TASK 4: plot the same for the other conditions. 
% HINT: change stimulus and outcome to the pair(s) outlined in the task.
% Every stimulus has opto and control condition, so you only need to figure
% out what are the rest of the stimuli and change 'visual' for another
% stimulus.

baseline = [-1.8, -0.8]; % time in seconds relative to stimulus onset, used for dF/F calculation
opto = loadTrialsPreCropped(opts,'visual_and_somatosensory', 1);
% dF/F0 = (F - F0)/F0, where F is the raw signal and F0 is an average of a baseline
% (before the stimulus). dF/F is calculated per trial

dFF_opto = calculateDFF(opto, baseline, opts, false, true, 'none', false);
control = loadTrialsPreCropped(opts,'visual_and_somatosensory', 0);
dFF_control = calculateDFF(control, baseline, opts, false, true, 'none', false);
%%
mask = opts.outline;
rectout = cropByBrainMask(mask);
outline_map = imcrop(opts.outline_map, rectout);

timepoints = [0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9];
titles_montage = {'50ms', '150ms', '250ms', '350ms', '450ms', '550ms', '650ms', '750ms', '850ms'};
fig = figure('Name', 'dFF session 1');
tt = tiledlayout(2, length(timepoints)-1, 'TileSpacing', 'none');
fig.WindowState = 'maximized';

montage_opto = zeros(size(dFF_opto,1), size(dFF_opto, 2), length(timepoints)-1);
montage_control = zeros(size(dFF_control, 1), size(dFF_control, 2), length(timepoints)-1);
for i = 1:length(timepoints)-1
    montage_opto(:,:, i) = mean(dFF_opto(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan');
    montage_control(:,:, i) = mean(dFF_control(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan');
end

cmap = colormap_BlueWhiteRed();
color_limit = [-0.015, 0.015]; % explore the effect of this on the plot
for i = 1:length(timepoints)-1
    subaxis(2,length(timepoints)-1,i, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(rot90(squeeze(montage_control(:,:,i)).*outline_map, -1));
    colormap(cmap);
    set(gca, 'clim', color_limit);
    axis off
    title(titles_montage{i});

    subaxis(2,length(timepoints)-1,i+length(timepoints)-1, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(rot90(squeeze(montage_opto(:,:,i)).*outline_map, -1));
    colormap(cmap);
    set(gca, 'clim', color_limit);
    axis off
    title(titles_montage{i});
end
h = axes(fig,'visible','off'); 
c = colorbar(h,'Position',[0.93 0.168 0.022 0.7]);  % attach colorbar to h
colormap(c,cmap)
caxis(h, color_limit); 

%% Load and plot data from session 2
cd(session2)
analysis_folder = 'E:\data\analysis\';
session_name = '240301_YA024_passive_opto__no_cam_MG';
opts = loadOpts(analysis_folder, session_name);
baseline = [-1.8, -0.8];

% TASK 5: plot the same for the other conditions. Are the results the same
% or different from session 1? In what ways do the results differ? Explain
% what is different and what could be the reasons.
opto = loadTrialsPreCropped(opts,'somatosensory', 1);
dFF_opto = calculateDFF(opto, baseline, opts, false, true, 'none', false);
control = loadTrialsPreCropped(opts,'somatosensory', 0);
dFF_control = calculateDFF(control, baseline, opts, false, true, 'none', false);
%%
mask = opts.outline;
rectout = cropByBrainMask(mask);
outline_map = imcrop(opts.outline_map, rectout);

timepoints = [0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9];
titles_montage = {'50ms', '150ms', '250ms', '350ms', '450ms', '550ms', '650ms', '750ms', '850ms'};
fig = figure('Name', 'dFF session 2');
% tt = tiledlayout(2, length(timepoints)-1, 'TileSpacing', 'none');
fig.WindowState = 'maximized';

montage_opto = zeros(size(dFF_opto,1), size(dFF_opto, 2), length(timepoints)-1);
montage_control = zeros(size(dFF_control, 1), size(dFF_control, 2), length(timepoints)-1);
for i = 1:length(timepoints)-1
    montage_opto(:,:, i) = mean(dFF_opto(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan');
    montage_control(:,:, i) = mean(dFF_control(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan');
end

cmap = colormap_BlueWhiteRed();
color_limit = [-0.035, 0.035]; % explore the effect of this on the plot
for i = 1:length(timepoints)-1
    subaxis(2,length(timepoints)-1,i, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(rot90(squeeze(montage_control(:,:,i)).*outline_map, -1));
    colormap(cmap);
    set(gca, 'clim', color_limit);
    axis off
    title(titles_montage{i});

    subaxis(2,length(timepoints)-1,i+length(timepoints)-1, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(rot90(squeeze(montage_opto(:,:,i)).*outline_map, -1));
    colormap(cmap);
    set(gca, 'clim', color_limit);
    axis off
    title(titles_montage{i});
end
h = axes(fig,'visible','off'); 
c = colorbar(h,'Position',[0.93 0.168 0.022 0.7]);  % attach colorbar to h
colormap(c,cmap)
caxis(h, color_limit); 
%% Area under the curve, session 1

% TASK 6: Read on your own and explain as you understand it, what is Area
% under the curve (AUC)?

cd(session1)
analysis_folder = 'E:\data\analysis\';
session_name = '230417_YA016__no_cam_MG';
opts = loadOpts(analysis_folder, session_name);
ROI_mat = load('ROI_mat.mat');
ROI_mat = ROI_mat.ROI_mat_loc;
ROI_mat_dFF = zeros(size(ROI_mat));
baseline = [-1.8 -0.8];
baseline_inds = round(double((opts.preStim+baseline)).*double(opts.fps));
for trial_i = 1:size(ROI_mat, 1)
    for roi_i = 1:size(ROI_mat, 2)
        trial_vector = squeeze(ROI_mat(trial_i, roi_i, :))';
        f0 = nanmean(trial_vector(baseline_inds(1)+1:baseline_inds(2)));
        ROI_mat_dFF(trial_i, roi_i, :) = (trial_vector-f0)./f0;
    end
end

% TASK 7: Repeat this figure for all other stimuli

ROI_selection = region_acronyms;
stimulus = 'visual'; % change this to another stimulus
opto = 1;
no_opto = 0;
stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
condition1_inds = stimulus_inds & (logical(opts.opto == no_opto));
condition2_inds = stimulus_inds & (logical(opts.opto == opto));

timepoints = [0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9];
titles_montage = {'50ms', '150ms', '250ms', '350ms', '450ms', '550ms', '650ms', '750ms', '850ms'};
AUC_ROI = zeros(length(timepoints)-1, length(ROI_selection));
for i = 1:length(timepoints)-1
    time_inds = (opts.stimStartFrame + round(timepoints(i)*opts.fps)):(opts.stimStartFrame + round(timepoints(i+1)*opts.fps));
    condition1_dff = ROI_mat_dFF(condition1_inds, :, time_inds);
    condition2_dff = ROI_mat_dFF(condition2_inds, :, time_inds);
    for roi = 1:length(ROI_selection)
        try
            AUC_ROI(i, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, condition1_dff, condition2_dff);
        catch
            continue
        end
    end
end
fig = figure('Name', 'AUC session 1');
tt = tiledlayout(1, size(AUC_ROI,1), 'TileSpacing', 'none');
fig.WindowState = 'maximized';
for i = 1:size(AUC_ROI,1)
    nexttile;
    [~] = plotAUC(opts, ROI_selection, AUC_ROI(i, :), '');
    axis off
    set(gca, 'clim', [0.5 0.8]);
    colorbar off
    title(titles_montage{i});
end
colorbar

%% Area under the curve (AUC) session 2
cd(session2)
analysis_folder = 'E:\data\analysis\';
session_name = '240301_YA024_passive_opto__no_cam_MG';
opts = loadOpts(analysis_folder, session_name);
ROI_mat = load('ROI_mat.mat');
ROI_mat = ROI_mat.ROI_mat_loc;
ROI_mat_dFF = zeros(size(ROI_mat));
baseline = [-1.8 -0.8];
baseline_inds = round(double((opts.preStim+baseline)).*double(opts.fps));
for trial_i = 1:size(ROI_mat, 1)
    for roi_i = 1:size(ROI_mat, 2)
        trial_vector = squeeze(ROI_mat(trial_i, roi_i, :))';
        f0 = nanmean(trial_vector(baseline_inds(1)+1:baseline_inds(2)));
        ROI_mat_dFF(trial_i, roi_i, :) = (trial_vector-f0)./f0;
    end
end

% TASK 7: Repeat this figure for all other stimuli
% TASK 8: How are the results of AUC different across sessions and how much
% this difference resembles the difference in dFF between opto and control
% per stimulus?


ROI_selection = region_acronyms;
stimulus = 'visual'; % change this to another stimulus
opto = 1;
no_opto = 0;
stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
condition1_inds = stimulus_inds & (logical(opts.opto == no_opto));
condition2_inds = stimulus_inds & (logical(opts.opto == opto));

timepoints = [0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9];
titles_montage = {'50ms', '150ms', '250ms', '350ms', '450ms', '550ms', '650ms', '750ms', '850ms'};
AUC_ROI = zeros(length(timepoints)-1, length(ROI_selection));
for i = 1:length(timepoints)-1
    time_inds = (opts.stimStartFrame + round(timepoints(i)*opts.fps)):(opts.stimStartFrame + round(timepoints(i+1)*opts.fps));
    condition1_dff = ROI_mat_dFF(condition1_inds, :, time_inds);
    condition2_dff = ROI_mat_dFF(condition2_inds, :, time_inds);
    for roi = 1:length(ROI_selection)
        try
            AUC_ROI(i, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi}, condition1_dff, condition2_dff);
        catch
            continue
        end
    end
end
fig = figure('Name', 'AUC session 1');
tt = tiledlayout(1, size(AUC_ROI,1), 'TileSpacing', 'none');
fig.WindowState = 'maximized';
for i = 1:size(AUC_ROI,1)
    nexttile;
    [~] = plotAUC(opts, ROI_selection, AUC_ROI(i, :), '');
    axis off
    set(gca, 'clim', [0.5 0.8]);
    colorbar off
    title(titles_montage{i});
end
colorbar
%% Time to peak session 1
cd(session1)
analysis_folder = 'E:\data\analysis\';
session_name = '230417_YA016__no_cam_MG';
opts = loadOpts(analysis_folder, session_name);
ROI_mat = load('ROI_mat.mat');
ROI_mat = ROI_mat.ROI_mat_loc;
ROI_mat_dFF = zeros(size(ROI_mat));
baseline = [-1.8 -0.8];
baseline_inds = round(double((opts.preStim+baseline)).*double(opts.fps));
for trial_i = 1:size(ROI_mat, 1)
    for roi_i = 1:size(ROI_mat, 2)
        trial_vector = squeeze(ROI_mat(trial_i, roi_i, :))';
        f0 = nanmean(trial_vector(baseline_inds(1)+1:baseline_inds(2)));
        ROI_mat_dFF(trial_i, roi_i, :) = (trial_vector-f0)./f0;
    end
end

ROI_selection = region_acronyms;
ROI_inds = 1:length(ROI_selection);
stimulus = 'visual'; % TASK 9: repeat this for all other stimuli
opto = 1;
no_opto = 0;
stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
condition1_inds = stimulus_inds & (logical(opts.opto == no_opto));
condition2_inds = stimulus_inds & (logical(opts.opto == opto));
condition1_dFF = ROI_mat_dFF(condition1_inds, :,:);
condition2_dFF = ROI_mat_dFF(condition2_inds, :, :);
[roi_mean_condition1, roi_sem_condition1] = calculateROIstats(opts, ROI_inds, condition1_dFF);
condition1_mean = roi_mean_condition1;
condition1_sem = roi_sem_condition1;
[roi_mean_condition2, roi_sem_condition2] = calculateROIstats(opts, ROI_inds, condition2_dFF);
condition2_mean = roi_mean_condition2;
condition2_sem = roi_sem_condition2;

fig = figure('Name', 'Time to peak response (s) session 1');
fig.WindowState = 'maximized';
tiledlayout(1,2,'TileSpacing', 'tight', 'Padding', 'tight');
[mean_sorted, idx] = sort(condition1_mean);
condition1_mean = condition1_mean(:, idx);
ax1 = nexttile;

for roi = 1:length(ROI_inds)
    plot(roi, condition1_mean(roi), 'o', 'MarkerSize', 6);
    hold on
    errorbar(roi, condition1_mean(roi), condition1_sem(roi), 'LineWidth', 2);
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
hold off
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
ylabel('Time to peak (s)')
pbaspect([1 1 1])
title('Control');

[mean_sorted, idx] = sort(condition2_mean);
condition2_mean = condition2_mean(:, idx);
ax2 = nexttile;

for roi = 1:length(ROI_inds)
    plot(roi, condition2_mean(roi), 'o', 'MarkerSize', 6);
    hold on
    errorbar(roi, condition2_mean(roi), condition2_sem(roi), 'LineWidth', 2);
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
hold off
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
ylabel('Time to peak (s)')
pbaspect([1 1 1])
title('Opto');
ylim_lim = [min([ax1.YLim ax2.YLim]), max([ax1.YLim ax2.YLim])];

% TASK 10: How does time to peak response change between opto and control
% across mice and stimuli? Outline common patterns in changes between opto
% and control across mice for the same stimulus. Reason about how and why
% optogenetic suppression of LP would affect the time to peak response in
% this way?

%% Time to peak response session 2
cd(session2)
analysis_folder = 'E:\data\analysis\';
session_name = '240301_YA024_passive_opto__no_cam_MG';
opts = loadOpts(analysis_folder, session_name);

ROI_mat = load('ROI_mat.mat');
ROI_mat = ROI_mat.ROI_mat_loc;
ROI_mat_dFF = zeros(size(ROI_mat));
baseline = [-1.8 -0.8];
baseline_inds = round(double((opts.preStim+baseline)).*double(opts.fps));
for trial_i = 1:size(ROI_mat, 1)
    for roi_i = 1:size(ROI_mat, 2)
        trial_vector = squeeze(ROI_mat(trial_i, roi_i, :))';
        f0 = nanmean(trial_vector(baseline_inds(1)+1:baseline_inds(2)));
        ROI_mat_dFF(trial_i, roi_i, :) = (trial_vector-f0)./f0;
    end
end

ROI_selection = region_acronyms;
ROI_inds = 1:length(ROI_selection);
stimulus = 'visual'; % TASK 9: repeat this for all other stimuli
opto = 1;
no_opto = 0;
stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
condition1_inds = stimulus_inds & (logical(opts.opto == no_opto));
condition2_inds = stimulus_inds & (logical(opts.opto == opto));
condition1_dFF = ROI_mat_dFF(condition1_inds, :,:);
condition2_dFF = ROI_mat_dFF(condition2_inds, :, :);
[roi_mean_condition1, roi_sem_condition1] = calculateROIstats(opts, ROI_inds, condition1_dFF);
condition1_mean = roi_mean_condition1;
condition1_sem = roi_sem_condition1;
[roi_mean_condition2, roi_sem_condition2] = calculateROIstats(opts, ROI_inds, condition2_dFF);
condition2_mean = roi_mean_condition2;
condition2_sem = roi_sem_condition2;

fig = figure('Name', 'Time to peak response (s) session 2');
fig.WindowState = 'maximized';
tiledlayout(1,2,'TileSpacing', 'tight', 'Padding', 'tight');
[mean_sorted, idx] = sort(condition1_mean);
condition1_mean = condition1_mean(:, idx);
ax1 = nexttile;

for roi = 1:length(ROI_inds)
    plot(roi, condition1_mean(roi), 'o', 'MarkerSize', 6);
    hold on
    errorbar(roi, condition1_mean(roi), condition1_sem(roi), 'LineWidth', 2);
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
hold off
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
ylabel('Time to peak (s)')
pbaspect([1 1 1])
title('Control');

[mean_sorted, idx] = sort(condition2_mean);
condition2_mean = condition2_mean(:, idx);
ax2 = nexttile;

for roi = 1:length(ROI_inds)
    plot(roi, condition2_mean(roi), 'o', 'MarkerSize', 6);
    hold on
    errorbar(roi, condition2_mean(roi), condition2_sem(roi), 'LineWidth', 2);
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
hold off
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
ylabel('Time to peak (s)')
pbaspect([1 1 1])
title('Opto');
ylim_lim = [min([ax1.YLim ax2.YLim]), max([ax1.YLim ax2.YLim])];