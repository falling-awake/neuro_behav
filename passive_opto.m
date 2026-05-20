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

%% Plotting atlas alignment on actual data. Session 1
% TASK 3: How many trials are in this session 1? How many trials are in
% session 2? There are 8 conditions in the data (you will see later). Do
% you think the number of trials can significantly affect results (e.g.,
% comparison between conditions) and why?
analysis_folder = 'E:\data\analysis';
session_name = '240527_MG036_passive__no_cam_MG';
cd(fullfile(analysis_folder, session_name));
opts = loadOpts(analysis_folder, session_name);

mask = opts.outline;
rectout = cropByBrainMask(mask);
outline_map = imcrop(opts.outline_map, rectout);
outline_cropped = imcrop(opts.outline, rectout);

% QUESTION: this prints the stimuli. What are the stimuli?
fprintf('List of stimuli: \n');
stimuli = unique(opts.stimulus);
for i =1:length(stimuli)
    fprintf('%s \n', stimuli{i});
end

baseline = [-1.8, -0.8]; % time in seconds relative to stimulus onset, used for dF/F calculation
tic
none_opto = loadTrialsPreCropped(opts,'none', 1);
none_dFF_opto = calculateDFF(none_opto, baseline, opts, false, true, 'none', false);
none = loadTrialsPreCropped(opts,'none', 0);
none_dFF = calculateDFF(none, baseline, opts, false, true, 'none', false);

visual_opto = loadTrialsPreCropped(opts,'visual', 1);
visual_dFF_opto = calculateDFF(visual_opto, baseline, opts, false, true, 'none', false);
visual = loadTrialsPreCropped(opts,'visual', 0);
visual_dFF = calculateDFF(visual, baseline, opts, false, true, 'none', false);

tactile_opto = loadTrialsPreCropped(opts,'somatosensory', 1);               
tactile_dFF_opto = calculateDFF(tactile_opto, baseline, opts, false, true, 'none', false);
tactile = loadTrialsPreCropped(opts,'somatosensory', 0);
tactile_dFF = calculateDFF(tactile, baseline, opts, false, true, 'none', false);


vistact_opto = loadTrialsPreCropped(opts,'visual_and_somatosensory', 1);
vistact_dFF_opto = calculateDFF(vistact_opto, baseline, opts, false, true, 'none', false);
vistact = loadTrialsPreCropped(opts,'visual_and_somatosensory', 0);
vistact_dFF = calculateDFF(vistact, baseline, opts, false, true, 'none', false);
toc
%% plot average response per condition
duration = 0.5; % sec from stim onset
fig = figure('Name', 'Average dF/F per condition');
tt = tiledlayout(2, 4, 'TileSpacing', 'tight');
fig.WindowState = 'maximized';
cmap = colormap_BlueWhiteRed();
color_limit = [-0.04, 0.04]; % explore the effect of this on the plot


nexttile
data = squeeze(mean(visual_dFF(:,:,opts.stimStartFrame:opts.stimStartFrame+round(opts.fps*duration)), 3, 'omitnan'));
imagesc(rot90(data.*outline_map,  -1));
daspect([1 1 1]);
colormap(cmap)
set(gca, 'clim', color_limit);
axis off
title('Visual stimulus control', 'FontSize', 18);

nexttile
data = squeeze(mean(tactile_dFF(:,:,opts.stimStartFrame:opts.stimStartFrame+round(opts.fps*duration)), 3, 'omitnan'));
imagesc(rot90(data.*outline_map,  -1));
daspect([1 1 1]);
colormap(cmap)
set(gca, 'clim', color_limit);
axis off
title('Tactile stimulus control', 'FontSize',18);

nexttile
data = squeeze(mean(vistact_dFF(:,:,opts.stimStartFrame:opts.stimStartFrame+round(opts.fps*duration)), 3, 'omitnan'));
imagesc(rot90(data.*outline_map,  -1));
daspect([1 1 1]);
colormap(cmap)
set(gca, 'clim', color_limit);
axis off
title('Visual+Tactile stimulus control', 'FontSize',18);

nexttile
data = squeeze(mean(none_dFF(:,:,opts.stimStartFrame:opts.stimStartFrame+round(opts.fps*duration)), 3, 'omitnan'));
imagesc(rot90(data.*outline_map,  -1));
daspect([1 1 1]);
colormap(cmap)
set(gca, 'clim', color_limit);
axis off
title('None stimulus control', 'FontSize',18);


nexttile
data = squeeze(mean(visual_dFF_opto(:,:,opts.stimStartFrame:opts.stimStartFrame+round(opts.fps*duration)), 3, 'omitnan'));
imagesc(rot90(data.*outline_map,  -1));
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
imagesc(rot90(data.*outline_map,  -1));
daspect([1 1 1]);
colormap(cmap)
set(gca, 'clim', color_limit);
axis off
title('Visual+Tactile stimulus OPTO', 'FontSize',18);


nexttile
data = squeeze(mean(none_dFF_opto(:,:,opts.stimStartFrame:opts.stimStartFrame+round(opts.fps*duration)), 3, 'omitnan'));
imagesc(rot90(data.*outline_map,  -1));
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
%% plot difference (opto - control)
duration = 0.5; % sec from stim onset
fig = figure('Name', 'Delta Opto dF/F (Opto-Control) YA024');
tt = tiledlayout(1, 4, 'TileSpacing', 'tight');
fig.WindowState = 'maximized';
cmap = colormap_BlueWhiteRed();
color_limit = [-0.02, 0.02]; % explore the effect of this on the plot


nexttile
control = squeeze(mean(visual_dFF(:,:,opts.stimStartFrame:opts.stimStartFrame+round(opts.fps*duration)), 3, 'omitnan'));
opto = squeeze(mean(visual_dFF_opto(:,:,opts.stimStartFrame:opts.stimStartFrame+round(opts.fps*duration)), 3, 'omitnan'));
imagesc(rot90((opto-control).*outline_map.*outline_cropped,  -1));
daspect([1 1 1]);
colormap(cmap)
set(gca, 'clim', color_limit);
axis off
title('Visual stimulus', 'FontSize', 18);


nexttile
control = squeeze(mean(tactile_dFF(:,:,opts.stimStartFrame:opts.stimStartFrame+round(opts.fps*duration)), 3, 'omitnan'));
opto = squeeze(mean(tactile_dFF_opto(:,:,opts.stimStartFrame:opts.stimStartFrame+round(opts.fps*duration)), 3, 'omitnan'));
imagesc(rot90((opto-control).*outline_map.*outline_cropped,  -1));
daspect([1 1 1]);
colormap(cmap)
set(gca, 'clim', color_limit);
axis off
title('Tactile stimulus', 'FontSize', 18);

nexttile
control = squeeze(mean(vistact_dFF(:,:,opts.stimStartFrame:opts.stimStartFrame+round(opts.fps*duration)), 3, 'omitnan'));
opto = squeeze(mean(vistact_dFF_opto(:,:,opts.stimStartFrame:opts.stimStartFrame+round(opts.fps*duration)), 3, 'omitnan'));
imagesc(rot90((opto-control).*outline_map.*outline_cropped,  -1));
daspect([1 1 1]);
colormap(cmap)
set(gca, 'clim', color_limit);
axis off
title('Visual+Tactile stimulus', 'FontSize', 18);

nexttile
control = squeeze(mean(none_dFF(:,:,opts.stimStartFrame:opts.stimStartFrame+round(opts.fps*duration)), 3, 'omitnan'));
opto = squeeze(mean(none_dFF_opto(:,:,opts.stimStartFrame:opts.stimStartFrame+round(opts.fps*duration)), 3, 'omitnan'));
imagesc(rot90((opto-control).*outline_map.*outline_cropped,  -1));
daspect([1 1 1]);
colormap(cmap)
set(gca, 'clim', color_limit);
axis off
title('None stimulus', 'FontSize', 18);


h = axes(fig,'visible','off'); 
c = colorbar(h,'Position',[0.93 0.168 0.022 0.7]);  % attach colorbar to h
c.FontSize = 14;
colormap(c,cmap)
caxis(h, color_limit); 


%% plot timecourse figure
timepoints = [0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9];
montage_opto_visual = zeros(size(visual_dFF_opto,1), size(visual_dFF_opto, 2), length(timepoints)-1);
montage_visual = zeros(size(visual_dFF, 1), size(visual_dFF, 2), length(timepoints)-1);

montage_opto_tactile = zeros(size(visual_dFF_opto,1), size(visual_dFF_opto, 2), length(timepoints)-1);
montage_tactile = zeros(size(visual_dFF, 1), size(visual_dFF, 2), length(timepoints)-1);

montage_opto_none = zeros(size(visual_dFF_opto,1), size(visual_dFF_opto, 2), length(timepoints)-1);
montage_none = zeros(size(visual_dFF, 1), size(visual_dFF, 2), length(timepoints)-1);

montage_opto_vistact = zeros(size(visual_dFF_opto,1), size(visual_dFF_opto, 2), length(timepoints)-1);
montage_vistact = zeros(size(visual_dFF, 1), size(visual_dFF, 2), length(timepoints)-1);

for i = 1:length(timepoints)-1
    montage_opto_visual(:,:, i) = mean(visual_dFF_opto(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan');
    montage_visual(:,:, i) = mean(visual_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan');

    montage_opto_tactile(:,:, i) = mean(tactile_dFF_opto(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan');
    montage_tactile(:,:, i) = mean(tactile_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan');

    montage_opto_vistact(:,:, i) = mean(vistact_dFF_opto(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan');
    montage_vistact(:,:, i) = mean(vistact_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan');

    montage_opto_none(:,:, i) = mean(none_dFF_opto(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan');
    montage_none(:,:, i) = mean(none_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan');
end
%%
titles_montage = {'50ms', '150ms', '250ms', '350ms', '450ms', '550ms', '650ms', '750ms', '850ms'};
fig = figure('Name', 'dFF montage');
tt = tiledlayout(4, 2*(length(timepoints)-1), 'TileSpacing', 'none');
fig.WindowState = 'maximized';

cmap = colormap_BlueWhiteRed();
color_limit = [-0.025, 0.025]; % explore the effect of this on the plot
for i = 1:length(timepoints)-1
    subaxis(4,2*(length(timepoints)),i, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(rot90(squeeze(montage_visual(:,:,i)).*outline_map.*BW, -1));
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title(titles_montage{i});

    subaxis(4,2*(length(timepoints)),i+length(timepoints)+1, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(rot90(squeeze(montage_opto_visual(:,:,i)).*outline_map.*BW, -1));
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title(titles_montage{i});

    subaxis(4,2*(length(timepoints)),i+2*length(timepoints), 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(rot90(squeeze(montage_tactile(:,:,i)).*outline_map.*BW, -1));
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title(titles_montage{i});

    subaxis(4,2*(length(timepoints)),i+3*length(timepoints)+1, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(rot90(squeeze(montage_opto_tactile(:,:,i)).*outline_map.*BW, -1));
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title(titles_montage{i});

    subaxis(4,2*(length(timepoints)),i+4*length(timepoints), 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(rot90(squeeze(montage_vistact(:,:,i)).*outline_map.*BW, -1));
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title(titles_montage{i});

    subaxis(4,2*(length(timepoints)),i+5*length(timepoints)+1, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(rot90(squeeze(montage_opto_vistact(:,:,i)).*outline_map.*BW, -1));
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title(titles_montage{i});

    subaxis(4,2*(length(timepoints)),i+6*length(timepoints), 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(rot90(squeeze(montage_none(:,:,i)).*outline_map.*BW, -1));
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title(titles_montage{i});

    subaxis(4,2*(length(timepoints)),i+7*length(timepoints)+1, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(rot90(squeeze(montage_opto_none(:,:,i)).*outline_map.*BW, -1));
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

