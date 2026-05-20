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
session_name = '240416_MP003_passiveReward_monocular__no_cam_MG';
cd(fullfile(analysis_folder, session_name));
opts = loadOpts(analysis_folder, session_name);
if opts.fps == 0
    opts.fps = double(25);
    opts.stimStartFrame = round(opts.preStim*opts.fps);
end
if isfile(fullfile(analysis_folder, session_name, 'masks.mat'))
    masks = load(fullfile(analysis_folder, session_name, 'masks.mat'));
    BW = masks.BW;
end

rectout = cropByBrainMask(opts.outline);
outline_map = imcrop(opts.outline_map, rectout);

baseline = [-1.8, -0.8]; % time in seconds relative to stimulus onset, used for dF/F calculation
tic

none = loadTrialsPreCropped(opts,'none', 'NOT');
none_dFF = calculateDFF(none, baseline, opts, false, true, 'none', false);

none_ar = loadTrialsPreCropped(opts,'none', 'AR');
none_ar_dFF = calculateDFF(none_ar, baseline, opts, false, true, 'none', false);

visual = loadTrialsPreCropped(opts,'visual', 'NOT');
visual_dFF = calculateDFF(visual, baseline, opts, false, true, 'none', false);

visual_ar = loadTrialsPreCropped(opts,'visual', 'AR');
visual_ar_dFF = calculateDFF(visual_ar, baseline, opts, false, true, 'none', false);

tactile = loadTrialsPreCropped(opts,'somatosensory', 'NOT');
tactile_dFF = calculateDFF(tactile, baseline, opts, false, true, 'none', false);

tactile_ar = loadTrialsPreCropped(opts,'somatosensory', 'AR');
tactile_ar_dFF = calculateDFF(tactile_ar, baseline, opts, false, true, 'none', false);

vistact = loadTrialsPreCropped(opts,'visual_and_somatosensory', 'NOT');
vistact_dFF = calculateDFF(vistact, baseline, opts, false, true, 'none', false);

vistact_ar = loadTrialsPreCropped(opts,'visual_and_somatosensory', 'AR');
vistact_ar_dFF = calculateDFF(vistact_ar, baseline, opts, false, true, 'none', false);
toc

timepoints = [-0.2, -0.1, 0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6];
montage_visual = zeros(size(visual_dFF, 2), size(visual_dFF, 1), length(timepoints)-1);
montage_visual_ar = zeros(size(visual_dFF, 2), size(visual_dFF, 1), length(timepoints)-1);
montage_tactile = zeros(size(visual_dFF, 2), size(visual_dFF, 1), length(timepoints)-1);
montage_tactile_ar = zeros(size(visual_dFF, 2), size(visual_dFF, 1), length(timepoints)-1);
montage_none = zeros(size(visual_dFF, 2), size(visual_dFF, 1), length(timepoints)-1);
montage_none_ar = zeros(size(visual_dFF, 2), size(visual_dFF, 1), length(timepoints)-1);
montage_vistact = zeros(size(visual_dFF, 2), size(visual_dFF, 1), length(timepoints)-1);
montage_vistact_ar = zeros(size(visual_dFF, 2), size(visual_dFF, 1), length(timepoints)-1);


if exist('BW', 'var')
    for i = 1:length(timepoints)-1
        montage_visual(:,:, i) = rot90(squeeze(mean(visual_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map.*BW, -1);
        montage_visual_ar(:,:, i) = rot90(squeeze(mean(visual_ar_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map.*BW, -1);
        montage_tactile(:,:, i) = rot90(squeeze(mean(tactile_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map.*BW, -1);
        montage_tactile_ar(:,:, i) = rot90(squeeze(mean(tactile_ar_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map.*BW, -1);
        montage_vistact(:,:, i) = rot90(squeeze(mean(vistact_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map.*BW, -1);
        montage_vistact_ar(:,:, i) = rot90(squeeze(mean(vistact_ar_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map.*BW, -1);
        montage_none(:,:, i) = rot90(squeeze(mean(none_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map.*BW, -1);
        montage_none_ar(:,:, i) = rot90(squeeze(mean(none_ar_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map.*BW, -1);
    end
else
    for i = 1:length(timepoints)-1
        montage_visual(:,:, i) = rot90(squeeze(mean(visual_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map, -1);
        montage_visual_ar(:,:, i) = rot90(squeeze(mean(visual_ar_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map, -1);
        montage_tactile(:,:, i) = rot90(squeeze(mean(tactile_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map, -1);
        montage_tactile_ar(:,:, i) = rot90(squeeze(mean(tactile_ar_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map, -1);
        montage_vistact(:,:, i) = rot90(squeeze(mean(vistact_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map, -1);
        montage_vistact_ar(:,:, i) = rot90(squeeze(mean(vistact_ar_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map, -1);
        montage_none(:,:, i) = rot90(squeeze(mean(none_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map, -1);
        montage_none_ar(:,:, i) = rot90(squeeze(mean(none_ar_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map, -1);

    end
end
%%
fig = figure('Name', 'dF/F Montage');
    titles_montage = {'-150ms', '-50ms', '50ms', '150ms', '250ms', '350ms', '450ms', '550ms'};
    tt = tiledlayout(4, 2, 'TileSpacing', 'tight');
    fig.WindowState = 'maximized';
    cmap = colormap_BlueWhiteRed();
    color_limit = [-0.02, 0.02]; % explore the effect of this on the plot
    constant = length(timepoints)-1;
    for i = 1:4
%         subaxis(4,constant,i, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
        subplot(4,2,1)
        montage(montage_visual, 'Size', [1, size(montage_visual, 3)]);
        colormap(cmap);
        daspect([1 1 1])
        set(gca, 'clim', color_limit);
        axis off
        title('Visual stimulus', 'FontSize',16);
    
        subplot(4,2,2)
        montage(montage_visual_ar, 'Size', [1, size(montage_visual_ar,3)]);
        colormap(cmap);
        daspect([1 1 1])
        set(gca, 'clim', color_limit);
        axis off
        title('Visual stimulus Autoreward', 'FontSize', 16)

        subplot(4,2,3)
        montage(montage_tactile, 'Size', [1, size(montage_tactile, 3)]);
        colormap(cmap);
        daspect([1 1 1])
        set(gca, 'clim', color_limit);
        axis off
        title('Tactile stimulus', 'FontSize',16);

        subplot(4,2,4)
        montage(montage_tactile_ar, 'Size', [1, size(montage_tactile_ar, 3)]);
        colormap(cmap);
        daspect([1 1 1])
        set(gca, 'clim', color_limit);
        axis off
        title('Tactile stimulus Autoreward');


        subplot(4,2,5)
        montage(montage_vistact, 'Size', [1, size(montage_vistact, 3)]);
        colormap(cmap);
        daspect([1 1 1])
        set(gca, 'clim', color_limit);
        axis off
        title('Visual + Tactile stimulus Autoreward', 'FontSize',16);
    
        subplot(4,2,6)
        montage(montage_vistact_ar, 'Size', [1, size(montage_vistact_ar, 3)]);
        colormap(cmap);
        daspect([1 1 1]);
        set(gca, 'clim', color_limit);
        axis off
        title('Visual + Tactile stimulus Autoreward', 'FontSize', 16);

        subplot(4,2, 7)
        montage(montage_none, 'Size', [1,size(montage_none, 3)]);
        colormap(cmap);
        daspect([1 1 1])
        set(gca, 'clim', color_limit);
        axis off
        title('None stimulus (gray screen)', 'FontSize',16);

        subplot(4,2,8)
        montage(montage_none_ar, 'Size', [1, size(montage_none_ar, 3)]);
        colormap(cmap);
        daspect([1 1 1])
        set(gca, 'clim', color_limit);
        axis off
        title('None stimulus Autoreward', 'FontSize',16);
    end
    h = axes(fig,'visible','off'); 
    c = colorbar(h,'Position',[0.93 0.168 0.022 0.7]);  % attach colorbar to h
    colormap(c,cmap)
    caxis(h, color_limit); 
    savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_stack_noLicks_02s-0.6s');
    savefig([savefigtitle '.fig'])
    saveas(gcf, [savefigtitle '.png'])
%%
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
session_name = '240415_MG025_noWhiskers_session2__no_cam_MG';
cd(fullfile(analysis_folder, session_name));
opts = loadOpts(analysis_folder, session_name);
opts.analysis_folder = analysis_folder;
opts.session = session_name;
if opts.fps == 0
    opts.fps = double(25);
    opts.stimStartFrame = round(opts.preStim*opts.fps);
end
if isfile(fullfile(analysis_folder, session_name, 'masks.mat'))
    masks = load(fullfile(analysis_folder, session_name, 'masks.mat'));
    BW = masks.BW;
end
% opts = getActiveTrials(opts, 20); % window_size = 20
opts.activeTrials = 1:length(opts.stimulus);
rectout = cropByBrainMask(opts.outline);
outline_map = imcrop(opts.outline_map, rectout);
%%
baseline = [-1.8, -0.8]; % time in seconds relative to stimulus onset, used for dF/F calculation
tic

none = loadTrialsPreCropped(opts,'none', 'stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.2);
none_dFF = calculateDFF(none, baseline, opts, false, true, 'none', false);

visual = loadTrialsPreCropped(opts,'visual', 'stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.2);
visual_dFF = calculateDFF(visual, baseline, opts, false, true, 'none', false);

tactile = loadTrialsPreCropped(opts,'somatosensory', 'stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.2);
tactile_dFF = calculateDFF(tactile, baseline, opts, false, true, 'none', false);

vistact = loadTrialsPreCropped(opts,'visual_and_somatosensory', 'stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.2);
vistact_dFF = calculateDFF(vistact, baseline, opts, false, true, 'none', false);

toc
%%
timepoints = [-0.2, -0.1, 0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6];
montage_visual = zeros(size(visual_dFF, 2), size(visual_dFF, 1), length(timepoints)-1);
montage_tactile = zeros(size(visual_dFF, 2), size(visual_dFF, 1), length(timepoints)-1);
montage_none = zeros(size(visual_dFF, 2), size(visual_dFF, 1), length(timepoints)-1);
montage_vistact = zeros(size(visual_dFF, 2), size(visual_dFF, 1), length(timepoints)-1);

if exist('BW', 'var')
    for i = 1:length(timepoints)-1
        montage_visual(:,:, i) = rot90(squeeze(mean(visual_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map.*BW, -1);
        montage_tactile(:,:, i) = rot90(squeeze(mean(tactile_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map.*BW, -1);
        montage_vistact(:,:, i) = rot90(squeeze(mean(vistact_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map.*BW, -1);
        montage_none(:,:, i) = rot90(squeeze(mean(none_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map.*BW, -1);
    end
else
    for i = 1:length(timepoints)-1
        montage_visual(:,:, i) = rot90(squeeze(mean(visual_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map, -1);
        montage_tactile(:,:, i) = rot90(squeeze(mean(tactile_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map, -1);
        montage_vistact(:,:, i) = rot90(squeeze(mean(vistact_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map, -1);
        montage_none(:,:, i) = rot90(squeeze(mean(none_dFF(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map, -1);
    end
end

fig = figure('Name', 'dF/F Montage');
    titles_montage = {'-150ms', '-50ms', '50ms', '150ms', '250ms', '350ms', '450ms', '550ms'};
    tt = tiledlayout(4, 1, 'TileSpacing', 'tight');
    fig.WindowState = 'maximized';
    cmap = colormap_BlueWhiteRed();
    color_limit = [-0.02, 0.02]; % explore the effect of this on the plot
    constant = length(timepoints)-1;
    for i = 1:4
%         subaxis(4,constant,i, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
        subplot(4,1,1)
        montage(montage_visual, 'Size', [1, size(montage_visual, 3)]);
        colormap(cmap);
        daspect([1 1 1])
        set(gca, 'clim', color_limit);
        axis off
        title('Visual stimulus', 'FontSize',16);

        subplot(4,1,2)
        montage(montage_tactile, 'Size', [1, size(montage_tactile, 3)]);
        colormap(cmap);
        daspect([1 1 1])
        set(gca, 'clim', color_limit);
        axis off
        title('Tactile stimulus', 'FontSize',16);

        subplot(4,1,3)
        montage(montage_vistact, 'Size', [1, size(montage_vistact, 3)]);
        colormap(cmap);
        daspect([1 1 1])
        set(gca, 'clim', color_limit);
        axis off
        title('Visual + Tactile stimulus', 'FontSize',16);
    

        subplot(4,1,4)
        montage(montage_none, 'Size', [1,size(montage_none, 3)]);
        colormap(cmap);
        daspect([1 1 1])
        set(gca, 'clim', color_limit);
        axis off
        title('None stimulus (gray screen)', 'FontSize',16);
    end
    h = axes(fig,'visible','off'); 
    c = colorbar(h,'Position',[0.93 0.168 0.022 0.7]);  % attach colorbar to h
    colormap(c,cmap)
    caxis(h, color_limit); 
    savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_stack_noLicks_02s-0.6s');
    savefig([savefigtitle '.fig'])
    saveas(gcf, [savefigtitle '.png'])