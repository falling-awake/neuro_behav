% to run a cell in MATLAB, press Ctrl + Enter
% to get description of what a function in matlab does, type help function.
% Example help strcmp

% You need to save every plot you get.
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
current_folder = mfilename('fullpath');
if contains(current_folder,'LiveEditorEvaluationHelper')
    current_folder = matlab.desktop.editor.getActiveFilename;
end
disp(current_folder);
root_folder = fileparts(current_folder);
addpath(genpath(root_folder));
% reminder of cortical regions
fname_atlas = fullfile(root_folder, 'utils', 'dorsal_cortex_ccf_labels.json');
ccf_regions = readJson(fname_atlas);
for i = 1:length(ccf_regions)
    fprintf('%s -> %s \n', ccf_regions(i).acronym,ccf_regions(i).name)  
end
%% Plotting atlas alignment on actual data. Session 1

analysis_folder = 'E:\data\analysis';
session_name = '240503_YA021_rewardVisual_opto__no_cam_MG';
cd(fullfile(analysis_folder, session_name));
opts = loadOpts(analysis_folder, session_name);
opts = getActiveTrials(opts, 20); % window_size = 20

mask = opts.outline;
rectout = cropByBrainMask(mask);
outline_map = imcrop(opts.outline_map, rectout);
outline = imcrop(opts.outline, rectout);
%% dFF per stimulus - condition (opto vs control). Trials selected based on licking patterns (no licks [-0.2s 0.5s] relative to stim onset)

baseline = [-1.8, -0.8]; % time in seconds relative to stimulus onset, used for dF/F calculation
tic
none_opto = loadTrialsPreCropped(opts,'none', 'outcome', 1, 'stim_period_no_licks', 0.5);
none_dFF_opto = calculateDFF(none_opto, baseline, opts, false, true, 'none', false);
none = loadTrialsPreCropped(opts,'none', 'outcome', 0, 'stim_period_no_licks', 0.5);
none_dFF = calculateDFF(none, baseline, opts, false, true, 'none', false);

visual_opto = loadTrialsPreCropped(opts,'visual', 'outcome', 1, 'stim_period_no_licks', 0.5);
visual_dFF_opto = calculateDFF(visual_opto, baseline, opts, false, true, 'none', false);
visual = loadTrialsPreCropped(opts,'visual', 'outcome', 0, 'stim_period_no_licks', 0.5);
visual_dFF = calculateDFF(visual, baseline, opts, false, true, 'none', false);

tactile_opto = loadTrialsPreCropped(opts,'somatosensory', 'outcome', 1, 'stim_period_no_licks', 0.5);               
tactile_dFF_opto = calculateDFF(tactile_opto, baseline, opts, false, true, 'none', false);
tactile = loadTrialsPreCropped(opts,'somatosensory', 'outcome', 0, 'stim_period_no_licks', 0.5);
tactile_dFF = calculateDFF(tactile, baseline, opts, false, true, 'none', false);


vistact_opto = loadTrialsPreCropped(opts,'visual_and_somatosensory', 'outcome', 1, 'stim_period_no_licks', 0.5);
vistact_dFF_opto = calculateDFF(vistact_opto, baseline, opts, false, true, 'none', false);
vistact = loadTrialsPreCropped(opts,'visual_and_somatosensory', 'outcome', 0, 'stim_period_no_licks', 0.5);
vistact_dFF = calculateDFF(vistact, baseline, opts, false, true, 'none', false);
toc
%% plot average response per condition 0.5s
duration = 0.5; % sec from stim onset
fig = figure('Name', 'Average dF/F per condition');
tt = tiledlayout(2, 4, 'TileSpacing', 'tight');
fig.WindowState = 'maximized';
cmap = colormap_BlueWhiteRed();
color_limit = [-0.02, 0.02]; % ADJUST THIS


nexttile
data = squeeze(mean(visual_dFF(:,:,opts.stimStartFrame:opts.stimStartFrame+round(opts.fps*duration)), 3, 'omitnan'));
imagesc(rot90(data.*outline_map.*outline,  -1));
daspect([1 1 1]);
colormap(cmap)
set(gca, 'clim', color_limit);
axis off
title('Visual stimulus control', 'FontSize', 18);

nexttile
data = squeeze(mean(tactile_dFF(:,:,opts.stimStartFrame:opts.stimStartFrame+round(opts.fps*duration)), 3, 'omitnan'));
imagesc(rot90(data.*outline_map.*outline,  -1));
daspect([1 1 1]);
colormap(cmap)
set(gca, 'clim', color_limit);
axis off
title('Tactile stimulus control', 'FontSize',18);

nexttile
data = squeeze(mean(vistact_dFF(:,:,opts.stimStartFrame:opts.stimStartFrame+round(opts.fps*duration)), 3, 'omitnan'));
imagesc(rot90(data.*outline_map.*outline,  -1));
daspect([1 1 1]);
colormap(cmap)
set(gca, 'clim', color_limit);
axis off
title('Visual+Tactile stimulus control', 'FontSize',18);

nexttile
data = squeeze(mean(none_dFF(:,:,opts.stimStartFrame:opts.stimStartFrame+round(opts.fps*duration)), 3, 'omitnan'));
imagesc(rot90(data.*outline_map.*outline,  -1));
daspect([1 1 1]);
colormap(cmap)
set(gca, 'clim', color_limit);
axis off
title('None stimulus control', 'FontSize',18);


nexttile
data = squeeze(mean(visual_dFF_opto(:,:,opts.stimStartFrame:opts.stimStartFrame+round(opts.fps*duration)), 3, 'omitnan'));
imagesc(rot90(data.*outline_map.*outline,  -1));
daspect([1 1 1]);
colormap(cmap)
set(gca, 'clim', color_limit);
axis off
title('Visual stimulus OPTO', 'FontSize',18);


nexttile
data = squeeze(mean(tactile_dFF_opto(:,:,opts.stimStartFrame:opts.stimStartFrame+round(opts.fps*duration)), 3, 'omitnan'));
imagesc(rot90(data.*outline_map,  -1));
daspect([1 1 1]);
colormap(cmap)
set(gca, 'clim', color_limit);
axis off
title('Tactile stimulus OPTO', 'FontSize',18);

nexttile
data = squeeze(mean(vistact_dFF_opto(:,:,opts.stimStartFrame:opts.stimStartFrame+round(opts.fps*duration)), 3, 'omitnan'));
imagesc(rot90(data.*outline_map.*outline,  -1));
daspect([1 1 1]);
colormap(cmap)
set(gca, 'clim', color_limit);
axis off
title('Visual+Tactile stimulus OPTO', 'FontSize',18);


nexttile
data = squeeze(mean(none_dFF_opto(:,:,opts.stimStartFrame:opts.stimStartFrame+round(opts.fps*duration)), 3, 'omitnan'));
imagesc(rot90(data.*outline_map.*outline,  -1));
daspect([1 1 1]);
colormap(cmap)
set(gca, 'clim', color_limit);
axis off
title('None stimulus OPTO', 'FontSize',18);

h = axes(fig,'visible','off'); 
c = colorbar(h,'Position',[0.93 0.168 0.022 0.7]);  % attach colorbar to h
c.FontSize = 14;
colormap(c,cmap)
caxis(h, color_limit); 

%% plot timecourse figure 
timepoints = [0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9];
montage_opto_visual = zeros(size(visual_dFF_opto,2), size(visual_dFF_opto, 1), length(timepoints)-1);
montage_visual = zeros(size(visual_dFF, 2), size(visual_dFF, 1), length(timepoints)-1);

montage_opto_tactile = zeros(size(visual_dFF_opto,2), size(visual_dFF_opto, 1), length(timepoints)-1);
montage_tactile = zeros(size(visual_dFF, 2), size(visual_dFF, 1), length(timepoints)-1);

montage_opto_none = zeros(size(visual_dFF_opto,2), size(visual_dFF_opto, 1), length(timepoints)-1);
montage_none = zeros(size(visual_dFF, 2), size(visual_dFF, 1), length(timepoints)-1);

montage_opto_vistact = zeros(size(visual_dFF_opto,2), size(visual_dFF_opto, 1), length(timepoints)-1);
montage_vistact = zeros(size(visual_dFF, 2), size(visual_dFF, 1), length(timepoints)-1);

for i = 1:length(timepoints)-1
    montage_opto_visual(:,:, i) = rot90(mean(visual_dFF_opto(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan').*outline_map.*outline, -1);
    montage_visual(:,:, i) = rot90(mean(visual_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan').*outline_map.*outline, -1);

    montage_opto_tactile(:,:, i) = rot90(mean(tactile_dFF_opto(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan').*outline_map.*outline, -1);
    montage_tactile(:,:, i) = rot90(mean(tactile_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan').*outline_map.*outline, -1);

    montage_opto_vistact(:,:, i) = rot90(mean(vistact_dFF_opto(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan').*outline_map.*outline, -1);
    montage_vistact(:,:, i) = rot90(mean(vistact_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan').*outline_map.*outline, -1);

    montage_opto_none(:,:, i) = rot90(mean(none_dFF_opto(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan').*outline_map.*outline, -1);
    montage_none(:,:, i) = rot90(mean(none_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan').*outline_map.*outline, -1);
end
%% plot timecourse of dFF
titles_montage = {'50ms', '150ms', '250ms', '350ms', '450ms', '550ms', '650ms', '750ms', '850ms'};
fig = figure('Name', 'dFF montage');
tt = tiledlayout(4, 5, 'TileSpacing', 'none');
fig.WindowState = 'maximized';

cmap = colormap_BlueWhiteRed();
color_limit = [-0.02, 0.02]; % ADJUST THIS
subplot(4,5,1)
axis off
textdisplay = 'Stimulus: Visual';
text(0.05,0.5,textdisplay,'Interpreter', 'none','Units','Normalized');

subplot(4,5,[2,3])
montage(montage_visual, 'Size', [1 size(montage_visual, 3)])
colormap(cmap)
set(gca, 'clim', color_limit);
title('Control')

subplot(4,5,[4,5])
montage(montage_opto_visual, 'Size', [1 size(montage_opto_visual, 3)])
colormap(cmap)
set(gca, 'clim', color_limit);
title('Opto')

subplot(4,5,6)
axis off
textdisplay = 'Stimulus: Tactile';
text(0.05,0.5,textdisplay,'Interpreter', 'none','Units','Normalized');

subplot(4,5,[7,8])
montage(montage_tactile, 'Size', [1 size(montage_tactile, 3)])
colormap(cmap)
set(gca, 'clim', color_limit);
title('Control')

subplot(4,5, [9,10])
montage(montage_opto_tactile, 'Size', [1 size(montage_opto_tactile, 3)])
colormap(cmap)
set(gca, 'clim', color_limit);
title('Opto')

subplot(4,5,11)
axis off
textdisplay = 'Stimulus: Visual + Tactile';
text(0.05,0.5,textdisplay,'Interpreter', 'none','Units','Normalized');

subplot(4,5, [12, 13])
montage(montage_vistact, 'Size', [1 size(montage_vistact, 3)])
colormap(cmap)
set(gca, 'clim', color_limit);
title('Control')

subplot(4,5, [14,15])
montage(montage_opto_vistact, 'Size', [1 size(montage_opto_vistact, 3)])
colormap(cmap)
set(gca, 'clim', color_limit);
title('Opto')

subplot(4,5, 16)
axis off
textdisplay = 'Stimulus: None';
text(0.05,0.5,textdisplay,'Interpreter', 'none','Units','Normalized');

subplot(4,5, [17,18])
montage(montage_vistact, 'Size', [1 size(montage_vistact, 3)])
colormap(cmap)
set(gca, 'clim', color_limit);
title('Control')

subplot(4,5, [19,20])
montage(montage_opto_vistact, 'Size', [1 size(montage_vistact, 3)])
colormap(cmap)
set(gca, 'clim', color_limit);
title('Opto')

h = axes(fig,'visible','off'); 
c = colorbar(h,'Position',[0.93 0.168 0.022 0.7]);  % attach colorbar to h
colormap(c,cmap)
caxis(h, color_limit); 

%% another way to plot (as in passive)

titles_montage = {'50ms', '150ms', '250ms', '350ms', '450ms', '550ms', '650ms', '750ms', '850ms'};
fig = figure('Name', 'dFF montage');
tt = tiledlayout(4, 2*(length(timepoints))-1, 'TileSpacing', 'none');
fig.WindowState = 'maximized';

for i = 1:length(timepoints)-1
    subaxis(4,2*(length(timepoints)),i, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(squeeze(montage_visual(:,:,i)));
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title(titles_montage{i});

    subaxis(4,2*(length(timepoints)),i+length(timepoints)+1, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(squeeze(montage_opto_visual(:,:,i)));
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title(titles_montage{i});

    subaxis(4,2*(length(timepoints)),i+2*length(timepoints), 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(squeeze(montage_tactile(:,:,i)));
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title(titles_montage{i});

    subaxis(4,2*(length(timepoints)),i+3*length(timepoints)+1, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(squeeze(montage_opto_tactile(:,:,i)));
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title(titles_montage{i});

    subaxis(4,2*(length(timepoints)),i+4*length(timepoints), 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(squeeze(montage_vistact(:,:,i)));
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title(titles_montage{i});

    subaxis(4,2*(length(timepoints)),i+5*length(timepoints)+1, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(squeeze(montage_opto_vistact(:,:,i)));
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title(titles_montage{i});

    subaxis(4,2*(length(timepoints)),i+6*length(timepoints), 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(squeeze(montage_none(:,:,i)));
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title(titles_montage{i});

    subaxis(4,2*(length(timepoints)),i+7*length(timepoints)+1, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(squeeze(montage_opto_none(:,:,i)));
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title(titles_montage{i});
end
h = axes(fig,'visible','off'); 
c = colorbar(h,'Position',[0.93 0.168 0.022 0.7]);  % attach colorbar to h
colormap(c,cmap)
caxis(h, color_limit); 

%% ROI timecourse plots
ROI_mat = load(fullfile(analysis_folder, session_name, 'ROI_mat.mat'));
field = fieldnames(ROI_mat);
ROI_mat = ROI_mat.(field{1});

% region timecourses are in F levels, calculate the dF/F
baseline_range = [-1.8 -0.8];
baseline_inds = round(double((opts.preStim+baseline_range)).*double(opts.fps));
ROI_mat_dFF = zeros(size(ROI_mat));
for trial_i = 1:size(ROI_mat, 1)
    for roi_i = 1:size(ROI_mat, 2)
        trial_vector = squeeze(ROI_mat(trial_i, roi_i, :))';
        f0 = nanmean(trial_vector(baseline_inds(1)+1:baseline_inds(2)));
        ROI_mat_dFF(trial_i, roi_i, :) = (trial_vector-f0)./f0;
    end
end

%% Maybe explore other regions too, based on what you see in dFF
ROIs_interest = {'VISp', 'VISa', 'VISrl', 'VISal', 'SSp-bfd'}; % change based on dFF pictures
fig = figure('Name', 'dFF ROI timecourses');
fig.WindowState = 'maximized';
tiledLayout = tiledlayout(4, length(ROIs_interest)+1, 'TileSpacing', 'tight', 'Padding', 'tight');
ROI_inds = zeros(1, length(ROIs_interest));
for i = 1:length(ROI_inds)
    ROI_inds(i) = find(strcmp(ROIs_interest{i}, opts.region_acronyms));
end
n_cols = length(ROIs_interest)+1;
stim_period_no_licks = 0.5;
timeBeforeStimOnset = 0;
licks_stim = arrayfun(@(x) sum((opts.licks{x} >= opts.trial_timing{x}.photoindicator-round(timeBeforeStimOnset*opts.fps)) & (opts.licks{x} <=opts.trial_timing{x}.photoindicator + stim_period_no_licks)), 1:length(opts.licks));
trials_nolick = find(licks_stim==0);
active_imaged = intersect(find(opts.imaged), find(opts.activeTrials));
trials_nolick = intersect(active_imaged, trials_nolick);
orange_color = [0.9290 0.6940 0.1250]; % opto timecourse
blue_color = [0 0.4470 0.7410]; % control timecourse

subplot(4, n_cols, 1);
axis off
textdisplay = 'Stimulus: Visual';
text(0.05,0.5,textdisplay,'Interpreter', 'none','Units','Normalized');

stimulus = 'visual';
for i = 1:length(ROIs_interest)
    ax = subplot(4, n_cols, i+1);
    stim_inds = find(strcmp(opts.stimulus, stimulus));
    inds_opto = intersect(stim_inds, find(opts.opto == 1));
    inds_opto = intersect(inds_opto, trials_nolick);
    
    inds_control = intersect(stim_inds, find(opts.opto == 0));
    inds_control = intersect(inds_control, trials_nolick);
    plotROITimecourse(ax,opts, ROI_mat_dFF, inds_control, ROI_inds(i), blue_color);
    hold on
    plotROITimecourse(ax,opts, ROI_mat_dFF, inds_opto, ROI_inds(i), orange_color);
    xlabel('Time (s)');
    ylabel('dFF Amplitude')
    xline(0, 'LineWidth', 2)
    title(opts.region_acronyms{ROI_inds(i)})
end

subplot(4, n_cols, length(ROIs_interest)+2);
axis off
textdisplay = 'Stimulus: Tactile';
text(0.05,0.5,textdisplay,'Interpreter', 'none','Units','Normalized');

stimulus = 'somatosensory';
for i = 1:length(ROIs_interest)
    ax = subplot(4, n_cols, i+2+length(ROIs_interest));
    stim_inds = find(strcmp(opts.stimulus, stimulus));
    inds_opto = intersect(stim_inds, find(opts.opto == 1));
    inds_opto = intersect(inds_opto, trials_nolick);
    
    inds_control = intersect(stim_inds, find(opts.opto == 0));
    inds_control = intersect(inds_control, trials_nolick);
    plotROITimecourse(ax,opts, ROI_mat_dFF, inds_control, ROI_inds(i), blue_color);
    hold on
    plotROITimecourse(ax,opts, ROI_mat_dFF, inds_opto, ROI_inds(i), orange_color);
    xlabel('Time (s)');
    ylabel('dFF Amplitude')
    xline(0, 'LineWidth', 2)
    title(opts.region_acronyms{ROI_inds(i)})
end

subplot(4, n_cols, 2*(length(ROIs_interest)+1)+1);
axis off
textdisplay = 'Stimulus: Visual + Tactile';
text(0.05,0.5,textdisplay,'Interpreter', 'none','Units','Normalized');

stimulus = 'visual_and_somatosensory';
for i = 1:length(ROIs_interest)
    ax = subplot(4, n_cols, i+3+2*(length(ROIs_interest)));
    stim_inds = find(strcmp(opts.stimulus, stimulus));
    inds_opto = intersect(stim_inds, find(opts.opto == 1));
    inds_opto = intersect(inds_opto, trials_nolick);
    
    inds_control = intersect(stim_inds, find(opts.opto == 0));
    inds_control = intersect(inds_control, trials_nolick);
    plotROITimecourse(ax,opts, ROI_mat_dFF, inds_control, ROI_inds(i), blue_color);
    hold on
    plotROITimecourse(ax,opts, ROI_mat_dFF, inds_opto, ROI_inds(i), orange_color);
    xlabel('Time (s)');
    ylabel('dFF Amplitude')
    xline(0, 'LineWidth', 2)
    title(opts.region_acronyms{ROI_inds(i)})
end

subplot(4, n_cols, 3*(length(ROIs_interest))+1+3);
axis off
textdisplay = 'Stimulus: None';
text(0.05,0.5,textdisplay,'Interpreter', 'none','Units','Normalized');

stimulus = 'none';
for i = 1:length(ROIs_interest)
    ax = subplot(4, n_cols, i+4+3*(length(ROIs_interest)));
    stim_inds = find(strcmp(opts.stimulus, stimulus));
    inds_opto = intersect(stim_inds, find(opts.opto == 1));
    inds_opto = intersect(inds_opto, trials_nolick);
    
    inds_control = intersect(stim_inds, find(opts.opto == 0));
    inds_control = intersect(inds_control, trials_nolick);
    plotROITimecourse(ax,opts, ROI_mat_dFF, inds_control, ROI_inds(i), blue_color);
    hold on
    plotROITimecourse(ax,opts, ROI_mat_dFF, inds_opto, ROI_inds(i), orange_color);
    xlabel('Time (s)');
    ylabel('dFF Amplitude')
    xline(0, 'LineWidth', 2)
    title(opts.region_acronyms{ROI_inds(i)})
end

axesHandles = findobj(fig, 'Type', 'axes');
ylims = get(axesHandles, 'ylim');
ymax = cellfun(@max, ylims);
ymax(ymax==1) = 0;
common_lims = [min(cellfun(@min, ylims)), max(ymax)];
set(axesHandles, 'YLim', common_lims)

%%
function plotROITimecourse(ax,opts, matData, condition_inds, ROI_ind, color_id)
    roi_data = squeeze(matData(condition_inds, ROI_ind, :)); 
    y = mean(roi_data);
    x = (1:length(y))*(1/opts.fps)-opts.preStim; %time in min
    std_data = std(roi_data);
    sem_data = std_data/sqrt(size(roi_data,1));
    curve1 = y + sem_data;
    curve2 = y - sem_data;
    x2 = [x, fliplr(x)];
    inBetween = [curve1, fliplr(curve2)];
    fill(ax, x2, inBetween, color_id, 'FaceAlpha',0.5);
    hold on;
    plot(ax, x, y, 'Color', color_id, 'LineWidth', 2);
    hold on
end

