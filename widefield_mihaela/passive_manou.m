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
session_name = '240222_YA023_passive__no_cam_MG';
cd(fullfile(analysis_folder, session_name));
opts = loadOpts(analysis_folder, session_name);
if opts.fps == 0
    opts.fps = double(25);
    opts.stimStartFrame = round(opts.preStim*opts.fps);
end

mask = opts.outline;
rectout = cropByBrainMask(mask);
outline_map = imcrop(opts.outline_map, rectout);

% QUESTION: this prints the stimuli. What are the stimuli?
fprintf('List of stimuli: \n');
stimuli = unique(opts.stimulus);
for i =1:length(stimuli)
    fprintf('%s \n', stimuli{i});
end

baseline = [-1.8, -0.8]; % time in seconds relative to stimulus onset, used for dF/F calculation
tic

none = loadTrialsPreCropped(opts,'none', 'NOT');
none_dFF = calculateDFF(none, baseline, opts, false, true, 'none', false);

visual = loadTrialsPreCropped(opts,'visual', 'NOT');
visual_dFF = calculateDFF(visual, baseline, opts, false, true, 'none', false);

tactile = loadTrialsPreCropped(opts,'somatosensory', 'NOT');
tactile_dFF = calculateDFF(tactile, baseline, opts, false, true, 'none', false);

vistact = loadTrialsPreCropped(opts,'visual_and_somatosensory', 'NOT');
vistact_dFF = calculateDFF(vistact, baseline, opts, false, true, 'none', false);
toc
%%
timepoints = [0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9];
montage_visual = zeros(size(visual_dFF, 1), size(visual_dFF, 2), length(timepoints)-1);
montage_tactile = zeros(size(visual_dFF, 1), size(visual_dFF, 2), length(timepoints)-1);
montage_none = zeros(size(visual_dFF, 1), size(visual_dFF, 2), length(timepoints)-1);
montage_vistact = zeros(size(visual_dFF, 1), size(visual_dFF, 2), length(timepoints)-1);

for i = 1:length(timepoints)-1
    montage_visual(:,:, i) = mean(visual_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan');
    montage_tactile(:,:, i) = mean(tactile_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan');
    montage_vistact(:,:, i) = mean(vistact_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan');
    montage_none(:,:, i) = mean(none_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan');
end
%%

titles_montage = {'50ms', '150ms', '250ms', '350ms', '450ms', '550ms', '650ms', '750ms', '850ms'};
fig = figure('Name', 'dFF montage');
% tt = tiledlayout(4, length(timepoints)-1, 'TileSpacing', 'none');
fig.WindowState = 'maximized';
constant = length(timepoints)-1;
cmap = colormap_BlueWhiteRed();
color_limit = [-0.025, 0.025]; % explore the effect of this on the plot
for i = 1:length(timepoints)-1
    subaxis(4,constant,i, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(rot90(squeeze(montage_visual(:,:,i)).*outline_map, -1));
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title(titles_montage{i});

    subaxis(4,constant,i+constant, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(rot90(squeeze(montage_tactile(:,:,i)).*outline_map, -1));
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title(titles_montage{i});

    subaxis(4,constant,i + 2*constant, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(rot90(squeeze(montage_vistact(:,:,i)).*outline_map, -1));
    colormap(cmap);
    daspect([1 1 1])
    set(gca, 'clim', color_limit);
    axis off
    title(titles_montage{i});

    subaxis(4,constant,i+3*constant, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(rot90(squeeze(montage_none(:,:,i)).*outline_map, -1));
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