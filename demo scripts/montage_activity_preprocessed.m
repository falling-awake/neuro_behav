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
% select recording session folder to be mapped (runs in about 15 min)
session_dir = uigetdir('E:\data\1photon\raw\'); % session + run, merging multiple runs is not yet supported
analysis_folder = 'E:\data\analysis';
session_parts = split(session_dir, '\');
session_name = session_parts{end-1};

tic;
if isfile(fullfile(analysis_folder, [session_name '.mat']))
    stack = load(fullfile(analysis_folder, [session_name '.mat']));
else
    disp('File not found or name is different than expected');
end
t = toc;
fprintf('Loading dFF took %f minutes \n', t/60);
% load opts, (don't forget the special case 

opts = load(fullfile(analysis_folder, session_name, 'behaviour_imaging_synched.mat'));
atlas = load(fullfile(analysis_folder, session_name, '\registered_map.mat'));
opts.registered = atlas.registered;
opts.region_acronyms = atlas.region_acronyms;
outline = opts.registered;
outline(find(opts.registered)) = 1;
opts.outline = outline;
opts.rectout = cropByBrainMask(opts.outline);
if contains(session_name, '241102')
    opts.activeTrials = ones(1, opts.N_TRIALS);
    for i = 1:length(opts.stack_idx)
        temp = opts.stack_idx{i};
        temp = floor(temp/2);
        temp = unique(temp);
        opts.stack_idx{i} = temp;
    end
    opts.fps = double(25);
end
opts.N_TRIALS = sum(~cellfun(@isempty, opts.stack_idx));
opts = getPreStim(opts);
opts = getStimDuration(opts);
opts = getActiveTrials(opts, 20); % window_size = 20
opts.stimStartFrame = round(opts.preStim*opts.fps);
outline_map = round(diff(opts.registered),1);
outline_map2 = outline_map;
inds = find(outline_map);
inds_zero = find(outline_map == 0);
outline_map2(inds) = 0;
outline_map2(inds_zero) = 1;
outline_map2(512,512) = 1;
opts.outline_map = outline_map2;
opts.fps = double(opts.fps);
baseline_range = [-1.8 -0.8];

tic;
visual_dFF = getAverageConditionStack(stack, opts, baseline_range, 'visual', 'stim_period_no_licks', 0);
tactile_dFF = getAverageConditionStack(stack, opts, baseline_range, 'somatosensory', 'stim_period_no_licks', 0);
visual_and_tactile_dFF = getAverageConditionStack(stack, opts, baseline_range, 'visual_and_somatosensory', 'stim_period_no_licks', 0);
t = toc;
fprintf('Getting average dFF took %f minutes \n', t/60);


outline_map = imcrop(opts.outline_map, opts.rectout);
outline = imcrop(opts.outline, opts.rectout);
timepoints = [-0.2, -0.1, 0, 0.1, 0.2, 0.3, 0.4, 0.5];
titles_montage = {'-150ms', '-50ms', '50ms', '150ms', '250ms', '350ms', '450ms'};
fig = figure('Name', ['dFF session ' session_name]);
tt = tiledlayout(3, length(timepoints)-1, 'TileSpacing', 'none');
fig.WindowState = 'maximized';

montage_visual = zeros(size(visual_dFF,1), size(visual_dFF, 2), length(timepoints)-1);
montage_tactile = zeros(size(tactile_dFF, 1), size(tactile_dFF, 2), length(timepoints)-1);
montage_vs = zeros(size(visual_and_tactile_dFF, 1), size(visual_and_tactile_dFF, 2), length(timepoints)-1);
for i = 1:length(timepoints)-1
    montage_visual(:,:, i) = mean(visual_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan');
    montage_tactile(:,:, i) = mean(tactile_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan');
    montage_vs(:, :, i) = mean(visual_and_tactile_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan');
end

cmap = colormap_BlueWhiteRed();
color_limit = [-0.004, 0.004]; % explore the effect of this on the plot
for i = 1:length(timepoints)-1
    subaxis(3,length(timepoints)-1,i, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(rot90(squeeze(montage_visual(:,:,i)).*outline_map.*outline, -1));
    colormap(cmap);
    set(gca, 'clim', color_limit);
    axis off
    daspect([1 1 1]);
    title(titles_montage{i});

    subaxis(3,length(timepoints)-1,i+length(timepoints)-1, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(rot90(squeeze(montage_tactile(:,:,i)).*outline_map.*outline, -1));
    colormap(cmap);
    set(gca, 'clim', color_limit);
    axis off
    daspect([1 1 1]);
    title(titles_montage{i});

    subaxis(3,length(timepoints)-1,i+2*(length(timepoints)-1), 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(rot90(squeeze(montage_vs(:,:,i)).*outline_map.*outline, -1));
    colormap(cmap);
    set(gca, 'clim', color_limit);
    axis off
    daspect([1 1 1]);
    title(titles_montage{i});
end
h = axes(fig,'visible','off'); 
c = colorbar(h,'Position',[0.93 0.168 0.022 0.7]);  % attach colorbar to h
colormap(c,cmap)
caxis(h, color_limit); 
%% z-scored
outline_map = imcrop(opts.outline_map, opts.rectout);
outline = imcrop(opts.outline, opts.rectout);
timepoints = [-0.2, -0.1, 0, 0.1, 0.2, 0.3, 0.4, 0.5];
titles_montage = {'-150ms', '-50ms', '50ms', '150ms', '250ms', '350ms', '450ms'};
fig = figure('Name', ['dFF session ' session_name]);
% tt = tiledlayout(2, length(timepoints)-1, 'TileSpacing', 'none');
fig.WindowState = 'maximized';

montage_visual_zscored = zscore(montage_visual, 0, 3);
montage_tactile_zscored = zscore(montage_tactile, 0, 3); 
montage_vs_zscored = zscore(montage_vs, 0, 3);
cmap = colormap_BlueWhiteRed();
color_limit = [-0.005, 0.005]; % explore the effect of this on the plot
for i = 1:length(timepoints)-1
    subaxis(3,length(timepoints)-1,i, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(rot90(squeeze(montage_visual_zscored(:,:,i)).*outline_map.*outline, -1));
    colormap(cmap);
    set(gca, 'clim', color_limit);
    axis off
    daspect([1 1 1]);
    title(titles_montage{i});

    subaxis(3,length(timepoints)-1,i+length(timepoints)-1, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(rot90(squeeze(montage_tactile_zscored(:,:,i)).*outline_map.*outline, -1));
    colormap(cmap);
    set(gca, 'clim', color_limit);
    axis off
    daspect([1 1 1]);
    title(titles_montage{i});

    subaxis(3,length(timepoints)-1,i+2*(length(timepoints)-1), 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
    imagesc(rot90(squeeze(montage_vs_zscored(:,:,i)).*outline_map.*outline, -1));
    colormap(cmap);
    set(gca, 'clim', color_limit);
    axis off
    daspect([1 1 1]);
    title(titles_montage{i});
end
h = axes(fig,'visible','off'); 
c = colorbar(h,'Position',[0.93 0.168 0.022 0.7]);  % attach colorbar to h
colormap(c,cmap)
caxis(h, color_limit); 